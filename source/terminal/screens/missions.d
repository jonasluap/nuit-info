module terminal.screens.missions;

import std.algorithm : canFind;
import std.array : appender;
import std.format : format;

import terminal.core.models;
import terminal.core.rules;
import terminal.core.store;
import terminal.render.ansi;

/// Render `/missions` (and `/missions/<kind>` or `/quiz`) screen with interactive instructions.
string renderMissionsScreen(const ref StateSnapshot snap, string baseUrl, string focusKind = "")
{
    auto outBuf = appender!string();
    bool unstable = snap.findings.length > 0;

    outBuf.put(renderBanner(
        "01-02 / ENQUÊTES & DIAGNOSTIC",
        "QUATRE SCÉNARIOS REPRODUCTIBLES · DATA DETECTIVE 2046",
        format("%s / 4 RESTAURÉS", snap.resolvedKinds.length),
        unstable
    ) ~ "\n\n");

    // 1. Missions list
    string[] missionLines;
    foreach (m; MISSIONS)
    {
        bool isActive = (snap.active == m.kind);
        bool isRestored = canFind(snap.resolvedKinds, m.kind);
        bool isFocused = (focusKind == m.kind);

        string marker = isActive
            ? Ansi.amber ~ "► ACTIF   " ~ Ansi.reset
            : (isRestored ? Ansi.green ~ "✓ RESTAURÉ" ~ Ansi.reset : Ansi.muted ~ "○ À FAIRE " ~ Ansi.reset);

        string title = (isActive || isFocused ? Ansi.bold ~ Ansi.cyan : Ansi.white)
            ~ format("%s · %s", m.code, m.title) ~ Ansi.reset;

        missionLines ~= marker ~ " " ~ padRightVisible(title, 34) ~ " "
            ~ Ansi.muted ~ format("[%s]", m.kind) ~ Ansi.reset;
        missionLines ~= "           " ~ Ansi.muted ~ m.description ~ Ansi.reset;
    }
    outBuf.put(renderBox("01 / CHOISIR UNE ENQUÊTE", missionLines) ~ "\n\n");

    // 2. Diagnosis & Before/After comparison if anomalies are active
    if (snap.findings.length == 0)
    {
        string[] idleDiag = [
            Ansi.green ~ "✓ Aucun écart détecté par les quatre règles (conformité 100%)." ~ Ansi.reset,
            "",
            Ansi.white ~ "Pour lancer une enquête et tester la réparation :" ~ Ansi.reset,
            "  " ~ Ansi.amber ~ format("curl -sL -d \"mission=date\" %s/missions", baseUrl) ~ Ansi.reset,
            "  " ~ Ansi.muted ~ "(Autres missions : duplicate, source, type ou 1..4)" ~ Ansi.reset
        ];
        outBuf.put(renderBox("02 / DIAGNOSTIC ACTUEL", idleDiag) ~ "\n\n");
    }
    else
    {
        const f = snap.findings[0];
        const affected = snap.data[f.index];
        Invention[] proposedRows;
        bool canFix = applyFix(snap.data, snap.base, f, proposedRows);
        Stats afterStats = canFix ? computeStats(proposedRows) : snap.stats;

        string afterDesc;
        if (!canFix)
            afterDesc = "Vérification manuelle requise";
        else if (f.kind == "duplicate")
            afterDesc = "Doublon supprimé du registre";
        else
        {
            const prop = proposedRows[f.index];
            afterDesc = format("%d · %s · %s", prop.year, prop.type, prop.source.length > 0 ? "Source OK" : "Sans source");
        }

        string beforeDesc = format("%d · %s · %s",
            affected.year, affected.type, affected.source.length > 0 ? "Source OK" : "Sans source");

        string[] diagLines = [
            Ansi.red ~ format("▲ Anomalie [%s] : %s — %s", f.key, affected.title, f.msg) ~ Ansi.reset,
            "",
            Ansi.bold ~ Ansi.muted ~ padRightVisible("AVANT (CORROMPU)", 37) ~ "│ " ~ Ansi.cyan ~ "APRÈS (PROPOSITION)" ~ Ansi.reset,
            padRightVisible(format("Score : %s%d%%%s (%d anomalies)", cast(string) Ansi.red, snap.stats.score, cast(string) Ansi.reset, snap.stats.errors), 37)
                ~ "│ " ~ format("Score : %s%d%%%s (%d anomalies)", cast(string) Ansi.green, afterStats.score, cast(string) Ansi.reset, afterStats.errors),
            padRightVisible(Ansi.muted ~ truncateVisible(beforeDesc, 36) ~ Ansi.reset, 37)
                ~ "│ " ~ Ansi.white ~ truncateVisible(afterDesc, 36) ~ Ansi.reset,
            "",
            Ansi.bold ~ Ansi.teal ~ "ACTION TERMINAL (MODIFIE TERMINAL + SITE WEB) :" ~ Ansi.reset,
            "  " ~ Ansi.amber ~ format("curl -sL -d \"action=accept&reason=Correction+archive\" %s/missions/fix", baseUrl) ~ Ansi.reset,
            "  " ~ Ansi.muted ~ format("Ou mise en attente : curl -sL -d \"action=review&reason=A+verifier\" %s/missions/fix", baseUrl) ~ Ansi.reset
        ];
        outBuf.put(renderBox("02 / ANALYSE DES PREUVES", diagLines, Ansi.amber) ~ "\n");
    }

    outBuf.put(renderFooter("Journal : /journal · Radar : /scan · Accueil : /", baseUrl));
    return outBuf.data;
}

