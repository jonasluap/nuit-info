# Humanity 2046 — SMAO#LAB

Musée des réussites humaines (2006–2046) : archives historiques et projections fictives. Serveur HTTP, logique métier, simulations et terminal en **D / Vibe.d**, interface HTML/CSS/JS.

## Lancement
Depuis la racine : `dub run --compiler=ldc2`. Navigateur : http://localhost:8080. Docker : `docker build -t humanity2046 .`, puis `docker run --rm -p 8080:8080 -v humanity-state:/app/data/runtime humanity2046`. Variables : PORT, BIND_ADDRESS (0.0.0.0 en hébergement), STATE_DIR.

## Architecture et robustesse
Modèles et repositories D, services de recherche, tri, statistiques, anomalies et corrections ; contrôleurs HTTP JSON et terminal ANSI. Une simulation partagée entre web et curl, journal et votes persistants. Écritures atomiques sur Linux, catalogue de référence préservé, validation des paramètres, erreurs HTTP et contrôle de révision. Une seule instance serveur et un volume persistant. Le journal est public : ne pas saisir de données personnelles.

## Défis et démonstration
```sh
curl -sL http://localhost:8080/
curl -sL http://localhost:8080/archives
curl -sL http://localhost:8080/scan
curl -sL -d 'mission=date' http://localhost:8080/missions
curl -sL -d 'action=accept&reason=Date+corrigee' http://localhost:8080/missions/fix
curl -sL http://localhost:8080/journal
```
Galerie V11 : /future-2045.html ; atelier autonome avancé : /data-detective.html ; atelier D partagé avec curl : /shared-detective.html ; catalogue/votes : /archives.html. Les démonstrations autonomes restent isolées ; le laboratoire partagé et curl utilisent le même état D. NOVA conserve ses préférences dans le navigateur. Decathlon : [Sport Lab](/public/sport-lab/README.md), accessible à `/sport-lab/index.html` depuis le musée. Fiche neutre, moteur comportemental (60 points, 3 actions distinctes, 2 catégories), invitation NOVA et comparateur Pro. Les données Decathlon et le journal de simulation du Sport Lab restent locaux au navigateur ; le laboratoire partagé du musée utilise le serveur D.

## Tests
`ldc2 -unittest -main -Isource source/models/invention.d source/services/invention_service.d source/services/anomaly_service.d -of=/tmp/humanity-tests && /tmp/humanity-tests`. Tests HTTP : démarrer avec `STATE_DIR=/tmp/humanity-test-state dub run --compiler=ldc2`, puis `python3 tests/smoke.py`. Voir [contrat API](docs/backend-api.md). GitHub Actions compile et teste Docker.

Tests Sport Lab : `node public/sport-lab/test.mjs` (Node.js 22). Pour le frontend seul : `py -m http.server 8000 --directory public` puis `http://localhost:8000/sport-lab/index.html` ; les API D nécessitent le serveur D.
