module terminal.screens.history;

import std.array : appender;
import std.format : format;

import terminal.core.models;
import terminal.core.store;
import terminal.render.ansi;

/// Render `/journal` (or `/history`) traceability log screen.
string renderHistoryScreen(const ref StateSnapshot snap, string baseUrl)
{
    auto outBuf = appender!string();
    bool unstable = snap.findings.length > 0;

    outBuf.put(renderBanner(
        "04 / JOURNAL DES DÉCISIONS",
        "TRAÇABILITÉ DES CORRECTIONS · TERMINAL & WEB",
        format("%s ENTRÉES", snap.history.length),
        unstable
    ) ~ "\n\n");

    string[] lines;
    if (snap.history.length == 0)
    {
        lines ~= Ansi.muted ~ "Aucune décision enregistrée pour le moment." ~ Ansi.reset;
        lines ~= "";
        lines ~= Ansi.white ~ "Lancez puis corrigez une mission pour alimenter le journal :" ~ Ansi.reset;
        lines ~= "  " ~ Ansi.amber ~ format("curl -sL -d \"mission=date\" %s/missions", baseUrl) ~ Ansi.reset;
        lines ~= "  " ~ Ansi.amber ~ format("curl -sL -d \"action=accept&reason=Date+corrigee\" %s/missions/fix", baseUrl) ~ Ansi.reset;
    }
    else
    {
        // Most recent first (up to last 10 to stay crisp on screen)
        size_t startIdx = snap.history.length > 10 ? snap.history.length - 10 : 0;
        for (size_t k = snap.history.length; k > startIdx; k--)
        {
            const h = snap.history[k - 1];
            string badge;
            if (h.action == "Correction acceptée")
                badge = Ansi.green ~ "✓ " ~ h.action ~ Ansi.reset;
            else if (h.action == "À vérifier")
                badge = Ansi.amber ~ "▲ " ~ h.action ~ Ansi.reset;
            else
                badge = Ansi.muted ~ "↺ " ~ h.action ~ Ansi.reset;

            string stamp = h.date.length >= 19 ? h.date[0 .. 19] : h.date;
            lines ~= badge ~ " · " ~ Ansi.bold ~ Ansi.white ~ truncateVisible(h.title, 44) ~ Ansi.reset;
            foreach (w; wrapText(h.reason, 72))
                lines ~= "  " ~ Ansi.muted ~ w ~ Ansi.reset;
            lines ~= "  " ~ Ansi.teal ~ stamp ~ Ansi.reset
                ~ format("  │ conformité %d%% → %d%%", h.before.score, h.after.score);
            if (k - 1 > startIdx)
                lines ~= Ansi.border ~ "────────────────────────────────────────────────────────────────────────────" ~ Ansi.reset;
        }
    }

    outBuf.put(renderBox(format("HISTORIQUE RÉCENT (%s TOTAL)", snap.history.length), lines) ~ "\n\n");

    string[] nav = [
        Ansi.cyan ~ format("curl -sL %s/api/history", baseUrl) ~ Ansi.reset ~ Ansi.muted ~ "   Export JSON brut du journal" ~ Ansi.reset,
        Ansi.cyan ~ format("curl -sL %s/missions", baseUrl) ~ Ansi.reset ~ Ansi.muted ~ "      Retour aux enquêtes" ~ Ansi.reset
    ];
    outBuf.put(renderBox("ACTIONS", nav) ~ "\n");
    outBuf.put(renderFooter("Accueil : / · Archives : /archives · Scan 3D : /scan", baseUrl));
    return outBuf.data;
}
