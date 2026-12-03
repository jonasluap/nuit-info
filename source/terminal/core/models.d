module terminal.core.models;

import std.conv : to;
import std.json;

/// One historical or speculative archive record from Humanity 2046.
struct Invention
{
    int id;
    string title;
    int year;
    string category;
    string description;
    string source; /// Empty string represents JSON `null`.
    string type;   /// "historique" or "futur"

    JSONValue toJSON() const
    {
        JSONValue obj = JSONValue.emptyObject;
        obj["id"] = id;
        obj["title"] = title;
        obj["year"] = year;
        obj["category"] = category;
        obj["description"] = description;
        if (source.length > 0)
            obj["source"] = source;
        else
            obj["source"] = JSONValue(null);
        obj["type"] = type;
        return obj;
    }

    static Invention fromJSON(JSONValue v)
    {
        Invention inv;
        inv.id = cast(int) v["id"].get!long;
        inv.title = v["title"].str;
        inv.year = cast(int) v["year"].get!long;
        inv.category = v["category"].str;
        inv.description = v["description"].str;
        if ("source" in v && v["source"].type == JSONType.string)
            inv.source = v["source"].str;
        else
            inv.source = "";
        inv.type = v["type"].str;
        return inv;
    }
}

/// Detected integrity anomaly on a specific row.
struct Finding
{
    string key;  /// "<rowIndex>:<kind>"
    size_t index;
    string kind; /// "duplicate", "date", "source", "type"
    string msg;

    JSONValue toJSON() const
    {
        JSONValue obj = JSONValue.emptyObject;
        obj["key"] = key;
        obj["i"] = cast(long) index;
        obj["kind"] = kind;
        obj["msg"] = msg;
        return obj;
    }
}

/// Aggregate integrity metrics matching the web frontend.
struct Stats
{
    size_t raw;
    size_t unique;
    size_t errors;
    int score;

    JSONValue toJSON() const
    {
        JSONValue obj = JSONValue.emptyObject;
        obj["raw"] = cast(long) raw;
        obj["unique"] = cast(long) unique;
        obj["errors"] = cast(long) errors;
        obj["score"] = score;
        return obj;
    }

    static Stats fromJSON(JSONValue v)
    {
        Stats s;
        s.raw = cast(size_t) v["raw"].get!long;
        s.unique = cast(size_t) v["unique"].get!long;
        s.errors = cast(size_t) v["errors"].get!long;
        s.score = cast(int) v["score"].get!long;
        return s;
    }
}

/// One logged operator decision in the traceability journal.
struct HistoryEntry
{
    string date;
    string action; /// "Correction acceptée", "À vérifier", "Simulation quittée"
    string title;
    string kind;
    string reason;
    Stats before;
    Stats after;

    JSONValue toJSON() const
    {
        JSONValue obj = JSONValue.emptyObject;
        obj["date"] = date;
        obj["action"] = action;
        obj["title"] = title;
        if (kind.length > 0)
            obj["kind"] = kind;
        obj["reason"] = reason;
        obj["before"] = before.toJSON();
        obj["after"] = after.toJSON();
        return obj;
    }

    static HistoryEntry fromJSON(JSONValue v)
    {
        HistoryEntry h;
        h.date = v["date"].str;
        h.action = v["action"].str;
        h.title = v["title"].str;
        if ("kind" in v && v["kind"].type == JSONType.string)
            h.kind = v["kind"].str;
        h.reason = v["reason"].str;
        h.before = Stats.fromJSON(v["before"]);
        h.after = Stats.fromJSON(v["after"]);
        return h;
    }
}

/// Definition of one reproducible Data Detective mission.
struct MissionDef
{
    string kind;
    string code;
    string title;
    string description;
}

immutable MissionDef[4] MISSIONS = [
    MissionDef("duplicate", "01", "Écho temporel", "Une archive est comptée deux fois."),
    MissionDef("date",      "02", "Rupture chronologique", "Une année sort de la période du musée."),
    MissionDef("source",    "03", "Preuve disparue", "Une archive historique perd sa source."),
    MissionDef("type",      "04", "Futur falsifié", "Une projection est présentée comme historique.")
];
