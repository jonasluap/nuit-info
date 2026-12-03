module services.chameleon_service;

import std.json : JSONValue;
import std.algorithm : startsWith;

private struct Rule { string label; int points; int reading; string group; }
private Rule ruleFor(string key) pure {
    switch (key) {
        case "definition": return Rule("Définition technique", 10, 0, "glossary");
        case "spec": return Rule("Caractéristiques techniques", 20, 12, "spec");
        case "geometry": return Rule("Géométrie ou construction", 20, 15, "construction");
        case "material": return Rule("Composition et matériaux", 20, 15, "construction");
        case "component": return Rule("Transmission ou renforts", 20, 15, "components");
        case "technicalSearch": return Rule("Recherche technique précise", 25, 0, "search");
        case "compare": return Rule("Comparaison des variantes", 25, 18, "comparison");
        case "advanced": return Rule("Outil de calcul avancé", 30, 0, "calculation");
        case "maintenance": return Rule("Entretien technique", 15, 10, "maintenance");
        case "compatibility": return Rule("Compatibilité des accessoires", 15, 10, "compatibility");
        default: return Rule.init;
    }
}

/// The backend owns the weights and eligibility rule. No visitor identifier or persistence.
JSONValue evaluateProfile(string product, string[] events) {
    if (product != "velo" && product != "chaussettes")
        throw new Exception("Produit inconnu.");
    int[string] best;
    bool[string] passiveByKey;
    string[] ids;
    foreach (id; events) {
        bool passive = id.startsWith("read:");
        string key = passive ? id[5 .. $] : id;
        if ((product == "velo" && key == "material") ||
            (product == "chaussettes" && key == "geometry")) continue;
        auto rule = ruleFor(key);
        int points = passive ? rule.reading : rule.points;
        if (points <= 0) continue;
        if (auto old = key in best) {
            if (*old >= points) continue;
        } else ids ~= key;
        best[key] = points;
        passiveByKey[key] = passive;
    }
    int score;
    bool[string] groups;
    JSONValue[] evidence;
    foreach (key; ids) {
        auto rule = ruleFor(key);
        score += best[key];
        groups[rule.group] = true;
        JSONValue row = JSONValue(["id": JSONValue(key)]);
        row["label"] = rule.label;
        row["points"] = best[key];
        row["group"] = rule.group;
        row["kind"] = passiveByKey[key] ? "lecture" : "action";
        evidence ~= row;
    }
    if (score > 100) score = 100;
    JSONValue result = JSONValue(["score": JSONValue(score)]);
    result["ids"] = JSONValue(ids);
    result["evidence"] = JSONValue(evidence);
    result["groups"] = cast(int) groups.length;
    result["eligible"] = score >= 60 && ids.length >= 3 && groups.length >= 2;
    return result;
}

unittest {
    assert(evaluateProfile("velo", ["definition", "definition"]) ["score"].integer == 10);
    assert(evaluateProfile("velo", ["spec", "spec", "read:spec"])["score"].integer == 20);
    assert(evaluateProfile("velo", ["spec", "geometry", "component"])["eligible"].boolean);
    assert(evaluateProfile("velo", ["spec", "geometry", "component", "compare"])["eligible"].boolean);
    assert(evaluateProfile("velo", ["read:spec", "read:geometry", "read:component", "read:compare", "read:maintenance"])["score"].integer == 70);
    assert(!evaluateProfile("velo", ["compare", "advanced"])["eligible"].boolean);
    assert(evaluateProfile("velo", ["material", "bogus"])["score"].integer == 0);
}