/// Render the response to a mutating POST action (`mission`, `accept`, `review`, `reset`).
string renderActionResultScreen(const ref ActionResult res, string baseUrl)
{
    auto outBuf = appender!string();

    if (!res.ok)
    {
        outBuf.put(renderBanner("OPÉRATION REFUSÉE", "PROTOCOLE DATA DETECTIVE 2046", "ERREUR", true) ~ "\n\n");
        outBuf.put(renderBox("DÉTAIL", [
            Ansi.red ~ "✕ " ~ res.error ~ Ansi.reset,
            "",
            Ansi.cyan ~ format("Voir l'état des missions : curl -sL %s/missions", baseUrl) ~ Ansi.reset
        ], Ansi.red) ~ "\n");
        outBuf.put(renderFooter("Accueil : / · Missions : /missions", baseUrl));
        return outBuf.data;
    }

    bool unstable = res.snapshot.findings.length > 0;
    string badge = res.actionKind == "accept" ? "RESTAURÉ" : (unstable ? "ANOMALIE ACTIVE" : "SYNCHRONISÉ");

    outBuf.put(renderBanner(
        "ÉTAT SERVEUR MIS À JOUR",
        "SYNCHRONISÉ ENTRE TERMINAL CURL ET INTERFACE WEB",
        badge,
        unstable
    ) ~ "\n\n");

    string[] summary = [
        (res.actionKind == "accept" ? Ansi.green ~ "✓ " : Ansi.cyan ~ "◈ ") ~ res.message ~ Ansi.reset,
        "",
        Ansi.bold ~ "Impact sur la conformité :" ~ Ansi.reset,
        format("  Avant : %s%3d%%%s (%d anomalies)  ──►  Après : %s%3d%%%s (%d anomalies)",
            cast(string) (res.before.score < 100 ? Ansi.amber : Ansi.green), res.before.score, cast(string) Ansi.reset, res.before.errors,
            cast(string) (res.after.score == 100 ? Ansi.green : Ansi.amber), res.after.score, cast(string) Ansi.reset, res.after.errors),
        "  Jauge : " ~ renderProgressBar(res.after.score, 26)
            ~ format("  Types restaurés : %s%d / 4%s", cast(string) Ansi.violet, res.snapshot.resolvedKinds.length, cast(string) Ansi.reset)
    ];

    if (unstable)
    {
        const f = res.snapshot.findings[0];
        summary ~= "";
        summary ~= Ansi.red ~ format("Anomalie détectée : %s (%s)", res.snapshot.data[f.index].title, f.msg) ~ Ansi.reset;
        summary ~= Ansi.amber ~ format("Corriger maintenant : curl -sL -d \"action=accept&reason=Archive+restauree\" %s/missions/fix", baseUrl) ~ Ansi.reset;
    }
    else
    {
        summary ~= "";
        summary ~= Ansi.teal ~ format("Vérifiez le journal : curl -sL %s/journal", baseUrl) ~ Ansi.reset;
        summary ~= Ansi.muted ~ format("Ou ouvrez %s dans votre navigateur pour voir le changement !", baseUrl) ~ Ansi.reset;
    }

    outBuf.put(renderBox("CONFIRMATION", summary, unstable ? Ansi.amber : Ansi.green) ~ "\n");
    outBuf.put(renderFooter("Journal : /journal · Scan 3D : /scan · Accueil : /", baseUrl));
    return outBuf.data;
}
