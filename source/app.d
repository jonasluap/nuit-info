import vibe.vibe;
import std.process : environment;
import std.conv : to;
import controllers.api_controller : api;
import controllers.terminal_controller : terminal;

void main()
{
    auto settings = new HTTPServerSettings;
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

    auto listener = listenHTTP(settings, router);
    scope (exit) listener.stopListening();

    logInfo("Humanity 2046 : port %s", settings.port);
    runApplication();
}
