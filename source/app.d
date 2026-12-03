import vibe.vibe;
<<<<<<< Updated upstream
import std.process : environment;
import std.conv : to;
import controllers.api_controller : api;
import controllers.terminal_controller : terminal;
=======
import std.algorithm : canFind, startsWith;
import std.conv : to;
import std.process : environment;
import std.string : toLower;

import terminal.core.store;
import terminal.screens.archives;
import terminal.screens.history;
import terminal.screens.home;
import terminal.screens.missions;
import terminal.screens.radar;

private ArchiveStore archiveStore;
>>>>>>> Stashed changes

void main()
{
    archiveStore = new ArchiveStore();

    auto settings = new HTTPServerSettings;
<<<<<<< Updated upstream
    settings.port = environment.get("PORT", "8080").to!ushort;
    auto address = environment.get("BIND_ADDRESS", "");
    settings.bindAddresses = address.length ? [address] : ["::1", "127.0.0.1"];
    settings.maxRequestSize = 64 * 1024;

    auto router = new URLRouter;

    router.get("/api/health", &api);
    router.get("/api/inventions", &api);
    router.get("/api/inventions/:id", &api);
    router.get("/api/categories", &api);
    router.get("/api/stats", &api);
    router.get("/api/anomalies", &api);
    router.post("/api/corrections", &api);
    router.get("/api/history", &api);
    router.get("/api/votes", &api);
    router.post("/api/votes", &api);
    router.get("/data/inventions.json", &api);

    router.get("/", &terminal);
    router.get("/inventions", &terminal);
    router.get("/timeline", &terminal);
    router.get("/categories", &terminal);
    router.get("/stats", &terminal);
    router.get("/votes", &terminal);
    router.post("/votes", &terminal);

    router.get("*", serveStaticFiles("./public/"));
=======
    settings.port = to!ushort(environment.get("PORT", "8080"));
    // Bind publicly so a hosting platform can reach the D server process.
    settings.bindAddresses = ["0.0.0.0"];

    auto router = new URLRouter;
    router.get("/api/health", &health);
    router.get("/api/inventions", &inventions);
    router.get("/api/history", &historyJson);
    router.get("/data/inventions.json", &inventions);

    router.get("/", &home);
    router.get("*", &dispatchGet);
    router.post("/missions", &activateMission);
    router.post("/missions/fix", &submitDecision);
    router.post("/reset", &resetSimulation);
>>>>>>> Stashed changes

    auto listener = listenHTTP(settings, router);
    scope (exit) listener.stopListening();

<<<<<<< Updated upstream
    logInfo("Humanity 2046 : port %s", settings.port);
    runApplication();
}
=======
    logInfo("Humanity 2046 : http://127.0.0.1:8080/");
    runApplication();
}

private bool wantsTerminal(HTTPServerRequest req)
{
    auto ua = toLower(req.headers.get("User-Agent", ""));
    auto accept = toLower(req.headers.get("Accept", ""));
    return ua.canFind("curl") || ua.canFind("wget") || !accept.canFind("text/html");
}

private string requestBaseUrl(HTTPServerRequest req)
{
    auto host = req.headers.get("Host", "localhost:8080");
    auto forwardedProto = toLower(req.headers.get("X-Forwarded-Proto", ""));
    bool secure = req.ssl || forwardedProto == "https";
    return (secure ? "https://" : "http://") ~ host;
}

private void writeTerminal(HTTPServerResponse res, string body, int status = 200)
{
    res.statusCode = status;
    res.writeBody(body ~ "\n", "text/plain; charset=utf-8");
}

private void home(HTTPServerRequest req, HTTPServerResponse res)
{
    if (!wantsTerminal(req))
    {
        res.redirect("/data-detective.html");
        return;
    }
    writeTerminal(res, renderHomeScreen(archiveStore.snapshot(), requestBaseUrl(req)));
}

