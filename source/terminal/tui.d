module terminal.tui;

import std.array : replicate;
import std.conv : to;
import std.datetime.systime : Clock;
import std.json : JSONValue;
import std.math : cos, round, sin, sqrt;
import std.stdio : stdout, write;
import models.invention : Invention;
import repositories.invention_repository : getAllInventions;
import repositories.state_repository : getHistory, appendDecision, getVotes, addVote;
import services.invention_service : ApiError, asJson, categories, selectInventions;
import services.anomaly_service : inspect, simulate, fix, stats;
import terminal.render.ansi : Ansi;

private enum string[] PAGES = [
    "Accueil", "Archives", "Temps", "Salles", "Stats", "Votes", "Enquête", "Carte"
];
private enum string[] SCENARIOS = ["duplicate", "date", "source", "type"];

/// Open the D application's interactive terminal interface.
void runTui()
{
    version (Posix)
    {
        import core.sys.posix.termios : termios, tcgetattr, tcsetattr, TCSANOW, ICANON, ECHO, VMIN, VTIME;
        import core.sys.posix.unistd : read;

        termios original;
        if (tcgetattr(0, &original) != 0)
        {
            write("Le mode interactif nécessite un terminal (TTY).\n");
            return;
        }

        auto raw = original;
        raw.c_lflag &= ~cast(typeof(raw.c_lflag))(ICANON | ECHO);
        raw.c_cc[VMIN] = 1;
        raw.c_cc[VTIME] = 0;
        tcsetattr(0, TCSANOW, &raw);
        scope (exit) tcsetattr(0, TCSANOW, &original);

        int page = 0;
        size_t selected = 0;
        int scenarioIndex = 0;
        string scenario;
        string notice = "Bienvenue dans Humanity 2046. Les décisions et votes sont enregistrés.";
        bool running = true;

        void draw()
        {
            auto base = getAllInventions();
            auto rows = scenario.length ? simulate(base, scenario) : base;
            write("\x1b[2J\x1b[H");
            write(Ansi.bold ~ Ansi.cyan ~ " HUMANITY 2046 / SMAO#LAB " ~ Ansi.reset ~ "\n");
            foreach (i, label; PAGES)
                write(i == page ? Ansi.bold ~ Ansi.teal ~ "[" ~ (i + 1).to!string ~ " " ~ label ~ "] " ~ Ansi.reset
                    : Ansi.muted ~ " " ~ (i + 1).to!string ~ " " ~ label ~ "  " ~ Ansi.reset);
            write("\n" ~ Ansi.muted ~ "────────────────────────────────────────────────────────────────────────────────" ~ Ansi.reset ~ "\n");
            write(Ansi.amber ~ " ↑/↓ choisir   ←/→ écran   Entrée lancer   c corriger   v vérifier   + voter   r effacer scénario   q quitter" ~ Ansi.reset ~ "\n");
            write(Ansi.teal ~ " " ~ notice ~ Ansi.reset ~ "\n\n");

            switch (page)
            {
                case 0: drawHome(base); break;
                case 1: drawArchive(base, selected); break;
                case 2: drawTimeline(base, selected); break;
                case 3: drawCategories(base); break;
                case 4: drawStats(rows); break;
                case 5: drawVotes(base, selected); break;
                case 6: drawDetective(base, rows, scenario, scenarioIndex, selected); break;
                default: drawMap(rows); break;
            }
            stdout.flush();
        }

        while (running)
        {
            draw();
            ubyte key;
            if (read(0, &key, 1) != 1) break;
            if (key == 27)
            {
                ubyte bracket, direction;
                if (read(0, &bracket, 1) == 1 && bracket == '[' && read(0, &direction, 1) == 1)
                {
                    if (direction == 'A')
                    {
                        if (page == 6) scenarioIndex = (scenarioIndex + 3) % 4;
                        else if (selected > 0) selected--;
                    }
                    else if (direction == 'B')
                    {
                        if (page == 6) scenarioIndex = (scenarioIndex + 1) % 4;
                        else selected++;
                    }
                    else if (direction == 'C') page = (page + 1) % PAGES.length;
                    else if (direction == 'D') page = (page + PAGES.length - 1) % PAGES.length;
                }
                continue;
            }

            auto base = getAllInventions();
            auto rows = scenario.length ? simulate(base, scenario) : base;
            switch (key)
            {
                case 'q': case 'Q': running = false; break;
                case '1': case '2': case '3': case '4': case '5': case '6': case '7': case '8':
                    page = key - '1'; break;
                case '\t': page = (page + 1) % PAGES.length; break;
                case '\r': case '\n':
                    if (page == 6)
                    {
                        scenario = SCENARIOS[scenarioIndex];
                        selected = 0;
                        notice = "Simulation activée : " ~ scenario ~ " · les archives originales restent intactes.";
                    }
                    break;
                case 'c': case 'C':
                    decide(base, rows, scenario, true, notice);
                    scenario = "";
                    break;
                case 'v': case 'V':
                    decide(base, rows, scenario, false, notice);
                    scenario = "";
                    break;
                case '+':
                    if (base.length)
                    {
                        auto row = base[selected % base.length];
                        auto count = addVote(row.id);
                        notice = "Vote enregistré pour « " ~ row.title ~ " » · total " ~ count.to!string;
                    }
                    break;
                case 'r': case 'R':
                    scenario = "";
                    notice = "Simulation effacée. Les archives de référence n'ont pas changé.";
                    break;
                default: break;
            }
        }
        write("\x1b[0m\x1b[2J\x1b[HHumanity 2046 — session terminal terminée.\n");
    }
    else write("Le mode TUI est disponible sur les terminaux POSIX.\n");
}

