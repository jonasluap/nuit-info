module terminal.core.store;

import core.sync.mutex : Mutex;
import std.datetime.systime : Clock;
import std.file : exists, mkdirRecurse, readText, write;
import std.json;
import std.path : dirName;

import terminal.core.models;
import terminal.core.rules;

/// Snapshot returned to both terminal renderers and web JSON APIs.
struct StateSnapshot
{
    Invention[] base;
    Invention[] data;
    HistoryEntry[] history;
    string active;
    Finding[] findings;
    Stats stats;
    string[] resolvedKinds;

    JSONValue toJSON() const
    {
        JSONValue obj = JSONValue.emptyObject;

        JSONValue[] dataArr;
        foreach (const ref r; data)
            dataArr ~= r.toJSON();
        obj["data"] = JSONValue(dataArr);

        JSONValue[] histArr;
        foreach (const ref h; history)
            histArr ~= h.toJSON();
        obj["history"] = JSONValue(histArr);

        obj["active"] = active;

        JSONValue[] findArr;
        foreach (const ref f; findings)
            findArr ~= f.toJSON();
        obj["findings"] = JSONValue(findArr);

        obj["stats"] = stats.toJSON();

        JSONValue[] resArr;
        foreach (k; resolvedKinds)
            resArr ~= JSONValue(k);
        obj["resolvedKinds"] = JSONValue(resArr);

        return obj;
    }
}

/// Outcome of a state-mutating action (activate mission, submit decision, reset).
struct ActionResult
{
    bool ok;
    string message;
    string error;
    string actionKind;
    string targetTitle;
    Stats before;
    Stats after;
    StateSnapshot snapshot;
}

/// Thread-safe shared archive store used simultaneously by curl and web clients.
final class ArchiveStore
{
    private Mutex mtx;
    private string basePath;
    private string statePath;
    private Invention[] baseRows;
    private Invention[] dataRows;
    private HistoryEntry[] historyEntries;
    private string activeMission;

    this(string baseJsonPath = "data/inventions.json", string runtimeStatePath = "data/runtime-state.json")
    {
        mtx = new Mutex();
        basePath = baseJsonPath;
        statePath = runtimeStatePath;
        reloadFromDisk();
    }

    private string nowIsoUtc() const
    {
        return Clock.currTime().toISOExtString();
    }

    private void loadBaseLocked()
    {
        auto raw = readText(basePath);
        auto parsed = parseJSON(raw);
        Invention[] loaded;
        foreach (item; parsed.array)
            loaded ~= Invention.fromJSON(item);
        baseRows = loaded;
    }

    private void loadRuntimeLocked()
    {
        dataRows = cloneRows(baseRows);
        historyEntries = [];
        activeMission = "";

        if (!exists(statePath))
            return;

        try
        {
            auto parsed = parseJSON(readText(statePath));
            if ("data" in parsed && parsed["data"].type == JSONType.array)
            {
                Invention[] loadedData;
                foreach (item; parsed["data"].array)
                    loadedData ~= Invention.fromJSON(item);
                dataRows = loadedData;
            }
            if ("history" in parsed && parsed["history"].type == JSONType.array)
            {
                HistoryEntry[] loadedHist;
                foreach (item; parsed["history"].array)
                    loadedHist ~= HistoryEntry.fromJSON(item);
                historyEntries = loadedHist;
            }
            if ("active" in parsed && parsed["active"].type == JSONType.string)
                activeMission = parsed["active"].str;
        }
        catch (Exception)
        {
            // Fall back cleanly to baseRows if runtime file was corrupted.
            dataRows = cloneRows(baseRows);
            historyEntries = [];
            activeMission = "";
        }
    }

    private void persistLocked()
    {
        JSONValue obj = JSONValue.emptyObject;
        JSONValue[] dataArr;
        foreach (const ref r; dataRows)
            dataArr ~= r.toJSON();
        obj["data"] = JSONValue(dataArr);

        JSONValue[] histArr;
        foreach (const ref h; historyEntries)
            histArr ~= h.toJSON();
        obj["history"] = JSONValue(histArr);

        obj["active"] = activeMission;

        auto dir = dirName(statePath);
        if (dir.length > 0 && !exists(dir))
            mkdirRecurse(dir);
        write(statePath, obj.toPrettyString());
    }

    private StateSnapshot snapshotLocked() const
    {
        StateSnapshot snap;
        snap.base = cloneRows(baseRows);
        snap.data = cloneRows(dataRows);
        snap.history = historyEntries.dup;
        snap.active = activeMission;
        snap.findings = inspectRows(dataRows);
        snap.stats = computeStats(dataRows);

        bool[string] resolvedSet;
        foreach (const ref h; historyEntries)
        {
            if (h.action == "Correction acceptée" && h.kind.length > 0)
                resolvedSet[h.kind] = true;
        }
        foreach (k, _; resolvedSet)
            snap.resolvedKinds ~= k;

        return snap;
    }

