module terminal.screens.radar;

import std.algorithm : sort;
import std.array : appender, replicate;
import std.format : format;
import std.math : cos, round, sin, sqrt;

import terminal.core.models;
import terminal.core.store;
import terminal.render.ansi;

private enum size_t CANVAS_W = 46;
private enum size_t CANVAS_H = 15;

private struct ProjectedNode
{
    size_t idx;
    int col;
    int row;
    double z;
    bool bad;
    string type;
    int id;
}

/// Render a 3D Fibonacci-projected ASCII/ANSI memory sphere + NOVA telemetry (80 cols).
string renderRadarFrame(const ref StateSnapshot snap, string baseUrl, double angle, int scanRow = -1, int stepPct = 100)
{
    auto outBuf = appender!string();
    bool unstable = snap.findings.length > 0;

    outBuf.put(renderBanner(
        "CARTOGRAPHIE MÉMORIELLE 3D",
        "PROJECTION SPHÉRIQUE DES ARCHIVES · ANALYSE ORBITALE",
        unstable ? "ANOMALIE DÉTECTÉE" : "RÉSEAU STABLE",
        unstable
    ) ~ "\n\n");

    // Prepare 2D character grid + ANSI color tag per cell
    char[CANVAS_W][CANVAS_H] grid;
    string[CANVAS_W][CANVAS_H] cellColor;
    foreach (r; 0 .. CANVAS_H)
    {
        foreach (c; 0 .. CANVAS_W)
        {
            grid[r][c] = ' ';
            cellColor[r][c] = "";
        }
    }

    // Subtle starfield & orbital ring matching memory-space.js
    foreach (j; 0 .. 34)
    {
        size_t sx = (j * 37 + 5) % CANVAS_W;
        size_t sy = (j * 13 + 2) % CANVAS_H;
        grid[sy][sx] = (j % 3 == 0) ? '+' : '.';
        cellColor[sy][sx] = Ansi.muted;
    }

    double cx = (CANVAS_W - 1) / 2.0;
    double cy = (CANVAS_H - 1) / 2.0;
    double rx = CANVAS_W * 0.41;
    double ry = CANVAS_H * 0.43;

    // Faint equatorial orbit ellipse
    foreach (k; 0 .. 48)
    {
        double a = k * 6.2831853 / 48.0;
        int ex = cast(int) round(cx + cos(a) * rx);
        int ey = cast(int) round(cy + sin(a) * ry * 0.42);
        if (ex >= 0 && ex < CANVAS_W && ey >= 0 && ey < CANVAS_H && grid[ey][ex] == ' ')
        {
            grid[ey][ex] = ':';
            cellColor[ey][ex] = Ansi.border;
        }
    }

    // Optional laser scan sweep row
    if (scanRow >= 0 && scanRow < CANVAS_H)
    {
        foreach (c; 0 .. CANVAS_W)
        {
            grid[scanRow][c] = '=';
            cellColor[scanRow][c] = Ansi.cyan;
        }
    }

    // Project archives onto Fibonacci sphere (mirrors public/js/memory-space.js)
    ProjectedNode[] nodes;
    size_t n = snap.data.length;
    foreach (i, const ref item; snap.data)
    {
        double yy = n > 0 ? 1.0 - 2.0 * (i + 0.5) / cast(double) n : 0.0;
        double rr = sqrt(1.0 - yy * yy);
        double a = i * 2.39996 + angle;
        double z = sin(a) * rr;
        double x = cos(a) * rr;
        double scale = 1.0 / (1.0 - z * 0.23);

        int px = cast(int) round(cx + x * rx * scale);
        int py = cast(int) round(cy + yy * ry * scale);

        bool isBad = false;
        foreach (const ref f; snap.findings)
        {
            if (f.index == i)
            {
                isBad = true;
                break;
            }
        }

        nodes ~= ProjectedNode(i, px, py, z, isBad, item.type, item.id);
    }

    nodes.sort!((a, b) => a.z < b.z);

    foreach (p; nodes)
    {
        if (p.col < 0 || p.col >= cast(int) CANVAS_W - 2 || p.row < 0 || p.row >= cast(int) CANVAS_H)
            continue;

        char glyph = p.bad ? 'X' : (p.type == "futur" ? '*' : 'O');
        string col = p.bad ? Ansi.red : (p.type == "futur" ? Ansi.violet : Ansi.cyan);

        grid[p.row][p.col] = glyph;
        cellColor[p.row][p.col] = col;

        string lbl = format("%02d", p.idx + 1);
        grid[p.row][p.col + 1] = lbl[0];
        cellColor[p.row][p.col + 1] = Ansi.white;
        grid[p.row][p.col + 2] = lbl[1];
        cellColor[p.row][p.col + 2] = Ansi.white;
    }

    // Right side panel (width = 27 chars inside 76-col inner box: 46 + " │ " + 27 = 76)
    string[CANVAS_H] side;
    side[0]  = Ansi.bold ~ Ansi.cyan ~ "TÉLÉMÉTRIE NOVA" ~ Ansi.reset;
    side[1]  = Ansi.border ~ replicate("─", 27) ~ Ansi.reset;
    side[2]  = format("Nœuds actifs : %s%2d%s", cast(string) Ansi.cyan, snap.data.length, cast(string) Ansi.reset);
    side[3]  = format("Anomalies    : %s%2d%s", cast(string) (unstable ? Ansi.red : Ansi.green), snap.findings.length, cast(string) Ansi.reset);
    side[4]  = "Conformité   : " ~ format("%s%3d%%%s", cast(string) (unstable ? Ansi.amber : Ansi.green), snap.stats.score, cast(string) Ansi.reset);
    side[5]  = renderProgressBar(snap.stats.score, 19);
    side[6]  = "";
    side[7]  = Ansi.bold ~ Ansi.teal ~ "LÉGENDE SPHÈRE" ~ Ansi.reset;
    side[8]  = Ansi.cyan ~ "O01" ~ Ansi.reset ~ " Archive historique";
    side[9]  = Ansi.violet ~ "*09" ~ Ansi.reset ~ " Projection fictive";
    side[10] = Ansi.red ~ "X02" ~ Ansi.reset ~ " Signal corrompu";
    side[11] = "";
    side[12] = stepPct < 100
        ? Ansi.amber ~ format("Scan : %3d%% en cours...", stepPct) ~ Ansi.reset
        : Ansi.green ~ "✓ Scan orbital terminé" ~ Ansi.reset;
    side[13] = unstable
        ? Ansi.red ~ "Alerte : corruption active" ~ Ansi.reset
        : Ansi.muted ~ "Intégrité nominale." ~ Ansi.reset;
    side[14] = Ansi.muted ~ format("Types restaurés : %d/4", snap.resolvedKinds.length) ~ Ansi.reset;

    string[] boxLines;
    foreach (r; 0 .. CANVAS_H)
    {
        auto rowBuf = appender!string();
        string prevCol = "";
        foreach (c; 0 .. CANVAS_W)
        {
            string col = cellColor[r][c];
            if (col != prevCol)
            {
                if (prevCol.length > 0)
                    rowBuf.put(cast(string) Ansi.reset);
                if (col.length > 0)
                    rowBuf.put(col);
                prevCol = col;
            }
            // Replace placeholder ASCII symbols with crisp UTF-8 single-width glyphs
            char ch = grid[r][c];
            if (ch == 'O')
                rowBuf.put("●");
            else if (ch == '*')
                rowBuf.put("◇");
            else if (ch == 'X')
                rowBuf.put("✕");
            else if (ch == '=')
                rowBuf.put("═");
            else
                rowBuf.put(ch);
        }
        if (prevCol.length > 0)
            rowBuf.put(cast(string) Ansi.reset);

        rowBuf.put(Ansi.border ~ " │ " ~ Ansi.reset);
        rowBuf.put(padRightVisible(side[r], 27));
        boxLines ~= rowBuf.data;
    }

    outBuf.put(renderBox("01 / SPHÈRE MÉMORIELLE", boxLines) ~ "\n\n");

    string[] footPanel = [
        unstable
            ? Ansi.amber ~ format("Réparer l'anomalie : curl -sL -d \"action=accept&reason=Scan+valide\" %s/missions/fix", baseUrl) ~ Ansi.reset
            : Ansi.cyan ~ format("Simuler une panne  : curl -sL -d \"mission=date\" %s/missions", baseUrl) ~ Ansi.reset,
        Ansi.violet ~ format("Version animée (<3s) : curl -sL %s/scan/live", baseUrl) ~ Ansi.reset
    ];
    outBuf.put(renderBox("CONTRÔLES RADAR", footPanel) ~ "\n");
    outBuf.put(renderFooter("Accueil : / · Archives : /archives · Missions : /missions", baseUrl));
    return outBuf.data;
}
