# Othila Academy — Démonstration du terminal curl

Le terminal et le navigateur utilisent le même serveur HTTP D/Vibe.d. La racine renvoie un écran texte pour curl ou un client demandant text/plain sans text/html, et redirige un navigateur vers le musée. Les couleurs ANSI, tableaux et radar sont générés en D. Les commandes ci-dessous ne nécessitent ni compte ni clé.

## Parcours du jury

Démarrer le serveur depuis la racine du dépôt avec `dub run --compiler=ldc2`. Pour le rendu public, remplacer BASE par l'URL HTTPS réellement déployée.

```bash
BASE=http://localhost:8080
curl -sL --max-time 10 "$BASE/"
curl -sL "$BASE/archives"
curl -sL "$BASE/archives/3"
curl -sG "$BASE/archives" --data-urlencode 'q=Espace'
curl -sL "$BASE/missions"
curl -sL "$BASE/journal"
curl -sL "$BASE/scan"
curl -sLN --max-time 10 "$BASE/scan/live"
```

Les autres écrans sont /inventions (alias du registre), /timeline, /categories, /stats et /votes. /quiz est un alias des missions, pas un quiz distinct.

## Interaction web ↔ terminal

1. Ouvrir `/data-detective.html#conservation-serveur` et garder l'onglet visible.
2. Exécuter :
```bash
curl -sL -d 'mission=duplicate' "$BASE/missions"
```
Le terminal affiche le nouvel état. Sous environ 2,5 secondes, le navigateur doit afficher 25 lignes, 24 ID uniques, une anomalie et 96 %.
3. Corriger :
```bash
curl -sL -d 'action=accept&reason=Doublon+confirme' "$BASE/missions/fix"
curl -sL "$BASE/journal"
```
Le navigateur doit retrouver 24 lignes et 100 %, et le journal doit contenir la décision.
4. Depuis le navigateur, lancer une autre mission et constater son état avec `curl -sL "$BASE/missions"`.
5. Tester une mise à vérifier (motif obligatoire) :
```bash
curl -sL -d 'action=review&reason=Source+a+verifier' "$BASE/missions/fix"
curl -sL -X POST "$BASE/reset"
```
La remise à zéro conserve l'historique.
6. Tester également les votes :
```bash
curl -sL -d 'id=1' "$BASE/votes"
curl -sL "$BASE/votes"
```
Recharger /archives.html pour vérifier le compteur commun.

## Vérification du défi

Le test HTTP automatisé vérifie des écrans en text/plain, leur largeur de 80 caractères visibles au maximum (hors séquences ANSI), leur lecture avec un délai de 10 secondes, les votes et une mutation curl visible dans l'API. Il ne valide pas à lui seul le comportement de chaque terminal Unicode, la latence du site public, les liens longs ou le rafraîchissement visuel dans le navigateur.

Selon le cahier d'équipe, l'accueil curl à la racine, les trois écrans minimum, l'interaction commune, l'accès sans compte et le maintien en ligne jusqu'au 11 décembre sont à contrôler avant le rendu. La fiche officielle et les modalités de dépôt priment sur ce guide. L'URL publique n'est pas encore confirmée.

## Bonus TUI original de Younais

Utiliser `STATE_DIR="$(mktemp -d)" dub run --compiler=ldc2 -- --tui` dans un terminal POSIX. Ce mode local est distinct du serveur HTTP et n'est pas le parcours de synchronisation curl. Les touches 1–8, les flèches, Entrée, c, v, +, r et q permettent de naviguer et interagir. Utiliser un répertoire d'état séparé pour éviter les écritures concurrentes.

## Parcours du musée V19 en texte

```bash
curl -sL "$BASE/rooms"
curl -sL "$BASE/rooms/body"
curl -sL "$BASE/gallery"
curl -sL "$BASE/gallery/13"
curl -sL "$BASE/nova"
curl -sL "$BASE/sports"
curl -sL "$BASE/sports/velo"
curl -sL "$BASE/sports/velo?events=spec,geometry,component"
curl -sL "$BASE/sports/chaussettes?events=spec,material,component"
```

Le terminal donne accès aux mêmes cinq collections et douze cartels 2045, aux données produit fournies et au calcul de profil D du Sport Lab. NOVA réagit à l'état partagé du laboratoire. Le profil Decathlon est calculé par requête : les interactions sont fournies explicitement au lieu d'être détectées par les événements du navigateur. Les simulations 3D, la voix, les animations, les outils de calcul et le comparateur graphique restent dans le navigateur. Le mode jury V19 autonome conserve son historique local ; seules les missions du laboratoire D et les votes partagent l'état serveur.

La page indépendante du laboratoire a été supprimée. Le registre de conservation intégré à Data Detective conserve les interactions web ↔ curl. Pour consulter toutes les fiches et les cartels en une commande : `curl -sL "$BASE/museum-data"`. Le catalogue de référence demeure distinct de la simulation active.
