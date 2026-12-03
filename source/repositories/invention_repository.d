module repositories.invention_repository;

import models.invention;
import std.file : readText;
import std.json : parseJSON;

Invention[] getAllInventions()
{
    auto json = parseJSON(
        readText("data/inventions.json")
    );

    Invention[] inventions;

    foreach (item; json.array)
    {
        Invention invention;

        invention.id = item["id"].integer;
        invention.title = item["title"].str;
        invention.year = item["year"].integer;
        invention.category = item["category"].str;
        invention.description = item["description"].str;
        invention.type = item["type"].str;

        if (!item["source"].isNull)
            invention.source = item["source"].str;

        inventions ~= invention;
    }

    return inventions;
}
