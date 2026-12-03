module terminal.tui;

import std.array : replicate;
import std.conv : to;
import std.json : JSONValue;
import std.math : cos, round, sin, sqrt;
import std.stdio : stdout, stdin, write;
import std.string : strip;
import models.invention : Invention;
import terminal.api_client : MuseumClient, decodeRows;
import services.invention_service : ApiError;
import terminal.render.ansi : Ansi;

private enum string[] PAGES = [
    "Accueil", "Archives", "Temps", "Salles", "Stats", "Votes", "Enquête", "Carte"
];
private enum string[] SCENARIOS = ["duplicate", "date", "source", "type"];

/// Interface interactive POSIX, connectée au même serveur que curl et le web.
void runTui()
{
    version (Posix)
    {
        import core.sys.posix.termios : termios, tcgetattr, tcsetattr, TCSANOW, ICANON, ECHO, ISIG, VMIN, VTIME;
        import core.sys.posix.unistd : read;

        termios original;
        if (tcgetattr(0, &original) != 0)
        {
            write("Le mode interactif nécessite un terminal (TTY).\n");
            return;
        }

        auto client = new MuseumClient();
        Invention[] base;
        try { base = client.catalogue(); }
        catch (Exception e)
        {
            write("Serveur D indisponible : ", client.baseUrl, "\n",
                "Démarrez le serveur dans un autre terminal.\n");
            return;
        }

        auto raw = original;
        raw.c_lflag &= ~cast(typeof(raw.c_lflag))(ICANON | ECHO | ISIG);
        raw.c_cc[VMIN] = 0;
        raw.c_cc[VTIME] = 20;
        if (tcsetattr(0, TCSANOW, &raw) != 0) return;
        scope (exit) tcsetattr(0, TCSANOW, &original);

        size_t page = 0, selected = 0, scenarioIndex = 0, findingIndex = 0;
        JSONValue state, votes, rooms;
        string notice = "Connecté au serveur D. Les décisions et votes sont partagés.";
        bool running = true, connected = false;

        void draw()
        {
            try
            {
                auto fresh = client.state();
                if (state.isNull || state["revision"].integer != fresh["revision"].integer)
                {
                    findingIndex = 0;
                    // Une projection falsifiée peut également manquer de source.
                    // Sélectionner d'abord une proposition que le serveur autorise.
                    foreach (i, issue; fresh["issues"].array)
                        if (!issue["proposedRows"].isNull) { findingIndex = i; break; }
                }
                state = fresh;
                if (page == 3) rooms = client.rooms();
                if (page == 5) votes = client.votes();
                connected = true;
            }
            catch (Exception e) { connected = false; }

            write("\x1b[2J\x1b[H");
            write(Ansi.bold ~ Ansi.cyan ~ " HUMANITY 2046 / SMAO#LAB " ~ Ansi.reset ~ "\n");
            foreach (i, label; PAGES)
                write(i == page ? Ansi.bold ~ Ansi.teal ~ "[" ~ (i + 1).to!string ~ " " ~ label ~ "] " ~ Ansi.reset
                    : Ansi.muted ~ " " ~ (i + 1).to!string ~ " " ~ label ~ "  " ~ Ansi.reset);
            write("\n────────────────────────────────────────────────────────────────────────────────\n");
            write(" ↑/↓ choisir  ←/→ écran  Entrée lancer  n anomalie suivante\n");
            write(" c corriger  v vérifier  + voter (page 6)  r réinitialiser  q quitter\n");
            write(Ansi.teal ~ " " ~ notice ~ Ansi.reset ~ "\n");
            if (!connected)
            {
                write(Ansi.red ~ "Serveur indisponible ; aucune action hors ligne." ~ Ansi.reset ~ "\n");
                stdout.flush();
                return;
            }
            write(" Serveur : ", client.baseUrl, " · Révision ", state["revision"].integer, "\n\n");
            auto rows = decodeRows(state["rows"]);
            switch (page)
            {
                case 0: drawHome(base); break;
                case 1: drawArchive(base, selected); break;
                case 2: drawTimeline(base, selected); break;
                case 3: drawCategories(rooms); break;
                case 4: drawStats(state["stats"]); break;
                case 5: drawVotes(base, selected, votes); break;
                case 6: drawDetective(state, scenarioIndex, findingIndex); break;
                default: drawMap(rows, state["issues"]); break;
            }
            stdout.flush();
        }

        string askReason()
        {
            write("\nJustification (Entrée pour valider, vide pour annuler) : ");
            stdout.flush();
            tcsetattr(0, TCSANOW, &original);
            scope (exit) tcsetattr(0, TCSANOW, &raw);
            return stdin.readln().strip().idup;
        }

        while (running)
        {
            draw();
            ubyte key;
            auto received = read(0, &key, 1);
            if (received == 0) continue; // Actualisation après deux secondes.
            if (received < 0) break;
            if (key == 3 || key == 'q' || key == 'Q') break;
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

            try
            {
                switch (key)
                {
                    case '1': case '2': case '3': case '4': case '5': case '6': case '7': case '8':
                        page = key - '1'; break;
                    case '\t': page = (page + 1) % PAGES.length; break;
                    case '\r': case '\n':
                        if (page == 6 && connected)
                        {
                            client.activate(SCENARIOS[scenarioIndex]);
                            notice = "Mission activée sur le serveur.";
                        }
                        break;
                    case 'n': case 'N':
                        if (page == 6 && connected && state["issues"].array.length)
                            findingIndex = (findingIndex + 1) % state["issues"].array.length;
                        break;
                    case 'c': case 'C': case 'v': case 'V':
                        if (page == 6 && connected)
                        {
                            auto issues = state["issues"].array;
                            if (!issues.length) { notice = "Aucune anomalie active."; break; }
                            auto issue = issues[findingIndex % issues.length];
                            bool accept = key == 'c' || key == 'C';
                            if (accept && issue["proposedRows"].isNull)
                            {
                                notice = "Restauration impossible ; choisissez une autre anomalie ou v.";
                                break;
                            }
                            auto reason = askReason();
                            if (!reason.length) { notice = "Décision annulée."; break; }
                            auto result = client.decide(state, issue["key"].str,
                                accept ? "accept" : "review", reason);
                            notice = result["decision"]["action"].str ~ " : " ~ result["decision"]["title"].str;
                        }
                        break;
                    case '+':
                        if (page == 5 && connected && base.length)
                        {
                            auto row = base[selected % base.length];
                            auto result = client.vote(row.id);
                            notice = "Vote enregistré pour « " ~ row.title ~ " » · total " ~ result["votes"].integer.to!string;
                        }
                        break;
                    case 'r': case 'R':
                        if (connected)
                        {
                            client.activate("none");
                            notice = "Simulation réinitialisée sur le serveur ; journal conservé.";
                        }
                        break;
                    default: break;
                }
            }
            catch (ApiError e) { notice = "Action refusée : " ~ e.msg; }
            catch (Exception e) { notice = "Action non confirmée ; vérifiez l'état avant de réessayer."; }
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
    auto timeline = rows; // catalogue déjà trié par l'API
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

private void drawCategories(JSONValue rooms)
{
    write("SALLES DU MUSÉE\n\n");
    foreach (item; rooms.array)
        write("  ◈ " ~ item["name"].str ~ "  ·  " ~ item["count"].integer.to!string ~ " archives\n");
}

private void drawStats(JSONValue data)
{
    write("ÉTAT DU RÉSEAU MÉMORIEL\n\n");
    write("  Entrées             " ~ data["total"].integer.to!string ~ "\n");
    write("  Archives uniques    " ~ data["unique"].integer.to!string ~ "\n");
    write("  Historiques         " ~ data["historical"].integer.to!string ~ "\n");
    write("  Projections         " ~ data["future"].integer.to!string ~ "\n");
    write("  Anomalies           " ~ data["errors"].integer.to!string ~ "\n");
    auto score = data["score"].integer;
    write("  Conformité          " ~ score.to!string ~ "%  " ~ bar(cast(int)score) ~ "\n");
}

private void drawVotes(Invention[] rows, size_t selected, JSONValue votes)
{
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

private void drawDetective(JSONValue state, size_t scenarioIndex, size_t selected)
{
    auto issues = state["issues"].array;
    auto active = state["active"].str;
    write("DATA DETECTIVE  ·  choisissez un scénario avec ↑/↓ puis Entrée\n\n");
    foreach (i, name; SCENARIOS)
        write(i == scenarioIndex ? Ansi.bold ~ Ansi.cyan ~ " ▶ " ~ name ~ "\n" ~ Ansi.reset
            : "   " ~ name ~ "\n");
    write("\nScénario actif : " ~ (active.length ? active : "aucun") ~ "\n");
    write("Anomalies détectées : " ~ issues.length.to!string ~ "  ·  Conformité : " ~ state["stats"]["score"].integer.to!string ~ "%\n\n");
    if (issues.length)
    {
        auto issue = issues[selected % issues.length];
        write("Sélection : " ~ issue["key"].str ~ " · " ~ issue["kind"].str ~ " — " ~ issue["msg"].str ~ "\n");
        if (!issue["proposedStats"].isNull)
            write("Après correction : " ~ issue["proposedStats"]["score"].integer.to!string ~ "%  " ~ bar(cast(int)issue["proposedStats"]["score"].integer) ~ "\n");
        else write("Correction automatique indisponible.\n");
        write("n : autre anomalie · c : accepter · v : vérifier\n");
    }
    else write("Aucune anomalie active. Sélectionnez un scénario et appuyez sur Entrée.\n");
}

/// ASCII raster of the web memory-space canvas, projected from the live archive rows.
private void drawMap(Invention[] rows, JSONValue findings)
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

    auto issues = findings.array;
    foreach (i, row; rows)
    {
        double yy = 1.0 - 2.0 * (i + 0.5) / rows.length;
        double radius = sqrt(1.0 - yy * yy);
        double angle = i * 2.39996;
        int x = cast(int) round(width / 2.0 + cos(angle) * radius * 25.0);
        int y = cast(int) round(height / 2.0 + yy * 6.0);
        if (x < 0 || x >= width || y < 0 || y >= height) continue;
        bool bad;
        foreach (issue; issues) if (issue["i"].integer == cast(long)i) { bad = true; break; }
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

private string bar(int score)
{
    auto filled = cast(size_t)(score < 0 ? 0 : score > 100 ? 10 : score / 10);
    return "[" ~ replicate("█", filled) ~ replicate("░", 10 - filled) ~ "]";
}
