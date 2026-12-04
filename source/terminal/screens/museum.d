module terminal.screens.museum;

import std.json : JSONValue, parseJSON;
import std.file : readText;
import std.string : indexOf, lastIndexOf, strip, split;
import std.conv : to;
import std.format : format;
import std.algorithm : canFind;
import terminal.core.store : StateSnapshot;
import terminal.screens.archives : renderArchiveDetailScreen;
import terminal.render.ansi;
import services.chameleon_service : evaluateProfile;

private struct Room {
    string id;
    string title;
    int[] ids;
}

private Room[] rooms() {
    return [
        Room("body", "Le corps augmenté", [13,21]),
        Room("communication", "Les frontières de la pensée", [18,19]),
        Room("mobility", "La ville de demain", [15,22]),
        Room("culture", "Les mémoires du vivant", [23,24]),
        Room("insolite", "Les objets disparus", [14,17,16,20])
    ];
}

private JSONValue[] catalog() {
    auto source = readText("public/js/future-catalog.js");
    auto a = source.indexOf('=');
    auto b = source.lastIndexOf(';');
    return parseJSON(source[a + 1 .. b].strip).array;
}

private string[] exhibitLines(JSONValue[] items, const(int)[] ids) {
    string[] lines;
    foreach (id; ids)
        foreach (item; items)
            if (item["id"].integer == id)
                lines ~= format("#%s %s — /gallery/%s", id, item["name"].str, id);
    return lines;
}

string renderRoomList() {
    string[] lines;
    foreach (room; rooms()) {
        lines ~= room.title ~ " — /rooms/" ~ room.id;
        lines ~= "  " ~ room.ids.length.to!string ~ " pièces fictives de 2045";
    }
    return renderBox("PLAN DU MUSÉE · 4 SALLES + EXPOSITION TEMPORAIRE", lines);
}

string renderRoomScreen(string id, string url, out bool found) {
    if (id == "habitat") id = "mobility";
    if (id == "ocean") id = "culture";
    found = !id.length;
    string output = renderBanner("PLAN DU MUSÉE", "MÊMES SALLES QUE LE MUSÉE WEB V19", "VISITE") ~ "\n\n";
    if (!id.length)
        output ~= renderRoomList();
    else {
        foreach (room; rooms()) {
            if (room.id != id) continue;
            found = true;
            output ~= renderBox(room.title, exhibitLines(catalog(), room.ids));
            break;
        }
        if (!found) output ~= renderBox("SALLE INTROUVABLE", ["Consultez /rooms."]);
    }
    return output ~ "\n\n" ~ renderBox("NAVIGATION", ["/rooms · /gallery · /timeline · /archives", "WEB : /museum-plan.html"]) ~ "\n" ~ renderFooter("Retour : /", url);
}

string renderGalleryScreen(int id, string url, out bool found) {
    auto items = catalog();
    found = id == 0;
    string output = renderBanner("LES OBJETS DE DEMAIN", "EXPOSITION FICTIVE · 2045", "GALERIE") ~ "\n\n";
    if (id == 0) {
        foreach (room; rooms())
            output ~= renderBox(room.title, exhibitLines(items, room.ids)) ~ "\n\n";
    } else {
        foreach (item; items) {
            if (item["id"].integer != id) continue;
            found = true;
            string[] lines = [item["name"].str, item["subtitle"].str, "Catégorie : " ~ item["category"].str, "Année : 2045 · Projection fictive"];
            foreach (key; ["description", "science", "risk"]) {
                lines ~= "";
                lines ~= key == "description" ? "Description" : key == "science" ? "De la science à la fiction" : "Question humaine";
                lines ~= wrapText(item[key].str, 74);
            }
            lines ~= "";
            lines ~= wrapText("Interaction : " ~ item["control"].str ~ " — " ~ item["optionA"].str ~ " / " ~ item["optionB"].str, 74);
            lines ~= wrapText("Indicateur simulé : " ~ item["metric"].str ~ " (" ~ item["unit"].str ~ ")", 74);
            lines ~= "Simulation interactive disponible dans la galerie web.";
            output ~= renderBox("CARTEL", lines) ~ "\n\n";
            output ~= renderBox("LIENS", ["/archives/" ~ id.to!string, "/future-2045.html?exhibit=" ~ id.to!string]) ~ "\n\n";
            break;
        }
        if (!found) output ~= renderBox("OBJET INTROUVABLE", ["Consultez /gallery."]) ~ "\n\n";
    }
    return output ~ renderFooter("Retour : /gallery · /rooms · /", url);
}

