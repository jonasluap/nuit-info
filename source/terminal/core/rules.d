module terminal.core.rules;

import std.algorithm : canFind, countUntil;
import std.conv : to;
import std.format : format;
import std.math : round;

import terminal.core.models;

enum int MIN_YEAR = 2006;
enum int MAX_YEAR = 2046;
enum int FUTURE_START_YEAR = 2027;

/// Deep-duplicate an array of Invention structs (value semantics in D).
Invention[] cloneRows(const(Invention)[] rows) pure nothrow
{
    return rows.dup;
}

/// Inspect archive rows against the four Data Detective consistency rules.
Finding[] inspectRows(const(Invention)[] rows) pure
{
    Finding[] outFindings;
    bool[int] seenIds;

    foreach (i, const ref r; rows)
    {
        void add(string kind, string msg)
        {
            outFindings ~= Finding(format("%s:%s", i, kind), i, kind, msg);
        }

        if (r.id in seenIds)
            add("duplicate", "Identifiant déjà présent");
        seenIds[r.id] = true;

        bool validYear = (r.year >= MIN_YEAR && r.year <= MAX_YEAR);
        if (!validYear)
            add("date", "Année hors période 2006–2046");

        if (r.type == "historique" && r.source.length == 0)
            add("source", "Source historique absente");

        if (validYear && ((r.year >= FUTURE_START_YEAR && r.type != "futur") ||
                          (r.year < FUTURE_START_YEAR && r.type == "futur")))
        {
            add("type", "Nature incompatible avec la période");
        }
    }

    return outFindings;
}

/// Compute aggregate compliance statistics matching the web frontend.
Stats computeStats(const(Invention)[] rows) pure
{
    auto findings = inspectRows(rows);

    bool[int] uniqueIds;
    foreach (const ref r; rows)
        uniqueIds[r.id] = true;

    bool[size_t] affectedRows;
    foreach (const ref f; findings)
        affectedRows[f.index] = true;

    int score = 100;
    if (rows.length > 0)
    {
        double ratio = cast(double)(rows.length - affectedRows.length) / cast(double) rows.length;
        score = cast(int) round(100.0 * ratio);
    }

    return Stats(rows.length, uniqueIds.length, findings.length, score);
}

/// Find reference invention by ID, or return false if absent.
bool findOriginalById(const(Invention)[] baseRows, int id, out Invention original) pure nothrow
{
    foreach (const ref r; baseRows)
    {
        if (r.id == id)
        {
            original = r;
            return true;
        }
    }
    return false;
}

/// Propose/apply a fix for one finding against the reference catalog.
/// Returns true if a valid fix was produced in `nextRows`.
bool applyFix(const(Invention)[] rows, const(Invention)[] baseRows, const ref Finding f, out Invention[] nextRows) pure
{
    if (f.index >= rows.length)
        return false;

    nextRows = cloneRows(rows);
    auto r = &nextRows[f.index];

    if (f.kind == "duplicate")
    {
        nextRows = nextRows[0 .. f.index] ~ nextRows[f.index + 1 .. $];
        return true;
    }

    Invention original;
    if (!findOriginalById(baseRows, r.id, original))
        return false;

    if (f.kind == "date")
    {
        r.year = original.year;
        return true;
    }
    if (f.kind == "source")
    {
        if (original.source.length == 0)
            return false;
        r.source = original.source;
        return true;
    }
    if (f.kind == "type")
    {
        r.type = r.year >= FUTURE_START_YEAR ? "futur" : "historique";
        return true;
    }

    return false;
}

/// Inject a reproducible scenario anomaly from `baseRows` into `outRows`.
bool injectScenario(const(Invention)[] baseRows, string kind, out Invention[] outRows) pure
{
    outRows = cloneRows(baseRows);

    ptrdiff_t histIdx = -1;
    ptrdiff_t futIdx = -1;
    foreach (i, const ref r; outRows)
    {
        if (histIdx < 0 && r.type == "historique")
            histIdx = cast(ptrdiff_t) i;
        if (futIdx < 0 && r.type == "futur")
            futIdx = cast(ptrdiff_t) i;
    }

    if (kind == "duplicate" && histIdx >= 0)
    {
        outRows ~= outRows[cast(size_t) histIdx];
        return true;
    }
    if (kind == "date" && histIdx >= 0)
    {
        outRows[cast(size_t) histIdx].year = 2055;
        return true;
    }
    if (kind == "source" && histIdx >= 0)
    {
        outRows[cast(size_t) histIdx].source = "";
        return true;
    }
    if (kind == "type" && futIdx >= 0)
    {
        outRows[cast(size_t) futIdx].type = "historique";
        return true;
    }
    return false;
}

/// Resolve mission alias (e.g. "1" -> "duplicate", "02" -> "date", "date" -> "date").
string normalizeMissionKind(string raw) pure
{
    switch (raw)
    {
        case "1": case "01": case "duplicate": case "doublon": case "echo":
            return "duplicate";
        case "2": case "02": case "date": case "rupture":
            return "date";
        case "3": case "03": case "source": case "preuve":
            return "source";
        case "4": case "04": case "type": case "futur":
            return "type";
        default:
            return "";
    }
}

/// Look up MissionDef metadata for a mission kind.
bool findMissionDef(string kind, out MissionDef def) pure nothrow
{
    foreach (m; MISSIONS)
    {
        if (m.kind == kind)
        {
            def = m;
            return true;
        }
    }
    return false;
}

unittest
{
    auto base = [
        Invention(1, "Twitter", 2006, "Communication", "Desc", "https://example.com", "historique"),
        Invention(9, "Quartiers", 2030, "Énergie", "Desc", "", "futur")
    ];

    assert(inspectRows(base).length == 0);
    assert(computeStats(base).score == 100);

    Invention[] broken;
    assert(injectScenario(base, "date", broken));
    auto findings = inspectRows(broken);
    assert(findings.length == 1);
    assert(findings[0].kind == "date");
    assert(computeStats(broken).score == 50);

    Invention[] fixed;
    assert(applyFix(broken, base, findings[0], fixed));
    assert(inspectRows(fixed).length == 0);
    assert(computeStats(fixed).score == 100);
}