private void drawHome(Invention[] rows)
{
    write(Ansi.violet ~
        "                              .-================-.\n"
        ~ "                           .-'   ·  ◈  ·  ◈   '-.\n"
        ~ "                         .'    .------------- .    '.\n"
        ~ "                        /     /    .-------.    \\     \\\n"
        ~ "                       |     |    /  .---.  \\    |     |\n"
        ~ "                       |     |   |  /  ◈  \\  |   |     |\n"
        ~ "                       |     |    \\ '---' /   |     |\n"
        ~ "                        \\     \\    '-----'   /     /\n"
        ~ "                         '.    '-------------'    .'\n"
        ~ "                           '-.   SMAO#LAB 2046 .-'\n" ~ Ansi.reset);
    write("\nLe musée relie les réussites humaines de 2006 à 2026 aux projections fictives de 2046.\n");
    write("Explorez les archives, vérifiez leur cohérence et votez pour les innovations.\n\n");
    write("  1 Accueil   2 Archives   3 Chronologie   4 Salles   5 Stats   6 Votes   7 Enquête   8 Carte ASCII\n");
    write("  Archives chargées : " ~ rows.length.to!string ~ " · Images et cartographie représentées en caractères ASCII.\n");
}

private void drawArchive(Invention[] rows, size_t selected)
{
    if (!rows.length) { write("Aucune archive disponible.\n"); return; }
    auto i = selected % rows.length;
    auto row = rows[i];
    write("ARCHIVES SOURCES  ·  " ~ (i + 1).to!string ~ "/" ~ rows.length.to!string ~ "\n\n");
    write("ID     ANNÉE   TYPE          CATÉGORIE\n");
    write("─────  ──────  ────────────  ──────────────────────────────\n");
    size_t first = i > 5 ? i - 5 : 0;
    size_t last = first + 12 < rows.length ? first + 12 : rows.length;
    foreach (n; first .. last)
    {
        auto item = rows[n];
        write((n == i ? Ansi.cyan ~ "> " : "  ") ~ item.id.to!string ~ "    " ~ item.year.to!string
            ~ "    " ~ item.type ~ "    " ~ item.category ~ Ansi.reset ~ "\n");
    }
    write("\n" ~ Ansi.bold ~ row.title ~ Ansi.reset ~ "\n" ~ row.description ~ "\n");
    if (row.source.length) write("Source : " ~ row.source ~ "\n");
}

