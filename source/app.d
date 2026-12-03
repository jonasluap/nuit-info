import vibe.vibe;
import repositories.invention_repository;
import std.json : JSONValue;

void main()
{
    auto settings = new HTTPServerSettings;
    settings.port = 8080;
    settings.bindAddresses = ["::1", "127.0.0.1"];

    auto router = new URLRouter;

    // Routes API
    router.get("/api/health", &health);
    router.get("/api/inventions", &inventions);

    // Compatibilité avec le JavaScript de Donya
    router.get("/data/inventions.json", &inventions);

    // Accueil du musée
    router.get("/", &accueil);

    // Distribution des fichiers HTML, CSS, JS et images
    router.get("*", serveStaticFiles("./public/"));

    auto listener = listenHTTP(settings, router);

    scope (exit)
    {
        listener.stopListening();
    }

    logInfo("Humanity 2046 : http://127.0.0.1:8080/");
    runApplication();
}

void accueil(HTTPServerRequest req, HTTPServerResponse res)
{
    res.redirect("/data-detective.html");
}

void health(HTTPServerRequest req, HTTPServerResponse res)
{
    res.writeBody(
        `{"status":"ok"}`,
        "application/json; charset=utf-8"
    );
}

void inventions(HTTPServerRequest req, HTTPServerResponse res)
{
    string contenu;

    try
    {
        auto liste = getAllInventions();

        JSONValue[] resultat;

        foreach (invention; liste)
        {
            resultat ~= invention.toJson();
        }

        contenu = JSONValue(resultat).toString();
    }
    catch (Exception e)
    {
        logError("Impossible de charger les archives.");

        res.statusCode = 500;

        res.writeBody(
            `{"error":"Archives indisponibles"}`,
            "application/json; charset=utf-8"
        );

        return;
    }

    res.writeBody(
        contenu,
        "application/json; charset=utf-8"
    );
}
