module repositories.state_repository;

import std.file : exists, mkdirRecurse, readText, write, rename;
import std.path : buildPath;
import std.process : environment;
import std.json : JSONValue, parseJSON;
import std.conv : to;

private string statePath(string filename)
{
    return buildPath(environment.get("STATE_DIR", "data/runtime"), filename);
}

private JSONValue readState(string filename, string fallback)
{
    auto path = statePath(filename);
    return parseJSON(exists(path) ? readText(path) : fallback);
}

// Écriture atomique sur Linux, protégée par les verrous des fonctions d'écriture.
// Un seul processus serveur doit utiliser ce répertoire.
private void saveState(string filename, JSONValue value)
{
    auto directory = environment.get("STATE_DIR", "data/runtime");
    mkdirRecurse(directory);
    auto path = statePath(filename);
    auto temporary = path ~ ".tmp";
    write(temporary, value.toString());
    rename(temporary, path);
}

JSONValue getHistory()
{
    auto state = readState("simulation.json", "null");
    return state.isNull ? readState("corrections.json", "[]") : state["history"];
}

void appendDecision(JSONValue decision)
{
    synchronized
    {
        auto history = getHistory();
        auto rows = history.array;
        rows ~= decision;
        saveState("corrections.json", JSONValue(rows));
    }
}

JSONValue getVotes()
{
    return readState("votes.json", "{}");
}

long addVote(long id)
{
    synchronized
    {
        auto votes = getVotes();
        auto key = id.to!string;
        long count = 0;
        if (auto old = key in votes.object) count = old.integer;
        count++;
        votes[key] = count;
        saveState("votes.json", votes);
        return count;
    }
}

JSONValue loadSimulation()
{
    return readState("simulation.json", "null");
}

void saveSimulation(JSONValue state)
{
    saveState("simulation.json", state);
}
