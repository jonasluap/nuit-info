# HUMANITY 2046 — Baddies +2

**Nuit de l’Info 2026 — IUT du Littoral Côte d’Opale**

HUMANITY 2046 est un musée virtuel retraçant les innovations humaines de 2006 à 2046. Notre équipe, **Baddies +2**, a intégré cinq défis dans une même application : immersion, fiabilité des données, mascotte interactive, fiches produits adaptatives et expérience web/terminal en langage D.

## Liens du projet

- Site : [HUMANITY 2046](https://philosophy-gas-weed-students.trycloudflare.com/museum-world.html)

Notre application est hébergée sur notre propre serveur,
développé en langage D et rendu accessible publiquement
grâce à un tunnel Cloudflare.

Nous avons développé et mis en service notre propre serveur HTTP en langage D avec Vibe.d. Le site est auto-hébergé par notre équipe et rendu accessible sur Internet grâce à un tunnel Cloudflare. Ce tunnel expose notre serveur : il ne remplace pas notre backend. Le lien dépend du maintien en fonctionnement du serveur et du tunnel.

## Lancer le projet en local

Depuis la racine du dépôt, avec LDC et DUB installés :

```bash
dub run --compiler=ldc2
```

Ou avec Docker :

```bash
docker build -t humanity2046 .
docker run --rm -p 8080:8080 humanity2046
```

Le serveur complet est accessible sur **http://localhost:8080/**.

| Fonctionnalité | Accès en ligne |
|---|---|
| Musée 3D | [Visiter](https://philosophy-gas-weed-students.trycloudflare.com/museum-world.html?renderer=software) |
| Galerie immersive | [Explorer](https://philosophy-gas-weed-students.trycloudflare.com/future-2045.html) |
| Plan et chronologie | [Consulter](https://philosophy-gas-weed-students.trycloudflare.com/museum-plan.html) |
| Data Detective | [Tester le mode jury](https://philosophy-gas-weed-students.trycloudflare.com/data-detective.html#jury-panel) |
| Sport Lab | [Explorer les produits](https://philosophy-gas-weed-students.trycloudflare.com/sport-lab/index.html) |
| Laboratoire partagé D/curl | [Tester](https://philosophy-gas-weed-students.trycloudflare.com/shared-detective.html) |

Pour une prévisualisation locale sous Windows : `py nova_server.py`, puis ouvrir `http://localhost:8000/public/museum-world.html?renderer=software`. Ce mode ne remplace pas les API du serveur D.

## Sujet national — Musée de l’humanité

Le musée propose quatre salles thématiques et une exposition temporaire, avec douze inventions fictives de 2045. Chaque invention possède une description, une simulation, un contexte scientifique et des limites.

La visite guidée est automatique ; le visiteur peut également se déplacer avec ZQSD/WASD ou les flèches, examiner un objet avec E et interrompre la visite avec Échap. Le plan, la galerie classique et la chronologie complètent l’expérience.

## 1. Data Detective — BGH

Notre objectif est de vérifier le nombre d’inventions de 2045 annoncé par le musée. Le moteur compare une copie du registre au catalogue de référence `data/inventions.json`, détecte les anomalies et propose des corrections justifiées.

**Comment tester :** ouvrir le mode jury, sélectionner une invention et simuler une anomalie (doublon, objet manquant ou date incorrecte). Le compteur passe par exemple de 12 à 13 en présence d’un doublon. Le jury peut accepter la correction ou la reporter en saisissant un motif. Le résultat avant/après, la source et la décision sont enregistrés dans l’historique.

Le parcours autonome détecte et restaure également les écarts démontrables. Le visiteur peut suspendre, annuler ou différer une correction, importer un registre et exporter les résultats en JSON. Le catalogue original reste intact.

## 2. Mascotte d’antan — CESI

**NOVA** est notre guide holographique animé. Elle accueille le visiteur, explique les inventions, signale les anomalies, confirme les restaurations et accompagne la transformation des fiches du Sport Lab.

**Comment tester :** explorer la galerie ou Data Detective, poser une question comme « Pourquoi cette anomalie ? » ou « Bilan », puis modifier la fréquence des interventions. NOVA peut être réduite, désactivée ou réactivée ; la voix est facultative et le texte reste disponible. Les préférences sont conservées dans le navigateur.

NOVA fonctionne avec des règles contextuelles et un rendu Canvas, sans service IA externe obligatoire. La synthèse vocale dépend du navigateur ; le pont vocal Windows est réservé à la démonstration locale.

## 3. Description Produit Caméléon — Decathlon

Le Sport Lab présente deux équipements issus des données JSON : des chaussettes Artengo et un vélo Gravel Van Rysel. Les fiches s’adaptent à chaque produit, avec des descriptions, variantes, scènes animées et outils de comparaison.

**Comment tester :** consulter les deux produits, puis ouvrir plusieurs rubriques techniques du vélo (caractéristiques, géométrie, transmission). Le moteur analyse les interactions distinctes et calcule un profil. À partir de 60 points, trois signaux distincts et deux catégories, NOVA annonce le passage automatique à une interface Pro plus détaillée. Le visiteur peut refuser cette adaptation ou revenir à la page simple.

Les scènes évoluent automatiquement ; les produits similaires et les outils techniques complètent la fiche. Le profil est calculé par le backend D, avec un moteur JavaScript équivalent en prévisualisation. Les prix et disponibilités proviennent de données archivées.

## 4. Programmez en langage D — SMAO#LAB

Le serveur **D / Vibe.d** assure le routage HTTP, la lecture du catalogue, les recherches, les filtres, les statistiques, la détection d’anomalies, les corrections, les votes, la persistance des décisions, le calcul du profil Caméléon et le rendu terminal.

L’architecture sépare contrôleurs (`source/controllers/`), services métier (`source/services/`), modèles, repositories et écrans terminal (`source/terminal/`). Le frontend graphique est développé en HTML, CSS et JavaScript.

**Comment tester :** lancer le serveur D, consulter `/api/health`, `/api/inventions` et `/api/stats`, puis ouvrir le laboratoire partagé pour effectuer une correction et consulter son historique. Les contrôles de paramètres et les réponses HTTP permettent de gérer les erreurs.

## 5. curl-moi ça — Othila Academy

Le serveur propose une interface texte UTF-8/ANSI accessible avec curl. Elle permet de parcourir les archives, les missions, les statistiques et le journal, sans navigateur. Le terminal et le laboratoire web utilisent le même état partagé.

**Comment tester :** directement sur notre serveur public (utiliser `curl.exe` sous Windows) :

```bash
curl -sL https://philosophy-gas-weed-students.trycloudflare.com/museum-world.html
curl -sL https://philosophy-gas-weed-students.trycloudflare.com/archives
curl -sL https://philosophy-gas-weed-students.trycloudflare.com/missions
curl -sL https://philosophy-gas-weed-students.trycloudflare.com/stats
curl -sL -d 'mission=duplicate' https://philosophy-gas-weed-students.trycloudflare.com/missions
curl -sL -d 'action=accept&reason=Doublon+confirme' https://philosophy-gas-weed-students.trycloudflare.com/missions/fix
curl -sL https://philosophy-gas-weed-students.trycloudflare.com/journal
```

Garder le laboratoire partagé ouvert pendant la démonstration pour observer la synchronisation des décisions entre le terminal et le navigateur.

## Tests

```bash
node --test tests/*.test.js
node public/sport-lab/test.mjs
dub test --compiler=ldc2
```

Les simulations utilisent des données fictives ou archivées. Les tests D et le fonctionnement du déploiement doivent être vérifiés dans l’environnement de rendu.

## Équipe — Baddies +2

- **Donya**
- **Manal**
- **Jonas**
- **Younais**
