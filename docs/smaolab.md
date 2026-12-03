# SMAO#LAB — Documentation technique du back-end D

Nuit de l'Info 2026 · Humanity 2046  
Périmètre décrit : version intégrée V11, code validé au commit `732f0f2` du 3 décembre 2026.

## 1. Objectif et contribution du langage D

Humanity 2046 expose les réussites humaines entre 2006 et 2046. Le catalogue mêle archives historiques et projections fictives, identifiées comme telles. Le projet est consultable depuis un navigateur ou un terminal curl.

Le back-end n'est pas un simple serveur de fichiers : D prend en charge les règles du catalogue et du laboratoire partagé, le calcul des indicateurs, la gestion des décisions et des votes. La galerie WebGL, le guide NOVA et le moteur avancé local de Donya utilisent JavaScript ; ils ne sont pas présentés comme des réalisations en D.

| Domaine | Implémentation |
|---|---|
| HTTP, routage, négociation web/terminal | D + Vibe.d |
| Modèle, lecture JSON, recherche, filtrage, tri | D |
| Statistiques, quatre règles de cohérence, propositions | D |
| Simulation commune, décisions, révision, persistance | D |
| Rendu UTF-8/ANSI et radar terminal | D |
| Interface web, WebGL, interactions NOVA, atelier autonome | HTML, CSS, JS |

## 2. Architecture

```mermaid
flowchart TD
    W[Navigateur : catalogue et laboratoire partagé] --> R[app.d / routeur HTTP]
    C[curl : terminal ANSI] --> R
    U[TUI interactif POSIX] --> R
    R --> A[Contrôleur API]
    R --> T[Contrôleurs terminal]
    A --> S[Services D]
    T --> S
    S --> P[Repositories]
    P --> J[data/inventions.json : référence]
    P --> F[STATE_DIR : simulation et votes]
    R --> G[Pages et ressources publiques]
    G --> L[Galerie autonome / atelier avancé JS]
    L -->|Lecture du catalogue et de l'état D| A
```

| Fichier ou dossier | Responsabilité |
|---|---|
| `source/app.d` | Démarrage, configuration, déclaration des routes |
| `source/models/invention.d` | Structure typée Invention et sérialisation JSON |
| `source/repositories/invention_repository.d` | Lecture du catalogue et conversion vers le modèle D |
| `source/repositories/state_repository.d` | Chargement et sauvegarde des fichiers d'état |
| `source/services/invention_service.d` | Recherche, filtres, tri, catégories, détail, erreurs métier |
| `source/services/anomaly_service.d` | Détection, statistiques, simulation et propositions |
| `source/services/simulation_service.d` | État partagé, décisions, contrôle de révision et historique |
| `source/controllers/api_controller.d` | Requêtes HTTP, validation et réponses JSON |
| `source/controllers/terminal_controller.d` | Négociation texte et écrans statistiques/votes |
| `source/controllers/terminal_rich_controller.d` | Navigation ANSI, missions et radar |
| `source/terminal/core/store.d` | Adaptation de l'état D pour les écrans terminal |
| `source/terminal/core/models.d`, `rules.d` | Types et utilitaires de présentation/prévisualisation du terminal |
| `source/terminal/screens/`, `render/` | Écrans, couleurs, alignement, radar |
| `source/terminal/tui.d`, `api_client.d` | TUI clavier et client HTTP D sans écriture directe des fichiers |
| `public/` | Interfaces, scripts, styles, atlas WebP |

Les contrôleurs délèguent les mutations communes à `changeSimulation` et les votes à `voteFor`. Le terminal conserve ses types et utilitaires de rendu, mais ne dispose plus d'un stockage de simulation indépendant.

## 3. Modèle et intégrité des données

Le catalogue contient 24 objets, 13 catégories, 8 archives historiques et 16 futures. Chaque invention contient `id`, `title`, `year`, `category`, `description`, `source` et `type`. Les projections ont une source nulle. Les sources historiques sont fournies par le catalogue ; le moteur vérifie leur présence, pas leur exactitude ni leur disponibilité.

Les quatre règles D sont les suivantes :

| Scénario | Règle | Restauration |
|---|---|---|
| duplicate | ID déjà rencontré | Supprimer l'entrée supplémentaire |
| date | Année hors 2006–2046 | Reprendre l'année de la référence |
| source | Archive historique sans source | Reprendre la source de référence, si elle existe |
| type | Historique avant 2027, futur à partir de 2027 | Reprendre le type de référence |

Le scénario type peut aussi déclencher une alerte source. Une restauration de type corrige alors ces deux écarts simultanément.

### Calcul des indicateurs

