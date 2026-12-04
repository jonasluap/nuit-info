# Intégration finale — HUMANITY 2046 V19

## Versions réunies

- Donya : commit `40c7007`, V19 (musée virtuel, quatre salles, exposition temporaire, chronologie, galerie, NOVA et mode jury).
- Younais : commit `e653975`, intégré par `394ae8a` ; accueil curl adapté à la galerie, écrans ANSI et TUI POSIX original.
- Jonas : back-end D, catalogue REST, statistiques, simulation partagée, votes et journal ; dernière version restaurée `775693b`.

- Manal : Sport Lab V8, intégré depuis `main` (`a4ecfa0`), fiches Decathlon adaptatives et API de profil D.

## Lancement de l'application intégrée

```bash
git switch feature/jonas
git pull --ff-only origin feature/jonas
dub run --compiler=ldc2
```

| Page | Usage |
|---|---|
| / | Musée virtuel V19 dans le navigateur (sauf index.html d'équipe), accueil ANSI pour curl |
| /museum-world.html?renderer=software | Musée virtuel en rendu logiciel forcé |
| /museum-plan.html | Plan du musée et chronologie (#chronologie) |
| /future-2045.html?room=insolite | Exposition temporaire |
| /future-2045.html?tour=thematic | Visite guidée autonome |
| /future-2045.html | Les 12 objets de 2045 et compteur local du mode jury |
| /data-detective.html | Cabinet des futurs V15 et NOVA commune |
| /data-detective.html#jury-panel | Comparaison des preuves et décision humaine |
| /data-detective.html#conservation-serveur | Registre intégré : quatre missions calculées en D, état commun avec curl |
| /archives.html | Catalogue REST, filtres et votes partagés |
| /sport-lab/index.html | Sport Lab, défi Decathlon |

Les quatre scripts V19 (galerie, cabinet, jury et plan) chargent le catalogue via /api/inventions en priorité et peuvent lire le JSON de référence si l'API est indisponible. Le bandeau affiche l'état du laboratoire D et le nombre d'objets fictifs de 2045 calculé par le serveur (12 à l'origine). Le compteur interactif de Donya reste propre au mode jury local : il ne doit pas être confondu avec ce nombre de référence.

## Séparation des états

Le mode jury de Donya repose sur une copie locale (localStorage sur la même origine) et ses trois scénarios propres : doublon, notice manquante, date incohérente. Il demande une décision motivée, conserve son registre et actualise le compteur de la galerie. La démonstration autonome utilise une autre copie et ne peut pas modifier le choix du jury. Le laboratoire partagé D possède ses quatre scénarios et sa propre persistance serveur, accessible à la fois par HTTP et curl. Les règles avancées JS de Donya ne sont pas présentées comme du code D.

Le TUI original de Younais est conservé sans réintroduire l'intégration HTTP annulée. Pour le tester sans conflit d'écriture avec le serveur, utiliser un état séparé :
```bash
STATE_DIR="$(mktemp -d)" dub run --compiler=ldc2 -- --tui
```
Il utilise ses simulations propres et son ancien journal. Ne pas le présenter comme synchronisé avec le navigateur ; utiliser curl pour démontrer la synchronisation effective.

## Validation

```bash
node --test tests/*.test.js
node public/sport-lab/test.mjs
python3 tests/smoke.py
```

Le test HTTP requiert un serveur de test et écrit des votes/décisions. La CI construit Docker, exécute les tests D et toutes les suites JS de Donya, puis vérifie le serveur et les ressources V19. Les tests de navigateur (WebGL, voix, préférences NOVA, mise à vérifier, acceptation, rechargement et compteur de la galerie) restent à faire manuellement après déploiement.

Le Sport Lab de Manal est désormais intégré. L'URL publique et la validation visuelle des cinq défis restent à confirmer. Les résultats des nouvelles suites doivent être vérifiés avant de déclarer la fusion validée.

## Voix et navigation V19

Le musée virtuel conserve ses modèles et son organisation locale (`future-catalog.js`, `museum-rooms.js`), sans changer le catalogue D. Les quatre salles et l'exposition temporaire contiennent douze objets uniques. ZQSD/WASD pour se déplacer, flèches et souris pour s'orienter, E pour examiner. Le paramètre `renderer=software` force le rendu Canvas 2D. Le fichier `nova_server.py` est conservé comme outil de démonstration Windows local, jamais lancé en production ni copié dans l'image Docker. Le serveur D ne fournit pas le pont vocal Windows ; le site utilise la synthèse navigateur et les sous-titres. Ne pas lancer le serveur Python pour le déploiement D.

## Sport Lab / Decathlon

La fiche s'adapte à partir de trois signaux techniques distincts, de deux catégories de signaux et d'un score minimal de 60. L'API `POST /api/chameleon/profile` calcule le profil en D ; elle est sans état et ne stocke pas d'identité. Le front conserve les événements de la session et contrôle la transition. Les données produit originales sont conservées. Voir [le guide Sport Lab](../public/sport-lab/README.md).
