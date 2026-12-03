module terminal.core.store;

import core.sync.mutex : Mutex;
import std.datetime.systime : Clock;
import std.file : exists, mkdirRecurse, readText, write;
import std.json;
import std.path : dirName;

import terminal.core.models;
import terminal.core.rules;
import services.simulation_service : sharedSnapshot, changeSimulation;
import services.invention_service : ApiError, asJson;
import repositories.invention_repository : getAllInventions;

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


/// Adapter: terminal renderers consume the canonical D simulation, not a second store.
StateSnapshot terminalSnapshot(JSONValue value)
{
    StateSnapshot snap;
    foreach (item; asJson(getAllInventions()).array)
        snap.base ~= Invention.fromJSON(item);
    foreach (item; value["rows"].array)
        snap.data ~= Invention.fromJSON(item);
    foreach (item; value["history"].array)
    {
        auto entry = HistoryEntry.fromJSON(item);
        snap.history ~= entry;
        bool seen = false;
        foreach (kind; snap.resolvedKinds) if (kind == entry.kind) seen = true;
        if (!seen && entry.action == "Correction acceptée" && entry.kind.length)
            snap.resolvedKinds ~= entry.kind;
    }
    snap.active = value["active"].str;
    foreach (item; value["issues"].array)
        snap.findings ~= Finding(item["key"].str, cast(size_t)item["i"].integer,
            item["kind"].str, item["msg"].str);
    snap.stats = Stats.fromJSON(value["stats"]);
    return snap;
}

final class ArchiveStore
{
    StateSnapshot snapshot()
    {
        return terminalSnapshot(sharedSnapshot());
    }

    private ActionResult action(string operation, string scenario = "", string key = "",
        string reason = "", long revision = -1)
    {
        ActionResult result;
        try
        {
            auto before = sharedSnapshot();
            result.before = Stats.fromJSON(before["stats"]);
            auto after = changeSimulation(operation, scenario, key, reason, revision);
            result.snapshot = terminalSnapshot(after);
            result.after = result.snapshot.stats;
            result.ok = true;
            result.actionKind = operation == "activate" ? "mission" : operation;
            result.message = operation == "activate" ? "Mission activée : " ~ scenario
                : operation == "reset" ? "Simulation réinitialisée · journal conservé."
                : operation == "accept" ? "Correction acceptée et journalisée."
                : "Anomalie laissée à vérifier.";
        }
        catch (ApiError e)
        {
            result.error = e.msg;
            result.snapshot = snapshot();
        }
        return result;
    }

    ActionResult activateMission(string rawKind)
    {
        return action("activate", normalizeMissionKind(rawKind));
    }

    ActionResult submitDecision(string keyOrKind, bool accept, string reason)
    {
        auto state = sharedSnapshot();
        string key;
        foreach (item; state["issues"].array)
        {
            if (!keyOrKind.length || item["key"].str == keyOrKind || item["kind"].str == keyOrKind)
            {
                if (accept && item["proposedRows"].isNull) continue;
                key = item["key"].str;
                break;
            }
        }
        return action(accept ? "accept" : "review", state["active"].str,
            key, reason, state["revision"].integer);
    }

    ActionResult resetSimulation() { return action("reset"); }
}