- Entrées brutes : nombre de lignes.
- Archives uniques : nombre d'identifiants distincts.
- Anomalies : nombre de règles enfreintes détectées.
- Conformité : arrondi de 100 × (lignes sans anomalie / lignes totales), ou 100 si aucune ligne.

Le score compte les lignes atteintes, et non le nombre de règles enfreintes. Avec le scénario doublon, 25 lignes dont une en anomalie donnent 96 % de conformité et 24 ID uniques. Après restauration, les 24 lignes sont conformes. Cet indice ne constitue pas une preuve de vérité historique.

## 4. Parcours d'une requête

Exemple : l'utilisateur clique sur « Accepter la correction » dans le laboratoire partagé.

1. Le navigateur envoie un POST /api/corrections avec la mission, la clé de l'anomalie, la décision, la justification et la révision.
2. Le contrôleur valide les champs et délègue à `changeSimulation`.
3. Le service relit la référence et l'état courant ; il refuse une révision obsolète (409), une justification vide ou non conforme (400).
4. Le service retrouve l'anomalie et calcule une proposition à partir de la référence. Une décision « review » conserve les données en l'état.
5. Le journal reçoit date, action, mission, règle, titre, raison, indicateurs avant/après, archive d'origine et proposition acceptée.
6. L'état et le journal sont sauvegardés ensemble ; la révision est incrémentée.
7. Le résultat JSON permet de mettre à jour le navigateur. Les autres navigateurs visibles consultent l'état toutes les 2,5 secondes ; curl relit le même état lors de sa prochaine requête.

## 5. Persistance et robustesse

`data/inventions.json` est une référence de lecture. `STATE_DIR` (par défaut `data/runtime`) contient `simulation.json` et `votes.json`. Le premier contient la référence utilisée, la copie active, la mission, la révision et le journal. Le second associe les ID aux compteurs de votes. L'ancien fichier `corrections.json` sert de repli avant la création du nouvel état.

Les mutations sont sérialisées dans un seul processus D ; l'écriture se fait dans un fichier temporaire, remplacé par renommage sous Linux. Un changement du catalogue réinitialise la simulation à la nouvelle référence et conserve les décisions précédentes. Une réinitialisation de mission ne supprime pas le journal. Les entrées invalides produisent des erreurs HTTP explicites ; le corps des requêtes est limité à 64 Kio.

Les accès sont publics et sans authentification : il n'existe pas de contrôle d'identité, de limite par utilisateur ni de garantie d'un vote unique. Le laboratoire partagé peut être modifié par plusieurs visiteurs ; le contrôle de révision évite certaines corrections obsolètes. Les motifs sont publics, ne doivent pas contenir de données personnelles et ne peuvent pas contenir de caractères de contrôle. Les écritures atomiques ne remplacent pas une politique de sauvegarde. Ce stockage n'est pas conçu pour plusieurs instances concurrentes.

## 6. Intégration de la V11

- `/future-2045.html` : galerie autonome de 12 objets de 2045.
- `/data-detective.html` : atelier avancé local avec import, export, annulation et pilote.
- `/shared-detective.html` : atelier des quatre missions exécutées en D, partagé avec curl.
- `/archives.html` : recherche, filtres et votes servis par l'API D.

La V11 charge le catalogue via /api/inventions. Ses démonstrations autonomes restent locales afin de ne pas perturber l'état commun. Les préférences NOVA sont conservées dans le navigateur. Les règles avancées de l'atelier autonome ne sont pas portées en D.

## 7. Validation et limites

Le workflow [Backend D, run 47205520090](https://github.com/jonasluap/nuit-info/actions/runs/47205520090) a validé sur `732f0f2` : construction Docker, tests D de sélection et restauration, tests HTTP et terminal (largeur sans ANSI et délai), tests JS de Donya. Voir [le guide de tests et de déploiement](deploiement.md).

À vérifier avant remise : intégration finale de Manal, fusion vers main, hébergement public HTTPS, tests externes et vérification manuelle de la galerie/NOVA sur les navigateurs cibles. Le README de racine constitue la synthèse courte pour SMAO#LAB ; ce document complète sa description technique.

## 8. TUI interactif de Younais

Le mode `--tui` est une application cliente D utilisant libcurl via la bibliothèque standard. Il lit le catalogue et les propositions calculées par le serveur, envoie les décisions motivées avec la révision affichée et les votes par HTTP. Le serveur demeure l'unique propriétaire du stockage. L'interface se rafraîchit après chaque touche ou environ deux secondes d'inactivité. En cas de panne, aucune mutation locale de secours n'est effectuée. Les tests de la version précédente restent référencés ci-dessus ; voir la CI du nouveau commit pour la validation du TUI.
