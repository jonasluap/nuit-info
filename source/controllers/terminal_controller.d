module controllers.terminal_controller;

import vibe.vibe;
import std.algorithm : canFind;
import std.uni : toLower;
import std.conv : to;
import std.file : exists;
import std.json : JSONValue;
import repositories.invention_repository : getAllInventions;
import repositories.state_repository : getVotes;
import services.invention_service;
import services.anomaly_service;
import services.simulation_service : sharedSnapshot;
import controllers.api_controller : number, voteFor;

bool wantsText(HTTPServerRequest req)
{
    auto agent = req.headers.get("User-Agent", "").toLower;
    auto accept = req.headers.get("Accept", "").toLower;
    return agent.canFind("curl/") || (accept.canFind("text/plain") && !accept.canFind("text/html"));
}

// Coupe aux limites UTF-8 ; chaque ligne produite reste sous 80 colonnes
// pour le corpus français fourni (pas de caractères pleine largeur).
private string wrap(string text, size_t width = 72)
{
    string result, line;
    size_t count = 0;
    foreach (dchar ch; text)
    {
        if (ch == '\n' || count >= width)
        {
            result ~= line ~ "\n";
            line = ""; count = 0;
            if (ch == '\n') continue;
        }
        line ~= ch.to!string;
        count++;
    }
    return result ~ line ~ "\n";
}

private string headline(string title)
{
    return "================================================================\n"
        ~ "  HUMANITY 2046 / " ~ title ~ "\n"
        ~ "================================================================\n";
}

void terminal(HTTPServerRequest req, HTTPServerResponse res)
{
    res.headers["Vary"] = "User-Agent, Accept";
    res.headers["Cache-Control"] = "no-store";
    if (!wantsText(req) && req.method == HTTPMethod.GET)
    {
        if (req.path == "/")
            res.redirect(exists("public/index.html") ? "/index.html" : "/archives.html");
        else res.redirect("/archives.html");
        return;
    }
    string outText;
    try
    {
        if (req.path == "/")
        {
            outText = headline("ARCHIVES TEMPORELLES") ~
                "Explorez les réussites de l'humanité de 2006 à 2046.\n"
                ~ "Distinguez les faits historiques des projections fictives.\n"
                ~ "Préservez les archives et votez pour vos innovations.\n\n"
                ~ "COMMANDES (ajoutez le chemin à l'adresse du site)\n"
                ~ "  /inventions       Liste des archives\n"
                ~ "  /timeline         Chronologie\n"
                ~ "  /categories       Salles du musée\n"
                ~ "  /stats            Statistiques\n"
                ~ "  /votes            Votes enregistrés\n"
                ~ "  POST /votes       curl -d 'id=1' https://VOTRE-SITE/votes\n"
                ~ "\nExemple : curl https://VOTRE-SITE/inventions\n";
        }
        else if (req.path == "/votes" && req.method == HTTPMethod.POST)
        {
            auto vote = voteFor(number(req.form.get("id", ""), "Identifiant"));
            outText = headline("VOTE ENREGISTRÉ") ~ "Archive #" ~ vote["id"].integer.to!string
                ~ " | Votes : " ~ vote["votes"].integer.to!string ~ "\n";
        }
        else
        {
            auto rows = getAllInventions();
            switch (req.path)
            {
                case "/inventions":
                case "/timeline":
                    outText = headline("CHRONOLOGIE");
                    foreach (row; selectInventions(rows))
                        outText ~= wrap("#" ~ row.id.to!string ~ " | " ~ row.year.to!string
                            ~ " | " ~ row.type ~ " | " ~ row.title);
                    break;
                case "/categories":
                    outText = headline("SALLES DU MUSÉE");
                    foreach (row; categories(rows).array)
                        outText ~= wrap(row["name"].str ~ " : " ~ row["count"].integer.to!string);
                    break;
                case "/stats":
                    auto data = stats(rows);
                    outText = headline("ÉTAT DES ARCHIVES")
                        ~ "Total : " ~ data["total"].integer.to!string ~ "\n"
                        ~ "Historiques : " ~ data["historical"].integer.to!string ~ "\n"
                        ~ "Fictives : " ~ data["future"].integer.to!string ~ "\n"
                        ~ "Anomalies de référence : " ~ data["errors"].integer.to!string ~ "\n";
                    auto current = sharedSnapshot();
                    auto live = current["stats"];
                    outText ~= "\nÉTAT DU LABORATOIRE PARTAGÉ\n"
                        ~ "Archives : " ~ live["raw"].integer.to!string ~ "\n"
                        ~ "Anomalies actives : " ~ live["errors"].integer.to!string ~ "\n"
                        ~ "Intégrité : " ~ live["score"].integer.to!string ~ "%\n";
                    break;
                case "/votes":
                    auto votes = getVotes();
                    outText = headline("VOTES");
                    foreach (row; rows)
                    {
                        auto key = row.id.to!string;
                        long count = 0;
                        if (auto item = key in votes.object) count = item.integer;
                        outText ~= wrap("#" ~ key ~ " | " ~ row.title ~ " | " ~ count.to!string);
                    }
                    break;
                default: throw new ApiError(404, "Écran inconnu.");
            }
        }
    }
    catch (ApiError e) { res.statusCode = e.status; outText = wrap(e.msg); }
    catch (Exception e) { res.statusCode = 500; outText = "Archives indisponibles.\n"; }
    res.writeBody(outText, "text/plain; charset=utf-8");
}
