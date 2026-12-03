module controllers.chameleon_controller;

import vibe.vibe;
import std.json : JSONValue, JSONType, parseJSON;
import services.chameleon_service : evaluateProfile;

void chameleonProfile(HTTPServerRequest req, HTTPServerResponse res) {
    res.headers["Cache-Control"] = "no-store";
    try {
        auto payload = parseJSON(req.json.toString());
        if (payload.type != JSONType.object) throw new Exception("Objet JSON attendu.");
        auto product = payload["product"].str;
        auto raw = payload["events"].array;
        if (raw.length > 32) throw new Exception("Trop d'événements.");
        string[] events;
        foreach (value; raw) {
            auto id = value.str;
            if (id.length > 40) throw new Exception("Événement invalide.");
            events ~= id;
        }
        auto result = evaluateProfile(product, events);
        res.writeBody(result.toString(), "application/json; charset=utf-8");
    } catch (Exception e) {
        res.statusCode = 400;
        res.writeBody(`{"error":"Produit ou événements invalides."}`, "application/json; charset=utf-8");
    }
}
