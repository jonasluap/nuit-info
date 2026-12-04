"""Tests HTTP sans dépendance. Utiliser un serveur et un STATE_DIR de test."""
import json
import os
import re
import urllib.parse
import urllib.request
import urllib.error

BASE = os.environ.get("TEST_URL", "http://127.0.0.1:8080").rstrip("/")

def request(path, fields=None, expected=200, raw=False):
    data = None if fields is None else urllib.parse.urlencode(fields).encode()
    req = urllib.request.Request(BASE + path, data=data, headers={"User-Agent": "curl/8.0"})
    try:
        response = urllib.request.urlopen(req, timeout=10)
    except urllib.error.HTTPError as error:
        response = error
    with response:
        assert response.status == expected, (path, response.status, response.read())
        body = response.read().decode()
        if raw:
            assert response.headers.get_content_type() == "text/plain"
            assert all(len(re.sub(r'\x1b\[[0-?]*[ -/]*[@-~]', '', line)) <= 80 for line in body.splitlines()), path
            return body
        return json.loads(body)

assert request("/api/health")["status"] == "ok"
rows = request("/api/inventions")
assert len(rows) == 24 and request("/api/stats")["total"] == len(rows)
assert request("/api/inventions/24")["type"] == "futur"
assert request("/api/stats")["future2045"] == sum(r["year"] == 2045 and r["type"] == "futur" for r in rows) == 12
first = rows[0]
assert request("/api/inventions/" + str(first["id"]))["id"] == first["id"]
assert request("/api/inventions?year=not-a-year", expected=400)["error"]
assert request("/api/inventions/999999999", expected=404)["error"]
for row in request("/api/inventions?" + urllib.parse.urlencode({"category": first["category"]})):
    assert row["category"] == first["category"]
for scenario in ("duplicate", "date", "source", "type"):
    snapshot = request("/api/simulation", {"scenario": scenario})
    finding = next(f for f in snapshot["issues"] if f["kind"] == scenario)
    assert finding["proposedStats"]["errors"] < snapshot["stats"]["errors"]
    fields = {"scenario": scenario, "key": finding["key"], "decision": "accept", "reason": "Smoke test"}
    result = request("/api/corrections", fields, expected=201)
    assert result["stats"]["errors"] == 0
    assert result["decision"]["reason"] == "Smoke test"
assert request("/api/history")[-1]["action"] == "Correction acceptée"
key = str(first["id"])
before = request("/api/votes").get(key, 0)
assert request("/api/votes", {"id": key}, expected=201)["votes"] == before + 1
assert request("/api/votes").get(key) == before + 1
assert "VOTE ENREGISTRÉ" in request("/votes", {"id": key}, raw=True)
assert request("/api/votes").get(key) == before + 2
for path in ("/", "/inventions", "/timeline", "/categories", "/stats", "/votes", "/archives/1", "/missions", "/journal", "/scan", "/scan/live"):
    assert request(path, raw=True).strip()
request("/missions", {"mission": "duplicate"}, raw=True)
assert request("/api/anomalies")["stats"]["errors"] == 1
assert request("/api/anomalies")["active"] == "duplicate"
request("/missions/fix", {"action": "accept", "reason": "Terminal smoke test"}, raw=True)
assert request("/api/anomalies")["stats"]["errors"] == 0
assert request("/api/history")[-1]["reason"] == "Terminal smoke test"
request("/api/simulation", {"scenario": "date"})
assert request("/missions", raw=True)
request("/api/simulation", {"scenario": "none"})
assert request("/api/anomalies")["active"] == ""
print("Tests HTTP réussis")

# Verify that the D server serves the final frontend and the shared lab.
for path, marker in [
    ("/", "museum-world.js"),
    ("/museum-world.html?renderer=software", "museum-world-renderer.js"),
    ("/museum-plan.html", "museum-plan.js"),
    ("/museum-plan.html#chronologie", "chronologie"),
    ("/future-2045.html?room=insolite", "museum-ambience.js"),
    ("/future-2045.html?tour=thematic", "cinematic-gallery.js"),
    ("/js/museum-plan.js", "/api/inventions"),
    ("/js/museum-world-core.js", "Museum"),
    ("/js/museum-rooms.js", "insolite"),
    ("/future-2045.html", "jury-ui.js"),
    ("/data-detective.html", "nova-live.js"),
    ("/data-detective.html", "server-conservation.js"),
    ("/js/server-conservation.js", "/api/anomalies"),
    ("/archives.html", "archives.js"),
    ("/js/jury-ui.js", "/api/inventions"),
    ("/js/detective-v12.js", "/api/inventions"),
    ("/js/cinematic-gallery.js", "/api/inventions"),
    ("/js/backend-status.js", "future2045"),
    ("/css/backend-connection.css", ".backend-connection"),
]:
    req = urllib.request.Request(BASE + path, headers={"User-Agent": "Mozilla/5.0", "Accept": "text/html"})
    with urllib.request.urlopen(req, timeout=10) as response:
        assert response.status == 200 and marker in response.read().decode(), path
