module services.anomaly_service;

import models.invention : Invention;
import services.invention_service : ApiError, asJson, categories;
import std.conv : to;
import std.json : JSONValue;

struct Finding
{
    size_t i;
    string kind;
    string msg;

    string key() { return i.to!string ~ ":" ~ kind; }

    JSONValue toJson()
    {
        JSONValue value;
        value["key"] = key();
        value["i"] = cast(long)i;
        value["kind"] = kind;
        value["msg"] = msg;
        return value;
    }
}

Finding[] inspect(Invention[] rows)
{
    bool[long] seen;
    Finding[] findings;
    foreach (i, row; rows)
    {
        if (row.id in seen)
            findings ~= Finding(i, "duplicate", "Identifiant déjà présent");
        seen[row.id] = true;
        if (row.year < 2006 || row.year > 2046)
            findings ~= Finding(i, "date", "Année hors période 2006–2046");
        if (row.type == "historique" && !row.source.length)
            findings ~= Finding(i, "source", "Source historique absente");
        if (row.year >= 2006 && row.year <= 2046 &&
            ((row.year >= 2027 && row.type != "futur") ||
             (row.year <= 2026 && row.type != "historique")))
            findings ~= Finding(i, "type", "Nature incompatible avec la période");
    }
    return findings;
}

JSONValue stats(Invention[] rows)
{
    bool[long] uniqueIds;
    bool[size_t] bad;
    long historical = 0, future = 0, future2045 = 0;
    foreach (row; rows)
    {
        uniqueIds[row.id] = true;
        if (row.type == "historique") historical++;
        if (row.type == "futur")
        {
            future++;
            if (row.year == 2045) future2045++;
        }
    }
    auto issues = inspect(rows);
    foreach (issue; issues) bad[issue.i] = true;
    long score = rows.length ? cast(long)((100 * (rows.length - bad.length)
        + rows.length / 2) / rows.length) : 100;
    JSONValue value;
    value["raw"] = cast(long)rows.length;
    value["total"] = cast(long)rows.length;
    value["unique"] = cast(long)uniqueIds.length;
    value["errors"] = cast(long)issues.length;
    value["anomalies"] = cast(long)issues.length;
    value["score"] = score;
    value["historical"] = historical;
    value["future"] = future;
    value["future2045"] = future2045;
    value["categories"] = cast(long)categories(rows).array.length;
    return value;
}

// Les missions travaillent sur une copie, jamais sur les archives de référence.
Invention[] simulate(Invention[] base, string scenario)
{
    auto rows = base.dup;
    if (!scenario.length || scenario == "none") return rows;
    if (scenario != "duplicate" && scenario != "date" &&
        scenario != "source" && scenario != "type")
        throw new ApiError(400, "Scénario inconnu.");
    foreach (i, row; rows)
    {
        if (scenario == "type" && row.type == "futur")
        {
            rows[i].type = "historique";
            return rows;
        }
        if (row.type != "historique") continue;
        if (scenario == "duplicate") { rows ~= row; return rows; }
        if (scenario == "date") { rows[i].year = 2055; return rows; }
        if (scenario == "source") { rows[i].source = null; return rows; }
    }
    throw new ApiError(409, "Aucune archive adaptée à cette mission.");
}

Finding findFinding(Invention[] rows, string key)
{
    foreach (issue; inspect(rows))
        if (issue.key() == key) return issue;
    throw new ApiError(409, "Anomalie introuvable dans cette mission.");
}

Invention[] fix(Invention[] base, Invention[] rows, Finding issue)
{
    auto next = rows.dup;
    if (issue.kind == "duplicate")
        return next[0 .. issue.i] ~ next[issue.i + 1 .. $];
    foreach (original; base)
    {
        if (original.id != next[issue.i].id) continue;
        switch (issue.kind)
        {
            case "date": next[issue.i].year = original.year; break;
            case "source":
                if (!original.source.length) throw new ApiError(409, "Source de référence absente.");
                next[issue.i].source = original.source; break;
            case "type": next[issue.i].type = original.type; break;
            default: throw new ApiError(400, "Type de correction inconnu.");
        }
        return next;
    }
    throw new ApiError(409, "Archive de référence introuvable.");
}

JSONValue snapshot(Invention[] base, Invention[] rows)
{
    JSONValue value;
    value["rows"] = asJson(rows);
    value["stats"] = stats(rows);
    JSONValue[] findings;
    foreach (issue; inspect(rows))
    {
        auto item = issue.toJson();
        try
        {
            auto proposed = fix(base, rows, issue);
            item["proposedRows"] = asJson(proposed);
            item["proposedStats"] = stats(proposed);
        }
        catch (ApiError e)
        {
            item["proposedRows"] = JSONValue(null);
            item["proposedStats"] = JSONValue(null);
        }
        findings ~= item;
    }
    value["issues"] = JSONValue(findings);
    return value;
}

unittest
{
    Invention a, b;
    a.id = 1; a.year = 2007; a.type = "historique"; a.source = "https://example.org";
    b.id = 2; b.year = 2045; b.type = "futur";
    auto base = [a,b];
    assert(inspect(base).length == 0);
    assert(stats(base)["future2045"].integer == 1);
    foreach (scenario; ["duplicate","date","source","type"])
    {
        auto rows = simulate(base, scenario);
        auto findings = inspect(rows);
        assert(findings.length > 0);
        // Le scénario type peut aussi déclencher la règle de source.
        auto target = findFinding(rows, scenario == "duplicate" ? "2:duplicate" :
            scenario == "type" ? "1:type" : "0:" ~ scenario);
        assert(inspect(fix(base, rows, target)).length == 0);
    }
    assert(base[0].year == 2007 && base[1].type == "futur");
}
