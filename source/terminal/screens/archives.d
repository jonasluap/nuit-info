module terminal.screens.archives;

import std.algorithm : canFind;
import std.array : appender, replicate;
import std.conv : to;
import std.format : format;
import std.string : toLower;
import std.utf : byDchar;

import terminal.core.models;
import terminal.core.store;
import terminal.render.ansi;

/// Render the `/archives` (or `/inventions`) 80-column table, optionally filtered by `query`.
string renderArchivesScreen(const ref StateSnapshot snap, string baseUrl, string query = "")
{
    auto outBuf = appender!string();
    bool unstable = snap.findings.length > 0;
    string qLower = toLower(query);

    outBuf.put(renderBanner(
        "03 / REGISTRE DES ARCHIVES",
        query.length > 0
            ? format("FILTRE ACTIF : \"%s\" · HUMANITY 2046", query)
            : "CATALOGUE HISTORIQUE (2006–2026) & PROJECTIONS (2027–2046)",
        format("%s/%s CONFORMES", snap.stats.raw - countAffectedRows(snap.findings), snap.stats.raw),
        unstable
    ) ~ "\n\n");

    // Table header inside 80-column box (inner width = 76)
    // Columns: ID(3) + sp(1) + TITRE(30) + sp(1) + ANNEE(5) + sp(1) + NATURE(10) + sp(1) + STATUT(24) = 76
    string header = Ansi.bold ~ Ansi.muted
        ~ padRightVisible("ID", 3) ~ " "
        ~ padRightVisible("ARCHIVE / CATÉGORIE", 30) ~ " "
        ~ padRightVisible("ANNÉE", 5) ~ " "
        ~ padRightVisible("NATURE", 10) ~ " "
        ~ padRightVisible("CONTRÔLE", 24)
        ~ Ansi.reset;

    string divider = Ansi.border ~ replicate("─", 76) ~ Ansi.reset;
    string[] rows;
    rows ~= header;
    rows ~= divider;

    size_t shown = 0;
    foreach (idx, const ref r; snap.data)
    {
        if (qLower.length > 0)
        {
            string haystack = toLower(format("%s %s %s %s", r.id, r.title, r.year, r.category));
            if (!canFind(haystack, qLower))
                continue;
        }

        shown++;
        string[] rowIssues;
        foreach (const ref f; snap.findings)
        {
            if (f.index == idx)
                rowIssues ~= f.msg;
        }

        bool hasErr = rowIssues.length > 0;
        string natureBadge = r.type == "futur"
            ? Ansi.violet ~ "◇ Futur   " ~ Ansi.reset
            : Ansi.cyan   ~ "● Histor. " ~ Ansi.reset;

        string statusText = hasErr
            ? Ansi.red ~ "✕ " ~ truncateVisible(rowIssues[0], 22) ~ Ansi.reset
            : Ansi.green ~ "✓ Conforme" ~ Ansi.reset;

        string titleCol = truncateVisible(r.title ~ " · " ~ r.category, 30);
        string yearStr = format("%4d ", r.year);
        if (r.year < 2006 || r.year > 2046)
            yearStr = Ansi.red ~ yearStr ~ Ansi.reset;

        string line = Ansi.muted ~ format("%02d ", r.id) ~ Ansi.reset ~ " "
            ~ (hasErr ? Ansi.amber : Ansi.white) ~ padRightVisible(titleCol, 30) ~ Ansi.reset ~ " "
            ~ padRightVisible(yearStr, 5) ~ " "
            ~ padRightVisible(natureBadge, 10) ~ " "
            ~ padRightVisible(statusText, 24);
        rows ~= line;
    }

    if (shown == 0)
    {
        rows ~= Ansi.amber ~ "Aucune archive ne correspond au filtre demandé." ~ Ansi.reset;
    }

    outBuf.put(renderBox(format("REGISTRE (%s ENTRÉES AFFICHÉES)", shown), rows) ~ "\n\n");

    string[] tips = [
        Ansi.cyan ~ format("curl -sL %s/archives/3", baseUrl) ~ Ansi.reset
            ~ Ansi.muted ~ "          Inspecter une archive en détail" ~ Ansi.reset,
        Ansi.cyan ~ format("curl -sL \"%s/archives?q=Espace\"", baseUrl) ~ Ansi.reset
            ~ Ansi.muted ~ "  Filtrer par thème ou année" ~ Ansi.reset,
        Ansi.cyan ~ format("curl -sL %s/missions", baseUrl) ~ Ansi.reset
            ~ Ansi.muted ~ "            Voir les enquêtes d'intégrité" ~ Ansi.reset
    ];
    outBuf.put(renderBox("NAVIGATION", tips) ~ "\n");
    outBuf.put(renderFooter("Écran /archives · Retour accueil : /", baseUrl));
    return outBuf.data;
}

