# V14 — Atelier du conservateur et NOVA vivante

## Installation
Extraire le ZIP à la racine `nuit-info`, sans supprimer `.git` ni les fichiers de l'équipe. Lancer `py -m http.server 8000`. Ouvrir `http://localhost:8000/public/data-detective.html#jury-panel` ou `http://localhost:8000/public/future-2045.html`. La galerie V11/V13 est conservée.

## Démonstration
- L'atelier s'ouvre automatiquement sur un incident lorsqu'il entre dans la zone visible (si aucune session n'est déjà sauvegardée).
- L'objet tourne dans un canvas via le moteur Museum3D : WebGL si disponible, rendu logiciel avec atlas de rotation ou maillage de secours autrement.
- Les preuves comparent la notice observée et le catalogue local. Les nombres et l'écart sont calculés, et les données sources sont consultables.
- Le visiteur choisit une correction ou laisse l'incident à vérifier avec un motif obligatoire. Aucune correction automatique sur cette copie; les décisions sont conservées dans le stockage local et exportables.
- NOVA dans Data Detective est désormais une illustration vectorielle articulée (sans photo) : regard, clignement, mouvement de tête, animation de la bouche à l'affichage d'un message, couleur d'état. Voix facultative, pas de synchronisation phonétique réelle. Préférences existantes conservées.
- La galerie reste autonome et utilise son avatar précédent; l'intégration backend D n'est pas incluse.

## Vérification
`node --test tests/*.test.js` : suites existantes réussies. Chromium avec ressources embarquées : déclenchement automatique, preuves, motif obligatoire, refus de corriger, persistance simulée, changement de scénario, acceptation, mouvement de l'avatar, réduction/désactivation et variation des images du canvas. Aucun test matériel WebGL ni validation HTTP réelle dans cet environnement.
