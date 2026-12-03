module services.simulation_service;

import models.invention : Invention;
import repositories.invention_repository : getAllInventions;
import repositories.state_repository : getHistory, loadSimulation, saveSimulation;
import services.invention_service : ApiError, asJson;
import services.anomaly_service : snapshot, simulate, inspect, findFinding, fix, stats;
import std.json : JSONValue;
import std.datetime.systime : Clock;
import std.string : strip;

private Invention[] decodeRows(JSONValue value)
{
    Invention[] rows;
    foreach (item; value.array)
    {
        Invention row;
        row.id = item["id"].integer;
        row.title = item["title"].str;
        row.year = item["year"].integer;
        row.category = item["category"].str;
        row.description = item["description"].str;
        row.type = item["type"].str;
        if (!item["source"].isNull) row.source = item["source"].str;
        rows ~= row;
    }
    return rows;
}

private JSONValue readCurrent(Invention[] base)
{
    auto state = loadSimulation();
    auto reference = asJson(base);
    // Reset only the simulation when the reference catalogue changes; keep the journal.
    if (state.isNull || !("reference" in state.object) ||
        state["reference"] != reference)
    {
        auto history = getHistory();
        long revision = state.isNull ? 0L : state["revision"].integer + 1;
        state = JSONValue.emptyObject;
        state["reference"] = reference;
        state["rows"] = reference;
        state["active"] = "";
        state["revision"] = revision;
        state["history"] = history;
    }
    return state;
}

private JSONValue present(Invention[] base, JSONValue state)
{
    auto result = snapshot(base, decodeRows(state["rows"]));
    result["active"] = state["active"];
    result["revision"] = state["revision"];
    result["history"] = state["history"];
    return result;
}

JSONValue sharedSnapshot()
{
    auto base = getAllInventions();
    return present(base, readCurrent(base));
}

// One mutation path, one atomic file for simulation and journal.
// The reference catalogue is never overwritten.
JSONValue changeSimulation(string operation, string scenario = "", string key = "",
    string reason = "", long expectedRevision = -1)
{
    synchronized
    {
        auto base = getAllInventions();
        auto state = readCurrent(base);
        auto revision = state["revision"].integer;
        if (expectedRevision >= 0 && revision != expectedRevision)
            throw new ApiError(409, "La simulation a changé. Actualisez puis réessayez.");

        auto rows = decodeRows(state["rows"]);
        auto before = stats(rows);
        JSONValue decision;
        if (operation == "activate" || operation == "reset")
        {
            if (operation == "activate" && (!scenario.length || scenario == "none"))
                throw new ApiError(400, "Mission obligatoire.");
            rows = operation == "reset" ? base : simulate(base, scenario);
            state["active"] = operation == "reset" ? "" : scenario;
        }
        else if (operation == "accept" || operation == "review")
        {
            if (scenario.length && scenario != state["active"].str)
                throw new ApiError(409, "La mission active a changé.");
            reason = reason.strip;
            if (!reason.length || reason.length > 1000)
                throw new ApiError(400, "Justification obligatoire (1000 octets maximum).");
            foreach (dchar ch; reason)
                if (ch < 32 || (ch >= 127 && ch <= 159))
                    throw new ApiError(400, "Caractère de contrôle interdit.");
            auto issue = findFinding(rows, key);
            auto original = rows[issue.i].toJson();
            auto next = operation == "accept" ? fix(base, rows, issue) : rows;
            decision["date"] = Clock.currTime().toISOExtString();
            decision["action"] = operation == "accept" ? "Correction acceptée" : "À vérifier";
            decision["scenario"] = state["active"];
            decision["kind"] = issue.kind;
            decision["title"] = rows[issue.i].title;
            decision["reason"] = reason;
            decision["before"] = before;
            decision["after"] = stats(next);
            decision["original"] = original;
            decision["proposed"] = operation == "accept" ? asJson(next) : JSONValue(null);
            auto history = state["history"].array;
            history ~= decision;
            state["history"] = JSONValue(history);
            rows = next;
        }
        else throw new ApiError(400, "Action inconnue.");

        state["rows"] = asJson(rows);
        state["revision"] = revision + 1;
        saveSimulation(state);
        auto result = present(base, state);
        if (!decision.isNull) result["decision"] = decision;
        return result;
    }
}
