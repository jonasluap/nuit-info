import vibe.vibe;
import std.process : environment;
import std.conv : to;
import controllers.api_controller : api;
import controllers.chameleon_controller : chameleonProfile;
import controllers.terminal_controller : terminal;
import controllers.terminal_rich_controller : richTerminal;
import terminal.tui : runTui;

void main(string[] args)
{
    if (args.length > 1 && args[1] == "--tui")
    {
        runTui();
        return;
    }

    auto settings = new HTTPServerSettings;
    settings.port = environment.get("PORT", "8080").to!ushort;
    auto address = environment.get("BIND_ADDRESS", "");
    settings.bindAddresses = address.length ? [address] : ["::1", "127.0.0.1"];
    settings.maxRequestSize = 64 * 1024;

    auto router = new URLRouter;
    router.post("/api/chameleon/profile", &chameleonProfile);

    router.get("/api/health", &api);
    router.get("/api/inventions", &api);
    router.get("/api/inventions/:id", &api);
    router.get("/api/categories", &api);
    router.get("/api/stats", &api);
    router.get("/api/anomalies", &api);
    router.post("/api/simulation", &api);
    router.post("/api/corrections", &api);
    router.get("/api/history", &api);
    router.get("/api/votes", &api);
    router.post("/api/votes", &api);
    router.get("/data/inventions.json", &api);

    router.get("/", &richTerminal);
    router.get("/inventions", &richTerminal);
    router.get("/archives", &richTerminal);
    router.get("/archives/:id", &richTerminal);
    router.get("/missions", &richTerminal);
    router.get("/missions/:kind", &richTerminal);
    router.get("/quiz", &richTerminal);
    router.get("/journal", &richTerminal);
    router.get("/history", &richTerminal);
    router.get("/scan", &richTerminal);
    router.get("/scan/live", &richTerminal);
    router.post("/missions", &richTerminal);
    router.post("/missions/fix", &richTerminal);
    router.post("/reset", &richTerminal);
    router.get("/museum-data", &richTerminal);
    router.get("/rooms", &richTerminal);
    router.get("/rooms/:room", &richTerminal);
    router.get("/gallery", &richTerminal);
    router.get("/gallery/:id", &richTerminal);
    router.get("/nova", &richTerminal);
    router.get("/sports", &richTerminal);
    router.get("/sports/:product", &richTerminal);
    router.get("/timeline", &terminal);
    router.get("/categories", &terminal);
    router.get("/stats", &terminal);
    router.get("/votes", &terminal);
    router.post("/votes", &terminal);

    router.get("*", serveStaticFiles("./public/"));

    try
    {
        auto listener = listenHTTP(settings, router);
        scope (exit) listener.stopListening();

        logInfo("Humanity 2046 : port %s", settings.port);
        runApplication();
    }
    catch (Exception e)
    {
        logError("Impossible de démarrer le serveur sur le port %s : %s. "
            ~ "Si le port est occupé, choisissez un autre port, par exemple PORT=8096.", settings.port, e.msg);
    }
}