print("Ressources V19 et laboratoire D accessibles")

# Verify that the new assets are served and the Windows bridge is not exposed.
for path, signature in [("/assets/exhibits/heart.webp", b"RIFF"), ("/assets/ambiences/heart.svg", b"<svg")]:
    with urllib.request.urlopen(BASE + path, timeout=10) as response:
        assert response.status == 200 and signature in response.read()[:512], path
try:
    urllib.request.urlopen(BASE + "/nova_server.py", timeout=10)
except urllib.error.HTTPError as error:
    assert error.code == 404
else:
    raise AssertionError("Windows bridge source must not be public")

# Real JSON HTTP API for the adaptive Decathlon experience.
def profile(product, events, expected=200):
    req = urllib.request.Request(BASE + "/api/chameleon/profile",
        data=json.dumps({"product": product, "events": events}).encode(),
        headers={"Content-Type": "application/json"})
    try:
        response = urllib.request.urlopen(req, timeout=10)
    except urllib.error.HTTPError as error:
        response = error
    with response:
        assert response.status == expected, response.status
        return json.load(response)

p = profile("velo", ["spec", "geometry", "component"])
assert p["score"] == 60 and p["eligible"] and p["groups"] >= 2
assert profile("velo", ["spec", "spec", "read:spec"])["score"] == 20
assert not profile("velo", ["compare", "advanced"])["eligible"]
assert profile("chaussettes", ["spec", "material", "component"])["eligible"]
assert profile("chaussettes", ["geometry"])["score"] == 0
assert profile("unknown", [], 400)["error"]
assert profile("velo", ["spec"] * 33, 400)["error"]
for path in ["/sport-lab/index.html", "/sport-lab/app.js", "/sport-lab/adaptive.js", "/sport-lab/data/velo.json", "/sport-lab/data/chaussettes.json"]:
    with urllib.request.urlopen(BASE + path, timeout=10) as response:
        assert response.status == 200 and response.read(), path
print("Sport Lab : API D, seuils et ressources vérifiés")

# Terminal parity: same curatorial map, labels, product data and profile.
rooms = {
    "body": [13, 21], "communication": [18, 19], "mobility": [15, 22],
    "culture": [23, 24], "insolite": [14, 17, 16, 20],
}
home = request("/", raw=True)
for path in ("/rooms", "/gallery", "/nova", "/sports"):
    assert path in home
    assert request(path, raw=True).strip()
for room, ids in rooms.items():
    screen = request("/rooms/" + room, raw=True)
    for id in ids:
        assert "/gallery/" + str(id) in screen
        assert request("/gallery/" + str(id), raw=True).strip()
assert request("/rooms/unknown", expected=404, raw=True)
assert request("/gallery/999", expected=404, raw=True)
assert request("/sports/unknown", expected=404, raw=True)
for product, event in (("velo", "geometry"), ("chaussettes", "material")):
    assert "MODE SIMPLE" in request("/sports/" + product, raw=True)
    assert "MODE PRO" in request("/sports/" + product + "?events=spec," + event + ",component", raw=True)
assert request("/sports/velo?events=" + ",".join(["spec"] * 33), expected=400, raw=True)
request("/missions", {"mission": "duplicate"}, raw=True)
assert "96%" in request("/stats", raw=True)
assert "96%" in request("/nova", raw=True)
request("/reset", {}, raw=True)
print("Terminal : salles V19, galerie, NOVA, Sport Lab et état commun vérifiés")

# All reference data remains available in the terminal; the old page is gone.
full = request("/museum-data", raw=True)
for row in rows:
    assert row["title"] in full, row["id"]
assert "Aether Heart" in full and "Ocean Keeper" in full
try:
    urllib.request.urlopen(BASE + "/shared-detective.html", timeout=10)
except urllib.error.HTTPError as error:
    assert error.code == 404
else:
    raise AssertionError("The separate curl laboratory page must be removed")
print("Catalogue terminal complet ; registre serveur intégré à Data Detective")
