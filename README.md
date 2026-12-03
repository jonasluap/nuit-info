# HUMANITY 2046 — Nuit de l'Info 2026 | SMAO#LAB

Musée numérique des réussites humaines de 2006 à 2046 : 24 archives, dont 8 historiques et 16 projections explicitement fictives. Le visiteur explore la collection, vote et vérifie l'intégrité de sa mémoire.

## Pourquoi D ?
D et Vibe.d assurent le serveur HTTP **et la logique métier** : lecture du catalogue JSON, recherche, filtrage, tri, statistiques, détection de quatre types d'anomalies, propositions de restauration, décisions motivées, votes persistants et rendu ANSI pour curl. Le navigateur et le terminal partagent l'état du laboratoire et les votes. La V15 de Donya apporte la galerie 3D, le cabinet des futurs, NOVA commune et le mode jury local. Le TUI de Younais est conservé comme bonus indépendant.

## Architecture et qualité
`app.d` configure le routeur ; `controllers/` gère HTTP ; `services/` porte les règles ; `models/` représente les inventions ; `repositories/` charge et conserve les données ; `terminal/` produit les écrans texte. Les simulations n'altèrent jamais le catalogue original. Validation des paramètres, erreurs HTTP explicites, contrôle de révision et écritures atomiques sous Linux. Tests unitaires et tests HTTP automatisés. Stockage JSON mono-instance ; accès sans compte.

## Lancer et démontrer
Prérequis : LDC, DUB, bibliothèques de développement OpenSSL et zlib.
```bash
dub run --compiler=ldc2
curl -sL http://localhost:8080/
curl -sL -d 'mission=duplicate' http://localhost:8080/missions
curl -sL -d 'action=accept&reason=Doublon+confirme' http://localhost:8080/missions/fix
```
Navigateur : http://localhost:8080/ (galerie V15) ; /data-detective.html#jury-panel (mode jury) ; /shared-detective.html (laboratoire D/curl) ; /archives.html (catalogue/votes). Bonus local : `dub run --compiler=ldc2 -- --tui` avec un répertoire STATE_DIR distinct du serveur.

**Validation :** [GitHub Actions — compilation Docker, tests D, JS et HTTP réussis](https://github.com/jonasluap/nuit-info/actions/runs/47205520090) sur le commit `732f0f2`. Nouvelle intégration V15 : voir les résultats CI du commit courant. Hébergement public à valider.

**Documentation :** [Intégration V15](docs/integration-finale.md) · [Architecture SMAO#LAB](docs/smaolab.md) · [API](docs/backend-api.md) · [Terminal curl](docs/othila.md) · [Installation, tests et déploiement](docs/deploiement.md).
