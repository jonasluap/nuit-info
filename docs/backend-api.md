# Contrat API — Humanity 2046

Version : catalogue V11, 24 archives. Base locale : `http://localhost:8080`. Pas d'authentification. Les routes API renvoient du JSON UTF-8 avec `Cache-Control: no-store`. Les POST acceptent les formulaires URL-encodés ou JSON ; les exemples utilisent des formulaires. Les routes terminal utilisent du texte UTF-8 (voir [Othila](othila.md)).

## 1. Routes

| Méthode | Route | Entrées | Succès / résultat |
|---|---|---|---|
| GET | /api/health | — | 200, `{"status":"ok"}` |
| GET | /api/inventions | q, category, year, type, sort | 200, tableau d'inventions de référence |
| GET | /api/inventions/:id | id entier | 200, invention |
| GET | /api/categories | — | 200, tableau `{name,count}` |
| GET | /api/stats | — | 200, indicateurs du catalogue original |
| GET | /api/anomalies | scenario facultatif | 200, état partagé ou aperçu |
| POST | /api/simulation | scenario obligatoire | 200, nouvel état partagé |
| POST | /api/corrections | key, decision, reason ; scenario et revision facultatifs | 201, état et décision |
| GET | /api/history | — | 200, tableau du journal |
| GET | /api/votes | — | 200, objet ID → compteur |
| POST | /api/votes | id obligatoire | 201, `{id,votes}` |
| GET | /data/inventions.json | — | 200, catalogue original, compatibilité |

### Recherche et filtres

- `q` : recherche partielle dans le titre ou la description, sans distinction de casse.
- `category` : catégorie exacte, sans distinction de casse.
- `year` : année entière entre 2006 et 2046.
- `type` : `historique` ou `futur`.
- `sort` : `asc` (par défaut) ou `desc`, par année.

Les filtres sont cumulables. Une recherche sans résultat renvoie un tableau vide.

```bash
BASE=http://localhost:8080
curl -s "$BASE/api/inventions"
curl -s "$BASE/api/inventions/1"
curl -sG "$BASE/api/inventions" --data-urlencode "category=Énergie" --data-urlencode "type=futur"
curl -s "$BASE/api/inventions?year=2045&sort=desc"
curl -s "$BASE/api/categories"
curl -s "$BASE/api/stats"
```

### Format d'une invention

Exemple réel du catalogue :
```json
{
  "id": 1,
  "title": "Twitter",
  "year": 2006,
  "category": "Communication",
  "description": "Lancement du service de microblogging.",
  "source": "https://www.britannica.com/topic/Twitter",
  "type": "historique"
}
```
Les inventions futures ont `type: "futur"` et, dans le catalogue actuel, `source: null`.

## 2. Indicateurs

`GET /api/stats` concerne le catalogue original, pas la mission active. Pour les indicateurs de mission, lire `GET /api/anomalies` puis `stats`.

Exemple sur le catalogue actuel :
```json
{
  "raw": 24,
  "total": 24,
  "unique": 24,
  "errors": 0,
  "anomalies": 0,
  "score": 100,
  "historical": 8,
  "future": 16,
  "future2045": 12,
  "categories": 13
}
```
`raw` et `total` désignent le nombre de lignes ; `errors` et `anomalies` le nombre d'écarts. Le score est le pourcentage arrondi des lignes sans anomalie. `future2045` compte les lignes dont le type est futur et l'année 2045.

## 3. Simulation et corrections

`GET /api/anomalies` (sans paramètre) renvoie `rows`, `stats`, `issues`, `active`, `revision`, `history`. Une mission active vide correspond à l'état de référence.

Chaque issue possède `key` (index de ligne + règle), `i` (index commençant à zéro), `kind`, `msg`, `proposedRows` et `proposedStats`. Les deux derniers champs valent null si une correction automatique est impossible.

`GET /api/anomalies?scenario=duplicate` produit un aperçu sans mutation ; il ne possède pas les champs d'état partagé (`active`, `revision`, `history`). Les scénarios admis sont `duplicate`, `date`, `source`, `type`, `none`.

