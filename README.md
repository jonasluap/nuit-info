# HUMANITY 2046 — Nuit de l'Info 2026 | SMAO#LAB

Musée numérique des réussites humaines de 2006 à 2046 : 24 archives, dont 8 historiques et 16 projections explicitement fictives. Le visiteur explore la collection, vote et vérifie l'intégrité de sa mémoire.

## Pourquoi D ?
D et Vibe.d assurent le serveur HTTP **et la logique métier** : lecture du catalogue JSON, recherche, filtrage, tri, statistiques, détection de quatre types d'anomalies, propositions de restauration, décisions motivées, votes persistants et rendu ANSI pour curl. Le navigateur et le terminal partagent l'état du laboratoire et les votes. La V19 de Donya apporte le musée virtuel explorable, la galerie 3D, le plan, la chronologie, NOVA et le mode jury local. Le TUI de Younais est conservé comme bonus indépendant. Sport Lab de Manal adapte les fiches Decathlon grâce au profil calculé en D.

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
Navigateur : http://localhost:8080/ (musée virtuel V19) ; /museum-plan.html (plan et chronologie) ; /future-2045.html (galerie) ; /data-detective.html#jury-panel (mode jury) ; /data-detective.html#conservation-serveur (registre serveur commun) ; /archives.html (catalogue/votes) ; /sport-lab/index.html (Decathlon). Bonus local : `dub run --compiler=ldc2 -- --tui` avec un répertoire STATE_DIR distinct du serveur.

**Validation :** [GitHub Actions — version intégrée V15 validée](https://github.com/jonasluap/nuit-info/actions/runs/47221932381) sur le commit `a5c54e4`. V19 et Sport Lab : voir la CI du commit courant. Hébergement public à valider.

**Documentation :** [Intégration de l'équipe](docs/integration-finale.md) · [Architecture SMAO#LAB](docs/smaolab.md) · [API](docs/backend-api.md) · [Terminal curl](docs/othila.md) · [Installation, tests et déploiement](docs/deploiement.md).
