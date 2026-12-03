# HUMANITY 2046 — version jury

## Lancement
Depuis la racine du dépôt, `py -m http.server 8000` (Windows) ou `python3 -m http.server 8000`. Ouvrir `http://localhost:8000/public/future-2045.html`. Ne pas ouvrir les HTML directement depuis le système de fichiers.

## Data Detective (BGH)
Sujet officiel : https://www.nuitdelinfo.com/defis/01a22d88-5efb-7525-a26f-c1dae37cd544

Le résultat contrôlé est le compteur « Objets de 2045 au catalogue » de la galerie. Il compte les notices `type === 'futur' && year === 2045` du registre de travail. Le catalogue original contient 12 notices de ce type, parmi 24 archives. Le lien sous ce résultat mène au panneau Mode jury de Data Detective. Le panneau présente la règle, le JSON original et les lignes réellement comptées. Il permet de rejouer un doublon (13 → 12), une absence (11 → 12) ou une date incohérente (11 → 12). Les nombres sont calculés par le moteur, pas préenregistrés. L'estimation ne modifie pas les données. Un motif non vide est nécessaire pour accepter ou laisser à vérifier. Le choix, la date, le motif, le résultat initial, l'estimation et le résultat conservé sont enregistrés localement et exportables. Le compteur de la galerie reflète ce registre de contrôle sur la même origine. Le catalogue source n'est jamais réécrit.

La démonstration autonome utilise une copie indépendante et ne prend aucune décision à la place du visiteur dans le Mode jury. Les projections de 2045 sont fictives ; la concordance au catalogue n'est pas une validation historique externe.

## Mascotte (CESI Arras)
Sujet officiel : https://www.nuitdelinfo.com/defis/01a21535-bf5f-7f01-a633-6e0c4f96e38a

NOVA intervient à l'arrivée, lors de la détection d'un écart, pendant la comparaison des preuves, lors d'une restauration et après une décision humaine. Son aide explique le résultat et les corrections. Les réglages de voix, visibilité, réduction et fréquence sont conservés dans `humanity.nova.v8` sur les deux pages. Les boutons natifs et les champs étiquetés sont utilisables au clavier. Le texte accompagne la voix facultative. Les styles respectent `prefers-reduced-motion` ; la visite démarre en pause si cette préférence est active. Réduire les animations n'interdit pas de reprendre volontairement une visite.

## Parcours jury conseillé (1–2 minutes)
1. Depuis la galerie, repérer le compteur et suivre « Vérifier ce résultat avec Data Detective ».
2. Rejouer le doublon, montrer 13 contre 12, ouvrir les données sources.
3. Choisir « Laisser à vérifier », saisir un motif et constater que 13 reste affiché.
4. Rejouer puis accepter avec motif ; constater 12, ouvrir le registre et recharger.
5. Retourner à la galerie ; le compteur est 12. Régler NOVA sur discrète, réduire ou désactiver, changer de page et vérifier la préférence.
6. Reprendre le parcours autonome pour voir les douze inventions.

## Tests et limites
`node --test tests/*.test.js` : 45 vérifications historiques + 5 nouveaux tests du mode jury. Chromium : tests du panneau, du choix et du partage de réglages effectués sur HTML avec ressources embarquées et stockage simulé ; navigation HTTP bloquée dans l'environnement de test. Vérifier le lancement HTTP, le localStorage réel, le rendu et le clavier dans le navigateur final. Les décisions sont propres au navigateur/origine, pas synchronisées avec le serveur D. Les pages des coéquipiers, l'intégration nationale complète et le déploiement ne sont pas inclus. L'évaluation du jury reste indépendante.