private void drawTimeline(Invention[] rows, size_t selected)
{
    auto timeline = selectInventions(rows);
    if (!timeline.length) { write("Chronologie vide.\n"); return; }
    auto start = selected % timeline.length;
    write("CHRONOLOGIE  ·  flèches pour parcourir les années\n\n");
    size_t last = start + 14 < timeline.length ? start + 14 : timeline.length;
    foreach (i; start .. last)
    {
        auto item = timeline[i];
        write((i == start ? Ansi.cyan ~ "▶ " : "  ") ~ item.year.to!string ~ "  │ "
            ~ item.title ~ "  [" ~ item.type ~ "]" ~ Ansi.reset ~ "\n");
    }
}

private void drawCategories(Invention[] rows)
{
    write("SALLES DU MUSÉE\n\n");
    foreach (item; categories(rows).array)
        write("  ◈ " ~ item["name"].str ~ "  ·  " ~ item["count"].integer.to!string ~ " archives\n");
}

private void drawStats(Invention[] rows)
{
    auto data = stats(rows);
    write("ÉTAT DU RÉSEAU MÉMORIEL\n\n");
    write("  Entrées             " ~ data["total"].integer.to!string ~ "\n");
    write("  Archives uniques    " ~ data["unique"].integer.to!string ~ "\n");
    write("  Historiques         " ~ data["historical"].integer.to!string ~ "\n");
    write("  Projections         " ~ data["future"].integer.to!string ~ "\n");
    write("  Anomalies           " ~ data["errors"].integer.to!string ~ "\n");
    auto score = data["score"].integer;
    write("  Conformité          " ~ score.to!string ~ "%  " ~ bar(cast(int)score) ~ "\n");
}

private void drawVotes(Invention[] rows, size_t selected)
{
    auto votes = getVotes();
    write("VOTES DU MUSÉE  ·  touche + pour voter pour l'archive sélectionnée\n\n");
    if (!rows.length) return;
    size_t first = selected % rows.length;
    size_t last = first + 14 < rows.length ? first + 14 : rows.length;
    foreach (i; first .. last)
    {
        auto item = rows[i];
        auto key = item.id.to!string;
        long count = 0;
        if (auto value = key in votes.object) count = value.integer;
        write((i == first ? Ansi.cyan ~ "▶ " : "  ") ~ item.title ~ "  ·  " ~ count.to!string ~ " vote(s)" ~ Ansi.reset ~ "\n");
    }
}

private void drawDetective(Invention[] base, Invention[] rows, string active, int scenarioIndex, size_t selected)
{
    auto chosen = SCENARIOS[scenarioIndex];
    auto issues = inspect(rows);
    write("DATA DETECTIVE  ·  choisissez un scénario avec ↑/↓ puis Entrée\n\n");
    foreach (i, name; SCENARIOS)
        write(i == scenarioIndex ? Ansi.bold ~ Ansi.cyan ~ " ▶ " ~ name ~ "\n" ~ Ansi.reset
            : "   " ~ name ~ "\n");
    write("\nScénario actif : " ~ (active.length ? active : "aucun") ~ "\n");
    write("Anomalies détectées : " ~ issues.length.to!string ~ "  ·  Conformité : " ~ stats(rows)["score"].integer.to!string ~ "%\n\n");
    if (issues.length)
    {
        auto issue = issues[selected % issues.length];
        write("Sélection : " ~ issue.key() ~ " · " ~ issue.kind ~ " — " ~ issue.msg ~ "\n");
        try
        {
            auto proposed = fix(base, rows, issue);
            write("Après correction : " ~ stats(proposed)["score"].integer.to!string ~ "%  " ~ bar(cast(int)stats(proposed)["score"].integer) ~ "\n");
            write("Appuyez sur c pour accepter ou v pour journaliser une vérification.\n");
        }
        catch (ApiError e) { write("Correction automatique indisponible : " ~ e.msg ~ "\n"); }
    }
    else write("Aucune anomalie active. Sélectionnez un scénario et appuyez sur Entrée.\n");
}

