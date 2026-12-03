module terminal.render.ansi;

import std.algorithm : max, min;
import std.array : appender, replicate;
import std.conv : to;
import std.format : format;
import std.string : splitLines, strip, stripRight;
import std.utf : byDchar;

enum size_t TERM_WIDTH = 80;

/// ANSI SGR palette tuned for Humanity 2046 (cyan, violet, amber, crimson).
enum Ansi : string
{
    reset   = "\x1b[0m",
    bold    = "\x1b[1m",
    dim     = "\x1b[2m",
    italic  = "\x1b[3m",
    cyan    = "\x1b[38;5;86m",
    teal    = "\x1b[38;5;44m",
    blue    = "\x1b[38;5;75m",
    violet  = "\x1b[38;5;141m",
    amber   = "\x1b[38;5;215m",
    red     = "\x1b[38;5;203m",
    green   = "\x1b[38;5;120m",
    white   = "\x1b[38;5;255m",
    muted   = "\x1b[38;5;246m",
    border  = "\x1b[38;5;60m",
    bgDeep  = "\x1b[48;5;17m",
    clearScreen = "\x1b[H\x1b[2J"
}

/// Compute visible column width of a UTF-8 string while ignoring ANSI CSI sequences.
size_t visualWidth(string text) pure
{
    size_t cols = 0;
    bool inEsc = false;

    foreach (dchar ch; text.byDchar)
    {
        if (inEsc)
        {
            if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z'))
                inEsc = false;
            continue;
        }
        if (ch == '\x1b')
        {
            inEsc = true;
            continue;
        }
        if (ch == '\r' || ch == '\n')
            continue;
        cols++;
    }
    return cols;
}

/// Truncate a string (which may contain ANSI escapes) to at most `maxCols` visible columns,
/// appending `suffix` (e.g. "…") if truncated and resetting ANSI at the end if clipped.
string truncateVisible(string text, size_t maxCols, string suffix = "…") pure
{
    if (visualWidth(text) <= maxCols)
        return text;

    size_t suffixW = visualWidth(suffix);
    size_t target = maxCols > suffixW ? maxCols - suffixW : 0;

    auto buf = appender!string();
    size_t cols = 0;
    bool inEsc = false;
    bool sawEsc = false;

    foreach (dchar ch; text.byDchar)
    {
        if (inEsc)
        {
            buf.put(ch);
            if ((ch >= 'A' && ch <= 'Z') || (ch >= 'a' && ch <= 'z'))
                inEsc = false;
            continue;
        }
        if (ch == '\x1b')
        {
            inEsc = true;
            sawEsc = true;
            buf.put(ch);
            continue;
        }
        if (ch == '\r' || ch == '\n')
            continue;
        if (cols >= target)
            break;
        buf.put(ch);
        cols++;
    }

    if (maxCols >= suffixW)
        buf.put(suffix);
    if (sawEsc)
        buf.put(cast(string) Ansi.reset);
    return buf.data;
}

/// Pad a string on the right with spaces to reach `targetCols` visible columns.
string padRightVisible(string text, size_t targetCols) pure
{
    string clipped = truncateVisible(text, targetCols);
    size_t w = visualWidth(clipped);
    if (w >= targetCols)
        return clipped;
    return clipped ~ replicate(" ", targetCols - w);
}

/// Center a string within `targetCols` visible columns.
string centerVisible(string text, size_t targetCols) pure
{
    string clipped = truncateVisible(text, targetCols);
    size_t w = visualWidth(clipped);
    if (w >= targetCols)
        return clipped;
    size_t left = (targetCols - w) / 2;
    size_t right = targetCols - w - left;
    return replicate(" ", left) ~ clipped ~ replicate(" ", right);
}

/// Word-wrap plain UTF-8 text into lines of at most `maxCols` visible columns.
string[] wrapText(string text, size_t maxCols) pure
{
    if (maxCols == 0)
        return [];

    string[] lines;
    foreach (para; splitLines(text))
    {
        string current;
        size_t currentW = 0;
        size_t i = 0;

        // Simple whitespace tokenizing preserving French UTF-8 punctuation.
        string[] words;
        auto tok = appender!string();
        foreach (dchar ch; para.byDchar)
        {
            if (ch == ' ' || ch == '\t')
            {
                if (tok.data.length > 0)
                {
                    words ~= tok.data;
                    tok = appender!string();
                }
            }
            else
            {
                tok.put(ch);
            }
        }
        if (tok.data.length > 0)
            words ~= tok.data;

        if (words.length == 0)
        {
            lines ~= "";
            continue;
        }

        foreach (w; words)
        {
            size_t ww = visualWidth(w);
            if (ww > maxCols)
            {
                if (currentW > 0)
                {
                    lines ~= current;
                    current = "";
                    currentW = 0;
                }
                lines ~= truncateVisible(w, maxCols);
                continue;
            }

            if (currentW == 0)
            {
                current = w;
                currentW = ww;
            }
            else if (currentW + 1 + ww <= maxCols)
            {
                current ~= " " ~ w;
                currentW += 1 + ww;
            }
            else
            {
                lines ~= current;
                current = w;
                currentW = ww;
            }
        }
        if (currentW > 0)
            lines ~= current;
    }

    return lines;
}