/// Render `/archives/<id>` single-record detail screen.
string renderArchiveDetailScreen(const ref StateSnapshot snap, int id, string baseUrl)
{
    auto outBuf = appender!string();

    ptrdiff_t foundIdx = -1;
    foreach (idx, const ref r; snap.data)
    {
        if (r.id == id)
        {
            foundIdx = cast(ptrdiff_t) idx;
            break;
        }
    }

    if (foundIdx < 0)
    {
        outBuf.put(renderBanner("ARCHIVE INTROUVABLE", "CODE 404 · REGISTRE HUMANITY 2046", "ABSENT", true) ~ "\n\n");
        outBuf.put(renderBox("ERREUR", [
            Ansi.red ~ format("Aucune archive avec l'identifiant #%s.", id) ~ Ansi.reset,
            Ansi.cyan ~ format("Consultez la liste : curl -sL %s/archives", baseUrl) ~ Ansi.reset
        ], Ansi.red) ~ "\n");
        outBuf.put(renderFooter("Retour : /archives", baseUrl));
        return outBuf.data;
    }

    const r = snap.data[cast(size_t) foundIdx];
    string[] issues;
    foreach (const ref f; snap.findings)
    {
        if (f.index == cast(size_t) foundIdx)
            issues ~= f.msg;
    }

    bool hasErr = issues.length > 0;
    outBuf.put(renderBanner(
        format("ARCHIVE #%02d // %s", r.id, r.title),
        format("CATÉGORIE : %s · ANNÉE : %d", r.category, r.year),
        hasErr ? "ANOMALIE" : "CONFORME",
        hasErr
    ) ~ "\n\n");

    string[] card;
    card ~= Ansi.bold ~ Ansi.cyan ~ "Titre      : " ~ Ansi.reset ~ Ansi.white ~ r.title ~ Ansi.reset;
    card ~= Ansi.bold ~ Ansi.cyan ~ "Année      : " ~ Ansi.reset ~ format("%d", r.year);
    card ~= Ansi.bold ~ Ansi.cyan ~ "Catégorie  : " ~ Ansi.reset ~ r.category;
    card ~= Ansi.bold ~ Ansi.cyan ~ "Nature     : " ~ Ansi.reset
        ~ (r.type == "futur" ? Ansi.violet ~ "Projection fictive (2027–2046)" : Ansi.cyan ~ "Archive historique (2006–2026)")
        ~ Ansi.reset;
    card ~= Ansi.bold ~ Ansi.cyan ~ "Source :" ~ Ansi.reset;
    if (!r.source.length) card ~= "Aucune (scénario fictif ou source perdue)";
    else {
        string segment;
        size_t width;
        foreach (dchar ch; r.source.byDchar) {
            segment ~= ch.to!string;
            if (++width == 74) { card ~= segment; segment = ""; width = 0; }
        }
        if (segment.length) card ~= segment;
    }
    card ~= "";
    card ~= Ansi.bold ~ Ansi.cyan ~ "Description :" ~ Ansi.reset;
    foreach (line; wrapText(r.description, 74))
        card ~= "  " ~ line;

    card ~= "";
    if (hasErr)
    {
        card ~= Ansi.red ~ "Contrôle d'intégrité : " ~ issues[0] ~ Ansi.reset;
        card ~= Ansi.amber ~ format("Corriger : curl -sL -d \"action=accept&reason=Archive+restauree\" %s/missions/fix", baseUrl) ~ Ansi.reset;
    }
    else
    {
        card ~= Ansi.green ~ "Contrôle d'intégrité : ✓ Toutes les règles sont respectées." ~ Ansi.reset;
    }

    outBuf.put(renderBox("FICHE DÉTAILLÉE", card, hasErr ? Ansi.amber : Ansi.border) ~ "\n\n");
    outBuf.put(renderFooter(format("Liste complète : curl -sL %s/archives", baseUrl), baseUrl));
    return outBuf.data;
}

private size_t countAffectedRows(const(Finding)[] findings) pure
{
    bool[size_t] seen;
    foreach (const ref f; findings)
        seen[f.index] = true;
    return seen.length;
}
