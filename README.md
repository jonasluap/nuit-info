<<<<<<< Updated upstream
# Humanity 2046 — SMAO#LAB

Musée numérique des réussites humaines (2006–2046). Les archives futures sont des projections fictives. Le serveur HTTP et la logique métier sont en **D**, avec Vibe.d ; le navigateur utilise HTML, CSS et JavaScript.

## Lancement
Avec LDC, DUB et OpenSSL : `dub run --compiler=ldc2` depuis la racine. Ouvrir http://localhost:8080. Tests unitaires : `ldc2 -unittest -main -Isource source/models/invention.d source/services/invention_service.d source/services/anomaly_service.d -of=/tmp/humanity-tests && /tmp/humanity-tests`. Tests HTTP : démarrer avec `STATE_DIR=/tmp/humanity-test-state dub run --compiler=ldc2`, puis `python3 tests/smoke.py` (les tests ajoutent des décisions et des votes). Voir [contrat API](docs/backend-api.md). Docker : `docker build -t humanity2046 .`, puis `docker run --rm -p 8080:8080 -v humanity-state:/app/data/runtime humanity2046`.

## Conception
Les modèles D représentent les inventions ; les repositories chargent le JSON et enregistrent les votes et décisions ; les services filtrent, trient, calculent les statistiques, simulent et corrigent les anomalies ; les controllers gèrent les requêtes HTTP et les réponses JSON ou texte. Web et terminal utilisent le même catalogue et les mêmes votes.

## Robustesse et qualité
Validation des paramètres, erreurs HTTP explicites, archives originales intactes pendant les simulations, journal de décisions et votes persistants. Les écritures sont sérialisées et remplacent atomiquement les fichiers sur Linux. Déploiement mono-instance, volume persistant requis. L'accès public sans compte autorise plusieurs votes par visiteur. Les tests unitaires et HTTP doivent être exécutés sur l'environnement cible avant le rendu.

## Défis
D : logique métier et serveur ; curl : accueil et écrans texte, votes partagés ; Data Detective : simulations et journal calculés par D ; interface de Donya et musée/Decathlon : intégration collective. Les réglages de NOVA restent côté navigateur. 
=======
# Humanity 2046

Serveur et version terminal écrits en **D** avec vibe.d. Le navigateur conserve
son interface existante. Les requêtes `curl` reçoivent du texte UTF-8 en
`text/plain`; les pages web continuent de recevoir les fichiers de `public/`.

## Lancer le serveur

Depuis la racine du dépôt, avec DMD ou LDC et DUB installés :

```sh
dub run
```

Le serveur écoute sur `0.0.0.0` et utilise le port `8080`, ou la variable
`PORT` fournie par l'hébergeur. Il doit être lancé depuis la racine pour lire
`data/inventions.json` et servir `public/`.

## Parcours terminal

```sh
curl -sL http://localhost:8080/
curl -sL http://localhost:8080/archives
curl -sL http://localhost:8080/archives/3
curl -sL http://localhost:8080/missions
curl -sL http://localhost:8080/journal
curl -sL http://localhost:8080/scan
```

L'accueil contient aussi les commandes d'interaction. Exemple :

```sh
curl -sL -d 'mission=date' http://localhost:8080/missions
curl -sL -d 'action=accept&reason=Correction+validee' http://localhost:8080/missions/fix
curl -sL http://localhost:8080/journal
curl -sL -X POST http://localhost:8080/reset
```

Les changements sont partagés dans l'état du serveur et persistés dans
`data/runtime-state.json`. Les routes JSON `/api/inventions`, `/api/history` et
`/data/inventions.json` exposent également cet état courant.
>>>>>>> Stashed changes