private void dispatchGet(HTTPServerRequest req, HTTPServerResponse res)
{
    if (!wantsTerminal(req))
    {
        serveStaticFiles("./public/")(req, res);
        return;
    }

    auto path = req.path;
    auto baseUrl = requestBaseUrl(req);
    auto snap = archiveStore.snapshot();

    if (path == "/archives" || path == "/inventions")
    {
        string query = "";
        if ("q" in req.query) query = req.query["q"];
        writeTerminal(res, renderArchivesScreen(snap, baseUrl, query));
        return;
    }
    if (path.startsWith("/archives/"))
    {
        auto rawId = path[9 .. $];
        try
        {
            writeTerminal(res, renderArchiveDetailScreen(snap, to!int(rawId), baseUrl));
        }
        catch (Exception)
        {
            writeTerminal(res, renderArchiveDetailScreen(snap, -1, baseUrl), 404);
        }
        return;
    }
    if (path == "/missions" || path == "/quiz")
    {
        writeTerminal(res, renderMissionsScreen(snap, baseUrl));
        return;
    }
    if (path.startsWith("/missions/"))
    {
        writeTerminal(res, renderMissionsScreen(snap, baseUrl, path[10 .. $]));
        return;
    }
    if (path == "/journal" || path == "/history")
    {
        writeTerminal(res, renderHistoryScreen(snap, baseUrl));
        return;
    }
    if (path == "/scan")
    {
        writeTerminal(res, renderRadarFrame(snap, baseUrl, 0.0));
        return;
    }
    if (path == "/scan/live")
    {
        // A short finite animation: the final frame remains readable in saved copies.
        import core.thread : Thread;
        import core.time : msecs;
        import std.array : appender;
        auto output = appender!string();
        foreach (step; 0 .. 4)
        {
            output.put(renderRadarFrame(snap, baseUrl, step * 0.55, cast(int)(step * 25)));
            output.put("\n\n");
            if (step < 3) Thread.sleep(120.msecs);
        }
        output.put(renderRadarFrame(snap, baseUrl, 2.2));
        writeTerminal(res, output.data);
        return;
    }

    serveStaticFiles("./public/")(req, res);
}

private string[string] readForm(HTTPServerRequest req)
{
    string[string] result;
    // vibe.d parses application/x-www-form-urlencoded bodies through req.form.
    foreach (key, value; req.form) result[key] = value;
    return result;
}

private string field(string[string] form, string name, string fallback = "")
{
    return name in form ? form[name] : fallback;
}

private void activateMission(HTTPServerRequest req, HTTPServerResponse res)
{
    auto form = readForm(req);
    auto result = archiveStore.activateMission(field(form, "mission", field(form, "kind")));
    writeTerminal(res, renderActionResultScreen(result, requestBaseUrl(req)), result.ok ? 200 : 400);
}

private void submitDecision(HTTPServerRequest req, HTTPServerResponse res)
{
    auto form = readForm(req);
    auto action = toLower(field(form, "action", "accept"));
    bool accept = action == "accept" || action == "corriger";
    if (!accept && action != "review" && action != "verifier")
    {
        auto result = archiveStore.submitDecision("__invalid__", false, "");
        result.ok = false;
        result.error = "Action inconnue. Utilisez action=accept ou action=review.";
        writeTerminal(res, renderActionResultScreen(result, requestBaseUrl(req)), 400);
        return;
    }
    auto result = archiveStore.submitDecision(field(form, "kind", field(form, "key")), accept, field(form, "reason"));
    writeTerminal(res, renderActionResultScreen(result, requestBaseUrl(req)), result.ok ? 200 : 400);
}

private void resetSimulation(HTTPServerRequest req, HTTPServerResponse res)
{
    auto result = archiveStore.resetSimulation();
    writeTerminal(res, renderActionResultScreen(result, requestBaseUrl(req)));
}

private void health(HTTPServerRequest req, HTTPServerResponse res)
{
    res.writeBody(`{"status":"ok"}`, "application/json; charset=utf-8");
}

private void inventions(HTTPServerRequest req, HTTPServerResponse res)
{
    import std.json : JSONValue;
    auto snap = archiveStore.snapshot();
    JSONValue[] rows;
    foreach (const ref row; snap.data) rows ~= row.toJSON();
    JSONValue payload = JSONValue(rows);
    res.writeBody(payload.toString(), "application/json; charset=utf-8");
}

private void historyJson(HTTPServerRequest req, HTTPServerResponse res)
{
    import std.json : JSONValue;
    auto snap = archiveStore.snapshot();
    JSONValue[] entries;
    foreach (const ref entry; snap.history) entries ~= entry.toJSON();
    res.writeBody(JSONValue(entries).toString(), "application/json; charset=utf-8");
}
>>>>>>> Stashed changes
