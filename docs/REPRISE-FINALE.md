# Version collective reconstituée

Sources : dossier `nuit-info(2).zip` (V19 de Donya), archive `HUMANITY_2046_EQUIPE_NOVA_UNIFIEE.zip` (Sport Lab et backend). Les 15 fichiers du Sport Lab et les 22 sources D sont conservés à l’identique. Les 105 fichiers de Donya sont présents ; 9 contiennent les adaptations d’intégration préexistantes (navigation, API et état local). Le seul changement de code supplémentaire est dans `nova_server.py`, pour rediriger les liens publics vers le bon chemin en prévisualisation locale.

## Prévisualisation Windows

Depuis la racine, `py nova_server.py`, puis http://localhost:8000/public/museum-world.html?renderer=software ou http://localhost:8000/public/sport-lab/index.html?preview=1 . La voix locale Windows est préservée. Les fonctions qui dépendent de D nécessitent le serveur D.

## Application complète

Depuis la racine avec DUB et LDC installés : `dub run --compiler=ldc2`. Ouvrir http://localhost:8080/ et http://localhost:8080/sport-lab/index.html (sans preview). Le pont vocal Windows est uniquement disponible dans la prévisualisation Python ; le site D utilise le navigateur.

## Vérifications réalisées

39 tests Node du musée réussis ; 52 vérifications Sport Lab réussies ; 8 routes locales et 40 ressources JS/CSS accessibles, plus les fichiers JSON. Compilation D, rendu navigateur (Chromium bloqué par l’environnement) et voix Windows non vérifiés ici.
