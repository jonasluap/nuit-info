# HUMANITY 2046 — Nuit de l'Info 2026 | SMAO#LAB

Musée numérique des réussites humaines de 2006 à 2046 : 24 archives, dont 8 historiques et 16 projections explicitement fictives. Le visiteur explore la collection, vote et vérifie l'intégrité de sa mémoire.

## Pourquoi D ?
D et Vibe.d assurent le serveur HTTP **et la logique métier** : lecture du catalogue JSON, recherche, filtrage, tri, statistiques, détection de quatre types d'anomalies, propositions de restauration, décisions motivées, votes persistants et rendu ANSI pour curl. Le navigateur, curl et le TUI interactif POSIX partagent l'état du laboratoire et les votes. Les animations 3D, NOVA et les démonstrations autonomes avancées restent en JavaScript.

## Architecture et qualité
`app.d` configure le routeur ; `controllers/` gère HTTP ; `services/` porte les règles ; `models/` représente les inventions ; `repositories/` charge et conserve les données ; `terminal/` produit les écrans texte. Les simulations n'altèrent jamais le catalogue original. Validation des paramètres, erreurs HTTP explicites, contrôle de révision et écritures atomiques sous Linux. Tests unitaires et tests HTTP automatisés. Stockage JSON mono-instance ; accès sans compte.

## Lancer et démontrer
Prérequis : LDC, DUB, bibliothèques de développement OpenSSL, zlib et libcurl.
```bash
dub run --compiler=ldc2
curl -sL http://localhost:8080/
curl -sL -d 'mission=duplicate' http://localhost:8080/missions
curl -sL -d 'action=accept&reason=Doublon+confirme' http://localhost:8080/missions/fix
```
Dans un deuxième terminal, lancer `dub run --compiler=ldc2 -- --tui` (serveur déjà démarré). Pour un autre serveur, définir `HUMANITY_URL`.

Navigateur : http://localhost:8080/shared-detective.html (laboratoire commun) ; /future-2045.html (galerie 3D) ; /archives.html (catalogue/votes).

**Validation :** [GitHub Actions — compilation Docker, tests D, JS et HTTP réussis](https://github.com/jonasluap/nuit-info/actions/runs/47205520090) sur le commit `732f0f2`. Hébergement public et intégration finale à valider.

**Documentation :** [Architecture SMAO#LAB](docs/smaolab.md) · [API](docs/backend-api.md) · [Terminal curl](docs/othila.md) · [Installation, tests et déploiement](docs/deploiement.md).
