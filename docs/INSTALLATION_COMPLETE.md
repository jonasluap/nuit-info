# HUMANITY 2046 — Installation des deux salles

Ce ZIP rassemble la galerie V11, Data Detective V12, l'inventaire cliquable et les liens contextuels dans les deux sens. Les fichiers sont à la racine du ZIP : data/, public/, docs/, tests/. Extraire dans le dossier nuit-info en acceptant de remplacer les fichiers correspondants, sans effacer les autres fichiers ni .git.

Depuis la racine nuit-info : `py -m http.server 8000`

- Galerie : http://localhost:8000/public/future-2045.html
- Data Detective : http://localhost:8000/public/data-detective.html

Actualiser avec Ctrl+F5. Le catalogue est dans data/inventions.json. Les liens transmettent l'identifiant de l'invention via le paramètre exhibit. Les restaurations sont locales et ne sont pas synchronisées entre les deux salles. Le backend D et les pages des autres équipiers ne sont pas inclus.

Tests (Node.js) : `node --test tests/*.test.js`.