/// ASCII raster of the web memory-space canvas, projected from the live archive rows.
private void drawMap(Invention[] rows)
{
    enum int width = 71;
    enum int height = 17;
    char[width][height] grid;
    foreach (y; 0 .. height)
        foreach (x; 0 .. width)
            grid[y][x] = ' ';

    // Orbital outline and sparse star field.
    foreach (i; 0 .. 120)
    {
        double a = i * 6.2831853 / 120.0;
        int x = cast(int) round(width / 2.0 + cos(a) * 29.0);
        int y = cast(int) round(height / 2.0 + sin(a) * 7.0);
        if (x >= 0 && x < width && y >= 0 && y < height) grid[y][x] = '.';
    }
    foreach (i; 0 .. 24)
    {
        int x = (i * 31 + 7) % width;
        int y = (i * 11 + 3) % height;
        if (grid[y][x] == ' ') grid[y][x] = '+';
    }

    auto issues = inspect(rows);
    foreach (i, row; rows)
    {
        double yy = 1.0 - 2.0 * (i + 0.5) / rows.length;
        double radius = sqrt(1.0 - yy * yy);
        double angle = i * 2.39996;
        int x = cast(int) round(width / 2.0 + cos(angle) * radius * 25.0);
        int y = cast(int) round(height / 2.0 + yy * 6.0);
        if (x < 0 || x >= width || y < 0 || y >= height) continue;
        bool bad;
        foreach (issue; issues) if (issue.i == i) { bad = true; break; }
        grid[y][x] = bad ? 'X' : (row.type == "futur" ? '*' : 'O');
    }

    write("CARTOGRAPHIE MÉMORIELLE · représentation ASCII du réseau du site\n\n");
    foreach (y; 0 .. height)
    {
        write("  ");
        foreach (x; 0 .. width)
        {
            auto ch = grid[y][x];
            if (ch == 'X') write(Ansi.red ~ "X" ~ Ansi.reset);
            else if (ch == '*') write(Ansi.violet ~ "*" ~ Ansi.reset);
            else if (ch == 'O') write(Ansi.cyan ~ "O" ~ Ansi.reset);
            else write(ch);
        }
        write("\n");
    }
    write("\n  O archive historique   * projection fictive   X anomalie active\n");
}

private void decide(Invention[] base, Invention[] rows, string scenario, bool accept, ref string notice)
{
    if (!scenario.length) { notice = "Choisissez d'abord un scénario dans Data Detective."; return; }
    try
    {
        auto issues = inspect(rows);
        if (!issues.length) { notice = "Aucune anomalie active."; return; }
        auto issue = issues[0];
        auto proposed = accept ? fix(base, rows, issue) : rows;
        JSONValue decision;
        decision["date"] = Clock.currTime().toISOExtString();
        decision["action"] = accept ? "Correction acceptée" : "À vérifier";
        decision["scenario"] = scenario;
        decision["kind"] = issue.kind;
        decision["title"] = rows[issue.i].title;
        decision["reason"] = accept ? "Correction acceptée depuis le TUI." : "Mise en attente depuis le TUI.";
        decision["before"] = stats(rows);
        decision["after"] = stats(proposed);
        decision["original"] = rows[issue.i].toJson();
        decision["proposed"] = accept ? asJson(proposed) : JSONValue(null);
        appendDecision(decision);
        notice = (accept ? "Correction enregistrée" : "Décision mise en attente") ~ " : " ~ rows[issue.i].title;
    }
    catch (ApiError e) { notice = e.msg; }
}

private string bar(int score)
{
    auto filled = cast(size_t)(score < 0 ? 0 : score > 100 ? 10 : score / 10);
    return "[" ~ replicate("█", filled) ~ replicate("░", 10 - filled) ~ "]";
}