/// Render an 80-column double-bordered header banner.
string renderBanner(string title, string subtitle, string rightBadge, bool unstable = false) pure
{
    string accent = unstable ? Ansi.red : Ansi.cyan;
    string top = Ansi.border ~ "╔" ~ replicate("═", TERM_WIDTH - 2) ~ "╗" ~ Ansi.reset;
    string bot = Ansi.border ~ "╚" ~ replicate("═", TERM_WIDTH - 2) ~ "╝" ~ Ansi.reset;

    string leftTitle = " " ~ Ansi.bold ~ accent ~ "◈ " ~ title ~ Ansi.reset;
    string badge = Ansi.bold ~ (unstable ? Ansi.amber : Ansi.teal) ~ rightBadge ~ " " ~ Ansi.reset;
    size_t inner = TERM_WIDTH - 2;
    size_t lw = visualWidth(leftTitle);
    size_t rw = visualWidth(badge);
    size_t gap = inner > lw + rw ? inner - lw - rw : 1;

    string row1 = Ansi.border ~ "║" ~ Ansi.reset
        ~ truncateVisible(leftTitle ~ replicate(" ", gap) ~ badge, inner)
        ~ Ansi.border ~ "║" ~ Ansi.reset;

    string sub = " " ~ Ansi.muted ~ subtitle ~ Ansi.reset;
    string row2 = Ansi.border ~ "║" ~ Ansi.reset
        ~ padRightVisible(sub, inner)
        ~ Ansi.border ~ "║" ~ Ansi.reset;

    return top ~ "\n" ~ row1 ~ "\n" ~ row2 ~ "\n" ~ bot;
}

/// Render a single-line bordered box of exact 80 columns around `bodyLines`.
string renderBox(string heading, const(string)[] bodyLines, string borderColor = Ansi.border) pure
{
    size_t inner = TERM_WIDTH - 4; // "│ " + content + " │"
    auto outBuf = appender!string();

    if (heading.length > 0)
    {
        string label = " " ~ heading ~ " ";
        size_t lw = visualWidth(label);
        size_t remain = TERM_WIDTH - 3 > lw ? TERM_WIDTH - 3 - lw : 0;
        outBuf.put(borderColor ~ "┌─" ~ Ansi.reset ~ Ansi.bold ~ Ansi.cyan ~ label ~ Ansi.reset
            ~ borderColor ~ replicate("─", remain) ~ "┐" ~ Ansi.reset ~ "\n");
    }
    else
    {
        outBuf.put(borderColor ~ "┌" ~ replicate("─", TERM_WIDTH - 2) ~ "┐" ~ Ansi.reset ~ "\n");
    }

    foreach (line; bodyLines)
    {
        outBuf.put(borderColor ~ "│ " ~ Ansi.reset);
        outBuf.put(padRightVisible(line, inner));
        outBuf.put(borderColor ~ " │" ~ Ansi.reset ~ "\n");
    }

    outBuf.put(borderColor ~ "└" ~ replicate("─", TERM_WIDTH - 2) ~ "┘" ~ Ansi.reset);
    return outBuf.data;
}

/// Render an ANSI progress bar of `barWidth` characters for percentage `pct` (0..100).
string renderProgressBar(int pct, size_t barWidth = 20) pure
{
    int clamped = max(0, min(100, pct));
    size_t filled = (clamped * barWidth) / 100;
    size_t empty = barWidth - filled;
    string color = clamped == 100 ? Ansi.green : (clamped >= 85 ? Ansi.amber : Ansi.red);

    return Ansi.border ~ "[" ~ Ansi.reset
        ~ color ~ replicate("█", filled) ~ Ansi.reset
        ~ Ansi.muted ~ replicate("░", empty) ~ Ansi.reset
        ~ Ansi.border ~ "]" ~ Ansi.reset
        ~ " " ~ Ansi.bold ~ color ~ format("%3d%%", clamped) ~ Ansi.reset;
}

/// Render an 80-column footer navigation line.
string renderFooter(string navHint, string baseUrl = "") pure
{
    string left = Ansi.muted ~ " " ~ navHint ~ Ansi.reset;
    string right = baseUrl.length > 0 ? Ansi.teal ~ baseUrl ~ " " ~ Ansi.reset : "";
    size_t lw = visualWidth(left);
    size_t rw = visualWidth(right);
    size_t gap = TERM_WIDTH > lw + rw ? TERM_WIDTH - lw - rw : 1;

    return Ansi.border ~ replicate("─", TERM_WIDTH) ~ Ansi.reset ~ "\n"
        ~ truncateVisible(left ~ replicate(" ", gap) ~ right, TERM_WIDTH);
}

unittest
{
    string colored = Ansi.cyan ~ "Écho temporel — 2046 ◈" ~ Ansi.reset;
    assert(visualWidth(colored) == 21);
    string padded = padRightVisible(colored, 30);
    assert(visualWidth(padded) == 30);

    auto box = renderBox("TEST", ["Ligne accentuée : éàùç◈"]);
    foreach (line; splitLines(box))
        assert(visualWidth(line) == TERM_WIDTH);
}