    void reloadFromDisk()
    {
        synchronized (mtx)
        {
            loadBaseLocked();
            loadRuntimeLocked();
        }
    }

    string referenceJsonText()
    {
        synchronized (mtx)
        {
            return readText(basePath);
        }
    }

    StateSnapshot snapshot()
    {
        synchronized (mtx)
        {
            return snapshotLocked();
        }
    }

    /// Activate one of the four anomaly missions on the shared server dataset.
    ActionResult activateMission(string rawKind)
    {
        synchronized (mtx)
        {
            ActionResult res;
            string kind = normalizeMissionKind(rawKind);
            MissionDef mdef;
            if (kind.length == 0 || !findMissionDef(kind, mdef))
            {
                res.ok = false;
                res.error = "Mission inconnue. Valeurs : duplicate, date, source, type (ou 1..4).";
                res.snapshot = snapshotLocked();
                return res;
            }

            auto prevStats = computeStats(dataRows);
            auto prevFindings = inspectRows(dataRows);
            if (prevFindings.length > 0)
            {
                historyEntries ~= HistoryEntry(
                    nowIsoUtc(),
                    "Simulation quittée",
                    activeMission.length > 0 ? activeMission : "Enquête précédente",
                    "",
                    "Nouvelle mission sélectionnée ; copie de simulation remplacée.",
                    prevStats,
                    computeStats(baseRows)
                );
            }

            Invention[] nextData;
            if (!injectScenario(baseRows, kind, nextData))
            {
                res.ok = false;
                res.error = "Impossible d'injecter ce scénario dans les archives.";
                res.snapshot = snapshotLocked();
                return res;
            }

            dataRows = nextData;
            activeMission = kind;
            persistLocked();

            auto afterStats = computeStats(dataRows);
            res.ok = true;
            res.actionKind = "mission";
            res.targetTitle = mdef.code ~ " · " ~ mdef.title;
            res.before = prevStats;
            res.after = afterStats;
            res.message = "Scénario simulé : " ~ mdef.code ~ " · " ~ mdef.title;
            res.snapshot = snapshotLocked();
            return res;
        }
    }

    /// Apply a correction ("accept") or mark an anomaly for review ("review").
    ActionResult submitDecision(string keyOrKind, bool accept, string reason)
    {
        synchronized (mtx)
        {
            ActionResult res;
            auto findings = inspectRows(dataRows);
            if (findings.length == 0)
            {
                res.ok = false;
                res.error = "Aucune anomalie active. Lancez d'abord une mission (ex: mission=date).";
                res.snapshot = snapshotLocked();
                return res;
            }

            Finding target = findings[0];
            if (keyOrKind.length > 0)
            {
                bool matched = false;
                foreach (const ref f; findings)
                {
                    if (f.key == keyOrKind || f.kind == keyOrKind)
                    {
                        target = f;
                        matched = true;
                        break;
                    }
                }
                if (!matched)
                {
                    res.ok = false;
                    res.error = "Anomalie introuvable pour la clé demandée.";
                    res.snapshot = snapshotLocked();
                    return res;
                }
            }

            string cleanReason = reason.length > 0
                ? reason
                : (accept ? "Correction validée depuis le terminal CLI." : "Signalement mis en attente depuis le terminal CLI.");

            auto beforeStats = computeStats(dataRows);
            Invention[] nextRows;
            if (accept)
            {
                if (!applyFix(dataRows, baseRows, target, nextRows))
                {
                    res.ok = false;
                    res.error = "Impossible de corriger automatiquement cette archive.";
                    res.snapshot = snapshotLocked();
                    return res;
                }
            }
            else
            {
                nextRows = cloneRows(dataRows);
            }

            auto afterStats = computeStats(nextRows);
            string targetTitle = dataRows[target.index].title;

            historyEntries ~= HistoryEntry(
                nowIsoUtc(),
                accept ? "Correction acceptée" : "À vérifier",
                targetTitle,
                target.kind,
                cleanReason,
                beforeStats,
                afterStats
            );

            dataRows = nextRows;
            persistLocked();

            res.ok = true;
            res.actionKind = accept ? "accept" : "review";
            res.targetTitle = targetTitle;
            res.before = beforeStats;
            res.after = afterStats;
            res.message = accept
                ? "Correction acceptée et journalisée : " ~ targetTitle
                : "Archive marquée à vérifier : " ~ targetTitle;
            res.snapshot = snapshotLocked();
            return res;
        }
    }

    /// Reset active dataset to the reference catalog while keeping the journal intact.
    ActionResult resetSimulation()
    {
        synchronized (mtx)
        {
            ActionResult res;
            auto beforeStats = computeStats(dataRows);
            dataRows = cloneRows(baseRows);
            activeMission = "";
            persistLocked();

            res.ok = true;
            res.actionKind = "reset";
            res.targetTitle = "Catalogue de référence";
            res.before = beforeStats;
            res.after = computeStats(dataRows);
            res.message = "Simulation réinitialisée · journal conservé.";
            res.snapshot = snapshotLocked();
            return res;
        }
    }
}
