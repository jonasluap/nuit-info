# Sport Lab — Défi Decathlon : Description Produit Caméléon

**Nuit de l'Info 2026 — Équipe Baddies +2**

## Notre concept

Nous avons imaginé une interface intelligente qui s'adapte automatiquement au comportement de l'utilisateur.

Intégré au musée HUMANITY 2046, notre Sport Lab présente deux équipements Decathlon : une paire de chaussettes RS 100 et un vélo Gravel Van Rysel.

Notre objectif est simple : **ce n'est pas à l'utilisateur de s'adapter au site, mais au site de s'adapter à l'utilisateur.**

## Comment ça fonctionne ?

### 1. Une page neutre et simple

Lors de sa première visite, l'utilisateur découvre une interface épurée contenant uniquement les informations essentielles :

- Photos, prix et description du produit.
- Tailles et caractéristiques principales.
- Mise en situation sportive avec des scènes automatiquement animées.

Aucun formulaire, aucune inscription et aucun bouton d'activation du mode Pro.

### 2. Un moteur comportemental intelligent

Pendant la navigation, un système de points invisible analyse l'intérêt technique du visiteur.

| Action de l'utilisateur | Points |
|---|---:|
| Regarder les photos ou le prix | 0 |
| Défilement rapide | 0 |
| Consulter davantage de caractéristiques | +20 |
| Explorer les composants ou matériaux | +20 |
| Consulter les variantes techniques | +25 |
| Consulter les accessoires ou l'entretien | +15 |
| Demander une définition technique | +10 |
| Effectuer une recherche technique | +25 |
| Faire une pause de 6 secondes sur une rubrique technique après un scroll | +10 à 18 |

Les actions répétées ne permettent pas d'accumuler indéfiniment des points.

Le moteur déclenche la transformation lorsque trois conditions sont réunies :

- Au moins 60 points.
- Trois interactions distinctes minimum.
- Deux catégories techniques différentes minimum.

Le moteur détecte un besoin d'informations avancées, et non la profession réelle de l'utilisateur.

### 3. Transformation automatique vers la page Pro

Lorsque le seuil est atteint, notre mascotte NOVA avertit le visiteur que son interface va évoluer.

Après trois secondes, la page se transforme automatiquement et un widget affiche :

**« Bienvenue sur la page Pro ! »**

L'utilisateur découvre une nouvelle interface, plus immersive, technique et interactive. Il peut revenir au mode simple à tout moment.

### 4. Une véritable expérience professionnelle

Le mode Pro propose quatre espaces interactifs :

- **Exploration :** découverte visuelle des composants et caractéristiques techniques.
- **Comparatif :** comparaison avec de véritables articles Decathlon similaires.
- **Configurations :** comparaison des tailles, dimensions et variantes.
- **Simulation :** outils de calcul adaptés au produit.

L'interface et les fonctionnalités sont différentes selon qu'il s'agit du vélo ou des chaussettes.

## Comment tester notre concept ?

1. Ouvrir le Sport Lab et sélectionner le vélo.
2. Consulter la fiche produit simple.
3. Ouvrir les détails des caractéristiques (+20).
4. Explorer le cadre et la géométrie (+20).
5. Consulter la transmission et le freinage (+20).
6. Attendre trois secondes après l'annonce de NOVA.
7. Découvrir automatiquement la page Pro.
8. Tester le comparateur d'articles similaires.

Il est également possible d'accumuler des points naturellement en prenant le temps de consulter les différentes rubriques techniques.

## Les quatre niveaux du défi

| Niveau | Notre réalisation |
|---|---|
| Interface à géométrie variable | Interfaces différentes selon le produit et transformation Neutre → Pro. |
| Créativité UX | Scènes animées, exploration interactive, comparateurs visuels et recommandations. |
| Accessibilité | Lecture audio, navigation clavier, lecture épurée, taille du texte et animations réduites. |
| Intelligence contextuelle | Moteur comportemental personnalisé, sans formulaire ni intervention manuelle. |

## Technologies utilisées

- **D :** calcul des points et décision de transformation côté serveur.
- **JavaScript :** détection des interactions et adaptation dynamique de l'interface.
- **HTML / CSS / Canvas :** design, animations et expériences interactives.
- **JSON :** exploitation des données officielles Decathlon.

Notre moteur intelligent fonctionne sans clé API ni intelligence artificielle externe. Le développement a été assisté par IA.

Les comparaisons reposent sur les JSON fournis et les fiches officielles des articles similaires. Les scènes et simulations restent illustratives.

## Lancer le projet

Depuis la racine du projet :

```bash
dub run
```

Accéder à :

http://localhost:8080/sport-lab/index.html

Pour tester uniquement le frontend :

```bash
py -m http.server 8000 --directory public
```

http://localhost:8000/sport-lab/index.html?preview=1

Le mode de prévisualisation utilise une version JavaScript du moteur comportemental.

## Tests

```bash
node public/sport-lab/test.mjs
```

52 assertions JavaScript validées. Le parcours de transformation automatique a également été testé dans Chromium avec une API simulée. La validation du serveur D réel reste à effectuer.

## Notre innovation

**Page neutre → Analyse comportementale → Quota de points → Annonce NOVA → Transformation automatique → Page
