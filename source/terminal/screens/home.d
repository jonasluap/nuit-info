module terminal.screens.home;

import std.algorithm : canFind;
import std.array : appender;
import std.format : format;

import terminal.core.models;
import terminal.core.store;
import terminal.render.ansi;

/// Render the root `/` screen (L'accueil : nom, propos en 3 lignes, état live, commandes).
string renderHomeScreen(const ref StateSnapshot snap, string baseUrl)
{
    auto outBuf = appender!string();
    bool unstable = snap.findings.length > 0;

    string badge = unstable ? "SIGNAL INSTABLE" : "SIGNAL STABLE";
    outBuf.put(renderBanner(
        "HUMANITY 2046 // MEMORY PROTOCOL",
        "LABORATOIRE D'INTÉGRITÉ DES ARCHIVES · MOTEUR D / VIBE.D",
        badge,
        unstable
    ) ~ "\n\n");

    // Purpose in 3 crisp lines (strictly <= 76 inner columns)
    string[] purposeLines = [
        Ansi.white ~ "1. Musée immersif reliant découvertes (2006–2026) et fictions (2027–2046)." ~ Ansi.reset,
        Ansi.white ~ "2. Protocole Data Detective : auditez la cohérence avec l'IA NOVA." ~ Ansi.reset,
        Ansi.teal  ~ "3. Stockage serveur partagé : chaque action curl met à jour le web." ~ Ansi.reset
    ];
    outBuf.put(renderBox("PROPOS DE L'APPLICATION", purposeLines) ~ "\n\n");

    // Side-by-side NOVA portrait + live server telemetry
    string moodColor = unstable ? Ansi.red : Ansi.cyan;
    string novaMsg = unstable
        ? format("Alerte : %s anomalie(s) active(s) dans le réseau mémoriel.", snap.findings.length)
        : "Réseau nominal. Choisissez une enquête ou lancez un scan 3D.";
    string activeLabel = snap.active.length > 0 ? snap.active : "aucune (référence saine)";

    string[] statusPanel = [
        moodColor ~ "   ╭───╮   " ~ Ansi.reset ~ Ansi.bold ~ Ansi.white ~ "NOVA / Gardienne mémorielle 2046" ~ Ansi.reset,
        moodColor ~ "  ╭┤◈ ◈├╮  " ~ Ansi.reset ~ truncateVisible(Ansi.muted ~ novaMsg ~ Ansi.reset, 65),
        moodColor ~ "  ╰┤ ═ ├╯  " ~ Ansi.reset ~ Ansi.border ~ "───────────────────────────────────────────────────────────────" ~ Ansi.reset,
        moodColor ~ "   ╰─┬─╯   " ~ Ansi.reset
            ~ format("Brutes: %s%2s%s  Uniques: %s%2s%s  Anomalies: %s%s%s  Types: %s%s/4%s",
                Ansi.cyan, snap.stats.raw, Ansi.reset,
                Ansi.cyan, snap.stats.unique, Ansi.reset,
                unstable ? Ansi.red : Ansi.green, snap.stats.errors, Ansi.reset,
                Ansi.violet, snap.resolvedKinds.length, Ansi.reset),
        moodColor ~ "  ╭──┴──╮  " ~ Ansi.reset
            ~ "Conformité : " ~ renderProgressBar(snap.stats.score, 22)
            ~ "  Mission : " ~ Ansi.amber ~ truncateVisible(activeLabel, 14) ~ Ansi.reset
    ];
    outBuf.put(renderBox("ÉTAT PARTAGÉ DU RÉSEAU", statusPanel, unstable ? Ansi.amber : Ansi.border) ~ "\n\n");

    // Command directory
    string u = baseUrl;
    string[] cmdLines = [
        Ansi.bold ~ Ansi.teal ~ "PARCOURS (ÉCRANS)" ~ Ansi.reset,
        "  " ~ Ansi.cyan ~ format("curl -sL %s/archives", u) ~ Ansi.reset ~ Ansi.muted ~ "          Registre & filtre (?q=Espace)" ~ Ansi.reset,
        "  " ~ Ansi.cyan ~ format("curl -sL %s/archives/3", u) ~ Ansi.reset ~ Ansi.muted ~ "        Fiche détaillée d'une archive" ~ Ansi.reset,
        "  " ~ Ansi.cyan ~ format("curl -sL %s/missions", u) ~ Ansi.reset ~ Ansi.muted ~ "          Les 4 enquêtes & diagnostics" ~ Ansi.reset,
        "  " ~ Ansi.cyan ~ format("curl -sL %s/journal", u) ~ Ansi.reset ~ Ansi.muted ~ "           Journal des décisions (audit)" ~ Ansi.reset,
        "",
        Ansi.bold ~ Ansi.teal ~ "INTERACTION (MODIFIE LE SERVEUR & LE SITE WEB)" ~ Ansi.reset,
        "  " ~ Ansi.amber ~ format("curl -sL -d \"mission=date\" %s/missions", u) ~ Ansi.reset,
        "     " ~ Ansi.muted ~ "Injecte la mission 02 (Rupture chronologique) côté serveur" ~ Ansi.reset,
        "  " ~ Ansi.amber ~ format("curl -sL -d \"action=accept&reason=Source+ok\" %s/missions/fix", u) ~ Ansi.reset,
        "     " ~ Ansi.muted ~ "Corrige l'anomalie et journalise (visible en terminal + web)" ~ Ansi.reset,
        "  " ~ Ansi.amber ~ format("curl -sL -X POST %s/reset", u) ~ Ansi.reset ~ Ansi.muted ~ "  Réinitialise (journal intact)" ~ Ansi.reset,
        "",
        Ansi.bold ~ Ansi.teal ~ "PANACHE (CARTOGRAPHIE & ANIMATION)" ~ Ansi.reset,
        "  " ~ Ansi.violet ~ format("curl -sL %s/scan", u) ~ Ansi.reset ~ Ansi.muted ~ "              Cartographie 3D ASCII fixe" ~ Ansi.reset,
        "  " ~ Ansi.violet ~ format("curl -sL %s/scan/live", u) ~ Ansi.reset ~ Ansi.muted ~ "         Scan orbital animé (< 3 secondes)" ~ Ansi.reset
    ];
    outBuf.put(renderBox("COMMANDES DISPONIBLES", cmdLines) ~ "\n");
    outBuf.put(renderFooter("UTF-8 · 80 col · Aucune balise HTML", baseUrl));
    return outBuf.data;
}