`POST /api/simulation` active la mission ; `scenario=none` réinitialise la copie sans effacer l'historique. Une nouvelle mission remplace la copie précédente.

`POST /api/corrections` :
- `key` : clé exacte renvoyée par la simulation courante.
- `decision` : accept (restaurer) ou review (laisser à vérifier).
- `reason` : justification non vide, maximum 1000 octets UTF-8, sans caractères de contrôle.
- `scenario` : si fourni, doit correspondre à la mission active.
- `revision` : si fournie et non négative, doit correspondre à l'état courant. Le navigateur l'envoie systématiquement.

Exemple reproductible (catalogue V11, doublon ajouté à l'index 24) :
```bash
BASE=http://localhost:8080
curl -s -d 'scenario=duplicate' "$BASE/api/simulation"
curl -s "$BASE/api/anomalies"
# Lire la clé dans issues et la révision ; les utiliser pour la décision.
curl -s -d 'scenario=duplicate&key=24:duplicate&decision=accept&reason=Doublon+confirme' "$BASE/api/corrections"
curl -s "$BASE/api/history"
curl -s -d 'scenario=none' "$BASE/api/simulation"
```
Le résultat de la correction comporte l'état partagé et un objet `decision`. Pour le doublon, le score passe de 96 à 100 et le nombre de lignes de 25 à 24. Les décisions incluent `date`, `action`, `scenario`, `kind`, `title`, `reason`, `before`, `after`, `original`, `proposed` (null en cas de review). Les décisions « review » ne retirent pas l'anomalie.

## 4. Votes

```bash
curl -s -d 'id=1' "$BASE/api/votes"
curl -s "$BASE/api/votes"
curl -s -d 'id=1' "$BASE/votes"
```
POST API et POST terminal incrémentent le même compteur. L'interface /archives.html lit les votes et actualise le compteur après un vote. Les autres visiteurs peuvent recharger la page. Les votes sont anonymes et répétables ; un ID inexistant renvoie 404 via l'API.

## 5. Erreurs

| Code | Exemple |
|---|---|
| 400 | Filtre invalide, ID non entier, décision ou scénario inconnu, motif invalide |
| 404 | Invention introuvable |
| 409 | Révision ou mission obsolète, anomalie introuvable, correction impossible |
| 500 | Erreur interne (lecture ou écriture, par exemple) |

Format des erreurs gérées par le contrôleur : `{"error":"message"}`. Les routes non enregistrées et les erreurs HTTP de l'infrastructure peuvent utiliser un autre format. Limite de corps HTTP : 64 Kio.

## 6. Intégration front-end

Les pages V19 /future-2045.html, /data-detective.html et /museum-plan.html chargent le catalogue via /api/inventions en priorité ; leurs incidents avancés et le mode jury restent locaux. Le bandeau montre le compteur de référence D, distinct du compteur interactif du jury. /data-detective.html#conservation-serveur lit et modifie l'état commun, avec synchronisation toutes les 2,5 secondes quand l'onglet est visible. /archives.html utilise les routes de recherche, catégories et votes.

Les écritures concernent uniquement la simulation et les votes, jamais le catalogue original. Les décisions sont publiques. Voir [architecture](smaolab.md) et [déploiement](deploiement.md).

## Profil Caméléon — Sport Lab

`POST /api/chameleon/profile`, corps JSON : `{"product":"velo","events":["spec","geometry","component"]}`. Les produits admis sont `velo` et `chaussettes`. Maximum 32 événements, longueur maximale 40 par événement. Le serveur calcule `score`, `ids`, `evidence`, `groups`, `eligible` ; l'exemple donne 60 points et `eligible: true`. Les répétitions ne cumulent pas les points, le meilleur signal par règle est retenu. Les événements inconnus ou incompatibles avec le produit ne donnent pas de points. Produit invalide ou requête invalide : HTTP 400. Pas de persistance ni d'identification. Voir [Sport Lab](../public/sport-lab/README.md).
