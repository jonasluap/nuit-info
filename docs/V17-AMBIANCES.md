# V17 — Scénographie vivante

Mise à jour de la V16 : site web immersif, sans déplacements de jeu vidéo. Les douze inventions disposent d'un décor SVG original, d'une palette lumineuse, d'un cartel de scénographie et de transitions automatiques. L'intensité lumineuse est liée à la valeur de simulation (illustrative, non physique). La pause conserve le décor et arrête son animation lumineuse. Le réglage système de réduction des mouvements reste pris en compte.

## Lancement
Depuis la racine du dépôt : `py -m http.server 8000`. Ouvrir `http://localhost:8000/public/future-2045.html` ou `http://localhost:8000/public/museum-plan.html`. Les routes `?room=...`, `?exhibit=...` et `?tour=thematic` sont conservées.

## Validation
`node --test tests/*.test.js` : six fichiers de suites, 23 entrées TAP réussies (les anciens scripts contiennent également leurs propres assertions). Les 14 nouveaux tests contrôlent les douze décors, leur distinction et l'intensité. Chromium : passage automatique cœur → bague, pause, salle océanique, aucune erreur JavaScript avec les ressources embarquées. Navigation HTTP réelle bloquée dans l'environnement de test. Les décors sont des illustrations architecturales vectorielles, pas des salles 3D navigables. Aucune nouvelle dépendance externe.

Le code de Data Detective, du mode jury, de NOVA, du catalogue et du plan du musée est inchangé par rapport à la V16. La connexion au backend D et les pages des coéquipiers restent à intégrer.
