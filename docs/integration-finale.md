# Intégration finale — HUMANITY 2046 V15

## Versions réunies

- Donya : commit `08ed5ba`, V15 (cabinet des futurs, mode jury, NOVA holographique commune, galerie et modèles 3D).
- Younais : commit `e653975`, intégré par `394ae8a` ; accueil curl adapté à la galerie, écrans ANSI et TUI POSIX original.
- Jonas : back-end D, catalogue REST, statistiques, simulation partagée, votes et journal ; dernière version restaurée `775693b`.

## Lancement de l'application intégrée

```bash
git switch feature/jonas
git pull --ff-only origin feature/jonas
dub run --compiler=ldc2
```

| Page | Usage |
|---|---|
| / | Galerie V15 dans le navigateur, accueil ANSI pour curl |
| /future-2045.html | Les 12 objets de 2045 et compteur local du mode jury |
| /data-detective.html | Cabinet des futurs V15 et NOVA commune |
| /data-detective.html#jury-panel | Comparaison des preuves et décision humaine |
| /shared-detective.html | Quatre missions calculées en D, état commun avec curl |
| /archives.html | Catalogue REST, filtres et votes partagés |

Les trois contrôleurs V15 chargent le catalogue via /api/inventions en priorité et peuvent lire le JSON de référence si l'API est indisponible. Le bandeau affiche l'état du laboratoire D et le nombre d'objets fictifs de 2045 calculé par le serveur (12 à l'origine). Le compteur interactif de Donya reste propre au mode jury local : il ne doit pas être confondu avec ce nombre de référence.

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
python3 tests/smoke.py
```

Le test HTTP requiert un serveur de test et écrit des votes/décisions. La CI construit Docker, exécute les tests D et les quatre suites JS de Donya, puis vérifie le serveur et les ressources V15. Les tests de navigateur (WebGL, voix, préférences NOVA, mise à vérifier, acceptation, rechargement et compteur de la galerie) restent à faire manuellement après déploiement.

L'URL publique, le défi Decathlon et le front final de Manal ne sont pas établis dans les branches consultées. Ne pas présenter ces éléments comme validés.