string renderNovaScreen(const ref StateSnapshot snap, string url) {
    string[] lines = ["Bonjour, voyageur. Je suis NOVA, guide du musée.", "Je vous accompagne dans les mêmes archives que le site web."];
    if (snap.findings.length) {
        lines ~= format("J’ai détecté %s anomalie(s).", snap.findings.length);
        foreach (finding; snap.findings) lines ~= wrapText(finding.msg, 74);
        lines ~= "Consultez /missions pour comparer les preuves.";
    } else {
        lines ~= "Aucune anomalie active. Explorez les salles et les archives.";
    }
    lines ~= format("Intégrité : %s%% · archives uniques : %s", snap.stats.score, snap.stats.unique);
    lines ~= "Les décisions sont conservées dans /journal.";
    return renderBanner("NOVA / GUIDE", "ASSISTANT CONTEXTUEL · VERSION TEXTE", "ACTIF") ~ "\n\n" ~ renderBox("MESSAGE DE NOVA", lines) ~ "\n\n" ~ renderBox("NAVIGATION", ["/rooms · /gallery · /missions · /journal · /sports"]) ~ "\n" ~ renderFooter("Retour : /", url);
}

string renderSportsScreen(string product, string eventsRaw, string url, out bool found) {
    found = product == "" || product == "velo" || product == "chaussettes";
    string output = renderBanner("SPORT LAB", "DECATHLON · FICHES CAMÉLÉON", "ADAPTATIF") ~ "\n\n";
    if (!found) return output ~ renderBox("PRODUIT INTROUVABLE", ["Consultez /sports."]);
    if (!product.length) {
        return output ~ renderBox("CHOISIR UN PRODUIT", ["/sports/velo — Vélo gravel", "/sports/chaussettes — Chaussettes de tennis", "WEB : /sport-lab/index.html"]) ~ "\n" ~ renderFooter("Retour : /", url);
    }
    string[] events;
    if (eventsRaw.length) events = eventsRaw.split(",");
    auto profile = evaluateProfile(product, events);
    auto data = parseJSON(readText("public/sport-lab/data/" ~ product ~ ".json"));
    string[] lines = wrapText(data["webLabel"].str, 74);
    lines ~= wrapText(data["brandLabel"].str ~ " — données Decathlon fournies", 74);
    lines ~= "";
    lines ~= wrapText(data["catchline"].str, 74);
    bool pro = profile["eligible"].boolean;
    lines ~= "";
    lines ~= pro ? "MODE PRO · fiche technique adaptée" : "MODE SIMPLE · présentation essentielle";
    size_t count = 0;
    foreach (benefit; data["productBenefits"].array) {
        if (!pro && count >= 3) break;
        lines ~= wrapText(benefit["productBenefitLabel"].str ~ " : " ~ benefit["productBenefitValue"].str, 74);
        ++count;
    }
    if (pro) {
        lines ~= "";
        lines ~= "Entretien";
        foreach (care; data["careInstructions"].array)
            lines ~= wrapText(care["name"].str, 74);
        lines ~= "Comparateur interactif et outils de calcul : interface web.";
    }
    output ~= renderBox("FICHE PRODUIT", lines) ~ "\n\n";
    string[] instructions = ["Le même moteur D calcule le profil à partir de vos interactions.", "Ajoutez les événements dans le paramètre events :", "spec, component, compare, definition, maintenance, advanced", product == "velo" ? "geometry : cadre et géométrie" : "material : composition et matériaux", "Exemple d’interactions :", product == "velo" ? "/sports/velo?events=spec,geometry,component" : "/sports/chaussettes?events=spec,material,component", "Sans events : retour à la fiche simple.", "Le profil est calculé par requête et n’est pas enregistré."];
    return output ~ renderBox("ADAPTATION", instructions) ~ "\n" ~ renderFooter("Retour : /sports · /", url);
}

string renderArchiveIndex(const ref StateSnapshot snap) {
    string[] lines;
    foreach (r; snap.base)
        lines ~= wrapText(format("#%s · %s · %s · %s", r.id, r.year, r.title, r.type), 74);
    lines ~= "Toutes les fiches détaillées : /museum-data";
    return renderBox("CATALOGUE COMPLET · 2006–2046", lines);
}

string renderMuseumData(const ref StateSnapshot snap, string url) {
    // The full reference is intentionally distinct from the current simulation.
    StateSnapshot reference;
    reference.base = snap.base.dup;
    reference.data = snap.base.dup;
    string output = renderBanner("CATALOGUE INTÉGRAL", "RÉFÉRENCE DU MUSÉE · 24 ARCHIVES ET 12 CARTELS", "DONNÉES") ~ "\n\n";
    output ~= renderRoomList() ~ "\n\n";
    foreach (r; reference.data)
        output ~= renderArchiveDetailScreen(reference, r.id, url) ~ "\n\n";
    foreach (item; catalog()) {
        bool found;
        output ~= renderGalleryScreen(cast(int)item["id"].integer, url, found) ~ "\n\n";
    }
    output ~= renderBox("AUTRES DONNÉES ET INTERACTIONS", ["/missions · /stats · /journal · /votes · /nova", "/sports/velo · /sports/chaussettes", "/api/inventions — Catalogue JSON original"]);
    return output ~ "\n" ~ renderFooter("Retour : /", url);
}
