module models.invention;

import std.json : JSONValue;

struct Invention
{
    long id;
    string title;
    long year;
    string category;
    string description;
    string source;
    string type;

    JSONValue toJson()
    {
        JSONValue result;

        result["id"] = id;
        result["title"] = title;
        result["year"] = year;
        result["category"] = category;
        result["description"] = description;
        result["type"] = type;

        if (source is null)
            result["source"] = JSONValue(null);
        else
            result["source"] = source;

        return result;
    }
}
