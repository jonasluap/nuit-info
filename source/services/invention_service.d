module services.invention_service;

import models.invention : Invention;
import std.algorithm : sort, canFind;
import std.json : JSONValue;
import std.uni : toLower;

class ApiError : Exception
{
    int status;
    this(int status, string message)
    {
        super(message);
        this.status = status;
    }
}

JSONValue asJson(Invention[] rows)
{
    JSONValue[] result;
    foreach (row; rows) result ~= row.toJson();
    return JSONValue(result);
}

Invention[] selectInventions(Invention[] rows, string q = "",
    string category = "", long year = 0, string kind = "", bool descending = false)
{
    Invention[] result;
    foreach (row; rows)
    {
        if (q.length && !row.title.toLower.canFind(q.toLower)
            && !row.description.toLower.canFind(q.toLower)) continue;
        if (category.length && row.category.toLower != category.toLower) continue;
        if (year && row.year != year) continue;
        if (kind.length && row.type != kind) continue;
        result ~= row;
    }
    if (descending) result.sort!((a,b) => a.year > b.year);
    else result.sort!((a,b) => a.year < b.year);
    return result;
}

Invention findInvention(Invention[] rows, long id)
{
    foreach (row; rows) if (row.id == id) return row;
    throw new ApiError(404, "Invention introuvable.");
}

JSONValue categories(Invention[] rows)
{
    long[string] counts;
    foreach (row; rows) counts[row.category]++;
    auto names = counts.keys;
    names.sort();
    JSONValue[] result;
    foreach (name; names)
    {
        JSONValue item;
        item["name"] = name;
        item["count"] = counts[name];
        result ~= item;
    }
    return JSONValue(result);
}

unittest
{
    Invention a, b;
    a.id = 1; a.title = "Mars"; a.year = 2030; a.category = "Espace";
    b.id = 2; b.title = "Web"; b.year = 2006; b.category = "Tech";
    assert(selectInventions([a,b])[0].id == 2);
    assert(selectInventions([a,b], "MARS").length == 1);
    assert(selectInventions([a,b], "", "Espace").length == 1);
    assert(selectInventions([a,b], "", "", 2006).length == 1);
    assert(findInvention([a,b], 1).title == "Mars");
}
