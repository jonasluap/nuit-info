module controllers.api_controller;

import vibe.vibe;
import std.json : JSONValue, parseJSON;
import std.conv : to, ConvException;
import std.string : strip;
import std.algorithm : startsWith;
import std.datetime.systime : Clock;
import models.invention : Invention;
import repositories.invention_repository : getAllInventions;
import repositories.state_repository : getHistory, appendDecision, getVotes, addVote;
import services.invention_service;
import services.anomaly_service;

long number(string input, string name)
{
    try { return input.to!long; }
    catch (ConvException e) { throw new ApiError(400, name ~ " invalide."); }
}

private void sendJson(HTTPServerResponse res, JSONValue value, int status = 200)
{
    res.statusCode = status;
    res.headers["Cache-Control"] = "no-store";
    res.writeBody(value.toString(), "application/json; charset=utf-8");
}

private void fail(HTTPServerResponse res, int status, string message)
{
    JSONValue error;
    error["error"] = message;
    sendJson(res, error, status);
}

private string field(HTTPServerRequest req, string key)
{
    if (req.headers.get("Content-Type", "").startsWith("application/json"))
    {
        try
        {
            auto data = parseJSON(req.json.toString());
            if (auto value = key in data.object)
            {
                if (value.isNull) return "";
                import std.json : JSONType;
                return value.type == JSONType.string ? value.str : value.toString();
            }
            return "";
        }
        catch (Exception e) { throw new ApiError(400, "Corps JSON invalide."); }
    }
    return req.form.get(key, "");
}

JSONValue voteFor(long id)
{
    findInvention(getAllInventions(), id);
    JSONValue result;
    result["id"] = id;
    result["votes"] = addVote(id);
    return result;
}

private JSONValue decide(HTTPServerRequest req, Invention[] base)
{
    auto scenario = field(req, "scenario");
    auto key = field(req, "key");
    auto choice = field(req, "decision");
    auto reason = field(req, "reason").strip;
    if (choice != "accept" && choice != "review")
        throw new ApiError(400, "Décision attendue : accept ou review.");
    if (!reason.length || reason.length > 1000)
        throw new ApiError(400, "Justification obligatoire (1000 octets maximum).");

    auto rows = simulate(base, scenario);
    auto issue = findFinding(rows, key);
    auto next = choice == "accept" ? fix(base, rows, issue) : rows;

    JSONValue decision;
    decision["date"] = Clock.currTime().toISOExtString();
    decision["action"] = choice == "accept" ? "Correction acceptée" : "À vérifier";
    decision["scenario"] = scenario;
    decision["kind"] = issue.kind;
    decision["title"] = rows[issue.i].title;
    decision["reason"] = reason;
    decision["before"] = stats(rows);
    decision["after"] = stats(next);
    decision["original"] = rows[issue.i].toJson();
    decision["proposed"] = choice == "accept" ? asJson(next) : JSONValue(null);
    appendDecision(decision);
    auto result = snapshot(base, next);
    result["decision"] = decision;
    return result;
}

void api(HTTPServerRequest req, HTTPServerResponse res)
{
    try
    {
        if (req.path == "/api/health")
        {
            sendJson(res, parseJSON(`{"status":"ok"}`));
            return;
        }
        if (req.path == "/api/history") { sendJson(res, getHistory()); return; }
        if (req.path == "/api/votes")
        {
            if (req.method == HTTPMethod.POST)
                sendJson(res, voteFor(number(field(req, "id"), "Identifiant")), 201);
            else sendJson(res, getVotes());
            return;
        }
        auto rows = getAllInventions();
        if (req.path == "/data/inventions.json")
        {
            sendJson(res, asJson(rows));
            return;
        }
        if (req.path == "/api/inventions")
        {
            auto yearText = req.query.get("year", "");
            auto year = yearText.length ? number(yearText, "Année") : 0L;
            auto kind = req.query.get("type", "");
            auto order = req.query.get("sort", "asc");
            if ((yearText.length && (year < 2006 || year > 2046)) ||
                (kind.length && kind != "historique" && kind != "futur") ||
                (order != "asc" && order != "desc"))
                throw new ApiError(400, "Filtre invalide.");
            sendJson(res, asJson(selectInventions(rows, req.query.get("q", ""),
                req.query.get("category", ""), year, kind, order == "desc")));
            return;
        }
        if (req.path.startsWith("/api/inventions/"))
        {
            auto invention = findInvention(rows, number(req.params.get("id", ""), "Identifiant"));
            sendJson(res, invention.toJson());
            return;
        }
        switch (req.path)
        {
            case "/api/categories": sendJson(res, categories(rows)); break;
            case "/api/stats": sendJson(res, stats(rows)); break;
            case "/api/anomalies":
                auto scenario = req.query.get("scenario", "");
                sendJson(res, snapshot(rows, simulate(rows, scenario)));
                break;
            case "/api/corrections": sendJson(res, decide(req, rows), 201); break;
            default: throw new ApiError(404, "Route inconnue.");
        }
    }
    catch (ApiError e) { fail(res, e.status, e.msg); }
    catch (Exception e)
    {
        logError("Erreur API : %s", e.msg);
        fail(res, 500, "Erreur interne du serveur.");
    }
}
