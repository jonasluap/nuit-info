module terminal.api_client;

import core.time : seconds;
import std.algorithm : startsWith;
import std.array : appender;
import std.conv : to;
import std.json : JSONValue, parseJSON;
import std.net.curl : HTTP;
import std.process : environment;
import std.uri : encodeComponent;
import models.invention : Invention;
import services.invention_service : ApiError;

// Le TUI est un client HTTP. Aucun accès aux fichiers d'état.
final class MuseumClient
{
    immutable string baseUrl;

    this()
    {
        auto url = environment.get("HUMANITY_URL",
            "http://127.0.0.1:" ~ environment.get("PORT", "8080"));
        while (url.length && url[$ - 1] == '/') url = url[0 .. $ - 1];
        if (!url.startsWith("http://") && !url.startsWith("https://"))
            throw new Exception("HUMANITY_URL doit commencer par http:// ou https://.");
        baseUrl = url;
    }

    private JSONValue request(string path, string[string] fields = null)
    {
        auto http = HTTP(baseUrl ~ path);
        http.connectTimeout = 2.seconds;
        http.operationTimeout = 5.seconds;
        http.maxRedirects = 0;
        http.addRequestHeader("Accept", "application/json");
        http.addRequestHeader("User-Agent", "Humanity2046-TUI");
        auto body = appender!(ubyte[])();
        http.onReceive = (ubyte[] chunk) {
            body.put(chunk);
            return cast(ulong)chunk.length;
        };
        string encoded;
        if (fields !is null)
        {
            foreach (key, value; fields)
            {
                if (encoded.length) encoded ~= "&";
                encoded ~= encodeComponent(key) ~ "=" ~ encodeComponent(value);
            }
            http.setPostData(encoded, "application/x-www-form-urlencoded");
        }
        else http.method = HTTP.Method.get;
        http.perform();
        auto code = http.statusLine.code;
        JSONValue result;
        try { result = parseJSON(cast(string)body.data); }
        catch (Exception e)
        {
            throw new ApiError(code, "Réponse non JSON du serveur (HTTP " ~ code.to!string ~ ").");
        }
        if (code < 200 || code >= 300)
        {
            import std.json : JSONType;
            if (result.type == JSONType.object && "error" in result.object)
                throw new ApiError(code, result["error"].str);
            throw new ApiError(code, "Erreur HTTP " ~ code.to!string);
        }
        return result;
    }

    Invention[] catalogue() { return decodeRows(request("/api/inventions")); }
    JSONValue rooms() { return request("/api/categories"); }
    JSONValue state() { return request("/api/anomalies"); }
    JSONValue votes() { return request("/api/votes"); }
    JSONValue activate(string scenario)
    {
        return request("/api/simulation", ["scenario": scenario]);
    }
    JSONValue vote(long id)
    {
        return request("/api/votes", ["id": id.to!string]);
    }
    JSONValue decide(JSONValue displayed, string key, string choice, string reason)
    {
        return request("/api/corrections", [
            "scenario": displayed["active"].str,
            "revision": displayed["revision"].integer.to!string,
            "key": key, "decision": choice, "reason": reason
        ]);
    }
}

Invention[] decodeRows(JSONValue value)
{
    Invention[] rows;
    foreach (item; value.array)
    {
        Invention row;
        row.id = item["id"].integer;
        row.title = item["title"].str;
        row.year = item["year"].integer;
        row.category = item["category"].str;
        row.description = item["description"].str;
        row.type = item["type"].str;
        if (!item["source"].isNull) row.source = item["source"].str;
        rows ~= row;
    }
    return rows;
}
