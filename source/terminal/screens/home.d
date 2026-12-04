module terminal.screens.home;

import std.array : appender;
import std.file : readText;
import std.format : format;
import std.json : JSONValue, parseJSON;
import std.string : indexOf, lastIndexOf, strip;

import terminal.core.models;
import terminal.core.store;
import terminal.render.ansi;
import terminal.screens.museum : renderRoomList, renderArchiveIndex;

/// Render the default web gallery as a compact 80-column terminal page.
string renderHomeScreen(const ref StateSnapshot snap, string baseUrl)
{
    auto outBuf = appender!string();
    bool unstable = snap.findings.length > 0;
    JSONValue[] catalog;

    try
    {
        auto source = readText("public/js/future-catalog.js");
        auto equalsAt = source.indexOf('=');
        auto semicolonAt = source.lastIndexOf(';');
        if (equalsAt >= 0 && semicolonAt > equalsAt)
            catalog = parseJSON(source[equalsAt + 1 .. semicolonAt].strip).array;
    }
    catch (Exception e) { }

    outBuf.put(renderBanner(
        "HUMANITY 2046 // MUSÉE DE L’HUMANITÉ",
        "MUSÉE V19 · ARCHIVES 2006–2046 · OBJETS DE DEMAIN",
        unstable ? "RESTAURATION EN COURS" : "VISITE AUTONOME",
        unstable
    ) ~ "\n\n");

    outBuf.put(renderBox("ENTRÉE DU MUSÉE", [
        Ansi.bold ~ Ansi.white ~ "Explorez les quatre salles et l’exposition temporaire." ~ Ansi.reset,
        Ansi.white ~ "24 archives de 2006 à 2046 · 12 objets fictifs de 2045." ~ Ansi.reset,
        Ansi.teal ~ "Une exposition qui prend vie devant vous." ~ Ansi.reset,
        Ansi.muted ~ "Projection spéculative · simulation pédagogique" ~ Ansi.reset
    ]) ~ "\n\n");

    outBuf.put(renderRoomList() ~ "\n\n");
    outBuf.put(renderArchiveIndex(snap) ~ "\n\n");

    JSONValue first;
    if (catalog.length) first = catalog[0];
    string[] placard;
    placard ~= Ansi.violet ~ "                   .-''-.    .-''-." ~ Ansi.reset;
    placard ~= Ansi.violet ~ "                 .'  _   '. .'   _  '." ~ Ansi.reset;
    placard ~= Ansi.violet ~ "                /   (_)   V    (_)   \\" ~ Ansi.reset;
    placard ~= Ansi.violet ~ "               |       .-===-.       |" ~ Ansi.reset;
    placard ~= Ansi.violet ~ "               |      /  / \\  \\      |" ~ Ansi.reset;
    placard ~= Ansi.violet ~ "                \\     \\  \\_/  /     /" ~ Ansi.reset;
    placard ~= Ansi.violet ~ "                 '.     '.___.'     .'" ~ Ansi.reset;
    placard ~= Ansi.violet ~ "                   '-.           .-'" ~ Ansi.reset;
    placard ~= Ansi.violet ~ "                      '---.___.---'" ~ Ansi.reset;
    placard ~= "";
    if (catalog.length)
    {
        placard ~= Ansi.bold ~ Ansi.cyan ~ format("OBJET %03d / 2045", first["id"].integer) ~ Ansi.reset;
        placard ~= Ansi.muted ~ first["category"].str ~ " · " ~ first["subtitle"].str ~ Ansi.reset;
        placard ~= Ansi.bold ~ Ansi.white ~ first["name"].str ~ Ansi.reset;
        placard ~= Ansi.white ~ first["description"].str ~ Ansi.reset;
        placard ~= Ansi.muted ~ "De la science à la fiction :" ~ Ansi.reset;
        foreach (line; wrapText(first["science"].str, 72)) placard ~= line;
        placard ~= Ansi.muted ~ "Question humaine :" ~ Ansi.reset;
        foreach (line; wrapText(first["risk"].str, 72)) placard ~= line;
        placard ~= Ansi.teal ~ format("Interaction : %s (%s / %s)", first["control"].str,
            first["optionA"].str, first["optionB"].str) ~ Ansi.reset;
        placard ~= Ansi.muted ~ format("%s : — %s · valeur simulée", first["metric"].str,
            first["unit"].str) ~ Ansi.reset;
        placard ~= Ansi.amber ~ "Projection fictive · aucune donnée médicale réelle" ~ Ansi.reset;
    }
    else
        placard ~= Ansi.amber ~ "Catalogue d'exposition indisponible." ~ Ansi.reset;
    outBuf.put(renderBox("GALERIE · VISUEL ASCII ET CARTEL DE L'OBJET SÉLECTIONNÉ", placard) ~ "\n\n");

    string[] routeLines;
    auto routeRow = appender!string();
    foreach (i, item; catalog)
    {
        auto label = format("%02d %s", i + 1, item["name"].str);
        routeRow.put(padRightVisible(Ansi.cyan ~ label ~ Ansi.reset, 25));
        if ((i + 1) % 3 == 0)
        {
            routeLines ~= routeRow.data;
            routeRow = appender!string();
        }
    }
    if (routeRow.data.length) routeLines ~= routeRow.data;
    if (routeLines.length == 0) routeLines ~= "Exposition indisponible.";
    outBuf.put(renderBox(format("PARCOURS DE L'EXPOSITION · %02d PIÈCES", catalog.length), routeLines) ~ "\n\n");

    string[] conservation = [
        format("Archives : %s · pièces uniques : %s", snap.stats.raw, snap.stats.unique),
        format("Alertes actives : %s · conformité : %s%%", snap.stats.errors, snap.stats.score),
        snap.active.length ? "Mission en cours : " ~ snap.active : "Aucune crise de démonstration active.",
        "Les simulations portent sur une copie ; le catalogue original est conservé."
    ];
    outBuf.put(renderBox("ATELIER DE CONSERVATION · ÉTAT PARTAGÉ AVEC LE NAVIGATEUR", conservation,
        unstable ? Ansi.amber : Ansi.border) ~ "\n\n");

    string u = baseUrl;
    string[] navigation = [
        Ansi.cyan ~ "WEB /future-2045.html — Galerie 3D des objets de demain" ~ Ansi.reset,
        Ansi.cyan ~ "WEB /data-detective.html — Galerie et atelier de restauration" ~ Ansi.reset,
        Ansi.cyan ~ "WEB /archives.html — Catalogue et votes" ~ Ansi.reset,
        Ansi.teal ~ "CURL /museum-data — Toutes les fiches et tous les cartels" ~ Ansi.reset,
        Ansi.teal ~ "CURL /rooms · /gallery · /archives · /timeline" ~ Ansi.reset,
        Ansi.teal ~ "CURL /missions · /journal · /scan · /stats · /votes" ~ Ansi.reset,
        Ansi.teal ~ "CURL /nova · /sports — Guide et Sport Lab Decathlon" ~ Ansi.reset,
        Ansi.amber ~ format("Action : curl -sL -d \"mission=date\" %s/missions", u) ~ Ansi.reset
    ];
    outBuf.put(renderBox("NAVIGATION", navigation) ~ "\n");
    outBuf.put(renderFooter("HUMANITY 2046 · UTF-8 · 80 colonnes · visuel rendu en ASCII", baseUrl));
    return outBuf.data;
}
