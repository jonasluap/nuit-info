module controllers.terminal_rich_controller;

import vibe.vibe;
import std.algorithm : canFind, startsWith;
import std.conv : to;
import std.file : exists;
import std.uni : toLower;
import std.array : appender;
import terminal.core.store : ArchiveStore;
import terminal.screens.home;
import terminal.screens.archives;
import terminal.screens.missions;
import terminal.screens.history;
import terminal.screens.radar;
import terminal.screens.museum;
import terminal.render.ansi : Ansi;
import controllers.terminal_controller : wantsText;

private string cleanText(string input)
{
    auto result = appender!string();
    foreach (dchar ch; input)
        if (ch >= 32 && !(ch >= 127 && ch <= 159)) result.put(ch);
    return result.data;
}

private string baseUrl(HTTPServerRequest req)
{
    auto host = req.headers.get("Host", "localhost:8080");
    if (!host.length || host.length > 200) host = "localhost:8080";
    foreach (ch; host)
        if (!((ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z') ||
              (ch >= '0' && ch <= '9') || ch == '.' || ch == '-' ||
              ch == ':' || ch == '[' || ch == ']'))
        {
            host = "localhost:8080";
            break;
        }
    auto secure = req.headers.get("X-Forwarded-Proto", "").toLower == "https";
    return (secure ? "https://" : "http://") ~ host;
}

void richTerminal(HTTPServerRequest req, HTTPServerResponse res)
{
    res.headers["Vary"] = "User-Agent, Accept";
    res.headers["Cache-Control"] = "no-store";
    if (req.method == HTTPMethod.GET && !wantsText(req))
    {
        if (req.path == "/") res.redirect(exists("public/index.html") ? "/index.html" : "/museum-world.html");
        else if (req.path.startsWith("/archives") || req.path == "/inventions") res.redirect("/archives.html");
        else if (req.path == "/rooms" || req.path.startsWith("/rooms/")) res.redirect("/museum-plan.html");
        else if (req.path == "/gallery" || req.path.startsWith("/gallery/")) res.redirect("/future-2045.html");
        else if (req.path == "/sports" || req.path.startsWith("/sports/")) res.redirect("/sport-lab/index.html");
        else if (req.path == "/nova") res.redirect("/museum-world.html");
        else res.redirect("/data-detective.html#conservation-serveur");
        return;
    }
    try
    {
        auto store = new ArchiveStore();
        auto url = baseUrl(req);
        auto path = req.path;
        string output;
        if (req.method == HTTPMethod.POST)
        {
            import terminal.core.store : ActionResult;
            ActionResult result;
            if (path == "/missions")
                result = store.activateMission(req.form.get("mission", req.form.get("kind", "")));
            else if (path == "/reset")
                result = store.resetSimulation();
            else
            {
                auto choice = req.form.get("action", "accept").toLower;
                if (choice != "accept" && choice != "review" && choice != "corriger" && choice != "verifier")
                {
                    res.statusCode = 400;
                    res.writeBody("Action inconnue. Utilisez accept ou review.\n", "text/plain; charset=utf-8");
                    return;
                }
                result = store.submitDecision(req.form.get("key", req.form.get("kind", "")),
                    choice == "accept" || choice == "corriger", req.form.get("reason", ""));
            }
            if (!result.ok) res.statusCode = 400;
            output = renderActionResultScreen(result, url);
        }
        else
        {
            auto snap = store.snapshot();
            if (path == "/") output = renderHomeScreen(snap, url);
            else if (path == "/rooms" || path.startsWith("/rooms/"))
            {
                bool found;
                output = renderRoomScreen(req.params.get("room", ""), url, found);
                if (!found) res.statusCode = 404;
            }
            else if (path == "/gallery" || path.startsWith("/gallery/"))
            {
                int id = path == "/gallery" ? 0 : -1;
                if (path != "/gallery") {
                    try { id = req.params.get("id", "").to!int; } catch (Exception e) {}
                    if (id == 0) id = -1;
                }
                bool found;
                output = renderGalleryScreen(id, url, found);
                if (!found) res.statusCode = 404;
            }
            else if (path == "/museum-data") output = renderMuseumData(snap, url);
            else if (path == "/nova") output = renderNovaScreen(snap, url);
            else if (path == "/sports" || path.startsWith("/sports/"))
            {
                auto events = req.query.get("events", "");
                if (events.length > 1024) {
                    res.statusCode = 400;
                    res.writeBody("Trop d’événements.\n", "text/plain; charset=utf-8");
                    return;
                }
                import std.string : split;
                auto values = events.split(",");
                if (values.length > 32) {
                    res.statusCode = 400;
                    res.writeBody("Trop d’événements.\n", "text/plain; charset=utf-8");
                    return;
                }
                foreach (event; values) if (event.length > 40) {
                    res.statusCode = 400;
                    res.writeBody("Événement invalide.\n", "text/plain; charset=utf-8");
                    return;
                }
                bool found;
                output = renderSportsScreen(req.params.get("product", ""), events, url, found);
                if (!found) res.statusCode = 404;
            }
            else if (path == "/archives" || path == "/inventions")
                output = renderArchivesScreen(snap, url, cleanText(req.query.get("q", "")));
            else if (path.startsWith("/archives/"))
            {
                int id = -1;
                try { id = req.params.get("id", "").to!int; } catch (Exception e) {}
                bool found = false;
                foreach (row; snap.data) if (row.id == id) found = true;
                if (!found) res.statusCode = 404;
                output = renderArchiveDetailScreen(snap, id, url);
            }
            else if (path == "/missions" || path == "/quiz" || path.startsWith("/missions/"))
                output = renderMissionsScreen(snap, url, req.params.get("kind", ""));
            else if (path == "/journal" || path == "/history")
                output = renderHistoryScreen(snap, url);
            else if (path == "/scan")
                output = renderRadarFrame(snap, url, 0.0);
            else if (path == "/scan/live")
            {
                // Finite sequence; flush frames so curl can display the sweep progressively.
                import vibe.core.core : sleep;
                import core.time : msecs;
                res.headers["Content-Type"] = "text/plain; charset=utf-8";
                res.headers["X-Accel-Buffering"] = "no";
                auto writer = res.bodyWriter;
                foreach (step; 0 .. 5)
                {
                    auto frame = renderRadarFrame(snap, url, step * 0.55,
                        step < 4 ? step * 4 : -1, step * 25);
                    auto chunk = (step == 0 ? "" : "\n") ~ frame ~ "\n";
                    writer.write(cast(const(ubyte)[])chunk);
                    writer.flush();
                    if (step < 4) sleep(120.msecs);
                }
                return;
            }
        }
        res.writeBody(output ~ "\n", "text/plain; charset=utf-8");
    }
    catch (Exception e)
    {
        logError("Terminal : %s", e.msg);
        if (!res.headerWritten)
        {
            res.statusCode = 500;
            res.writeBody("Archives indisponibles.\n", "text/plain; charset=utf-8");
        }
    }
}
