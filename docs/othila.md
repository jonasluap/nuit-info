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

1. Ouvrir `/shared-detective.html` et garder l'onglet visible.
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

## Bonus : interface TUI interactive (POSIX)

Le TUI est complémentaire au défi curl : il ne remplace pas l'accueil HTTP. Démarrer le serveur D puis, dans un autre terminal :

```bash
dub run --compiler=ldc2 -- --tui
# Ou, depuis le binaire compilé :
./nuit-info --tui
# Serveur distant (remplacer par l'URL réelle) :
HUMANITY_URL=https://votre-site.example ./nuit-info --tui
```

Touches 1–8 / gauche-droite : pages ; haut-bas : sélection ; 7 puis Entrée : mission ; n : anomalie suivante ; c/v : corriger/mettre à vérifier, saisir une justification ; 6 puis + : vote ; r : réinitialiser la simulation commune ; q ou Ctrl+C : quitter. Les décisions, missions et votes sont transmis à l'API D, avec vérification de révision pour les corrections. Le journal est visible via /journal et le navigateur. Les mutations ne sont pas disponibles si le serveur est hors ligne. Le TUI s'actualise environ toutes les deux secondes, hors saisie d'un motif. Aucun deuxième processus ne doit écrire directement dans STATE_DIR.
