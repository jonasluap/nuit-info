# Sport Lab — Description Produit Caméléon (V5)

Le musée HUMANITY 2046 présente deux articles sportifs de 2026 et imagine leur évolution. La fiche commence neutre : photo, prix archivé, taille, description et bénéfices essentiels. Elle évolue automatiquement vers un espace Pro si des indices d'intérêt technique sont suffisants. Aucun formulaire de profil, bouton d'activation, compteur ni panneau Caméléon Live sur le site. NOVA annonce la transformation et, après trois secondes, un widget « Bienvenue sur la page Pro ! » confirme le changement. Le visiteur peut annuler la transition, fermer la notification ou revenir à la fiche simple ; ce refus vaut pour cette fiche durant la session.

## Lancer
Depuis la racine contenant `dub.json`, `dub run` (compilateur D, DUB et dépendances installés), puis `http://127.0.0.1:8080/sport-lab/index.html`. Avec Docker : `docker build -t humanity2046 .` puis `docker run --rm -p 8080:8080 humanity2046`.
Pour le test frontend indépendant : `py -m http.server 8000 --directory public --bind 127.0.0.1`, puis `http://127.0.0.1:8000/sport-lab/index.html?preview=1`. Le mode preview emploie le moteur JS local. Sur localhost, le moteur bascule sur JS si l'API D est inaccessible. En production, une API indisponible suspend la transformation. `?debug=1` journalise les décisions uniquement dans la console développeur, jamais dans l'interface publique.

## Démonstration du jury (sans formulaire)
1. Recharger la page, choisir le vélo. Regarder les photos, le prix ou sélectionner une taille : pas de points. Faire défiler rapidement : pas de points de lecture.
2. Test mixte : centrer « Caractéristiques détaillées » à l'écran par un scroll et ne pas bouger pendant au moins 6 secondes (+12). Ouvrir « Cadre et géométrie » (+20), « Transmission et freinage » (+20), puis « Définissez-moi : Cassette » (+10). Score 62, quatre signaux, catégories distinctes. Si d'autres rubriques ont déjà été lues, le seuil peut être atteint plus tôt.
3. Test rapide alternatif après rechargement : ouvrir les trois rubriques techniques précitées (+20 chacune). Le widget annonce une adaptation dans trois secondes, puis le thème devient sombre, le laboratoire Pro apparaît et le widget affiche « Bienvenue sur la page Pro ! ». Aucune validation manuelle nécessaire.
4. Cliquer sur « Comparer les articles » dans le widget de bienvenue. Choisir Shimano GRX ou Microshift Sword, voir les différences de transmission, cadre, poids et prix. Pour les chaussettes, choisir RS 500 hautes ou mi-hautes. Le comparateur de variantes officielles reste disponible. Tester le calcul théorique de transmission ou le coût par utilisation.
5. Tester le retour à la fiche simple (widget ou action dans le laboratoire). Le mode Pro ne doit pas revenir automatiquement pour la même fiche après refus. Un nouveau chargement remet les scores à zéro. Les événements sont séparés par produit.
6. Data Detective : cliquer sur le nombre de variantes disponibles, rejouer un doublon, comparer le résultat, saisir un motif puis accepter ou laisser à vérifier. Les décisions sont conservées localement ; les JSON d'origine restent inchangés.
7. NOVA : guide des tailles, erreurs, succès, inactivité 30 secondes, fréquence, silence, réduction et rappel. Si NOVA est coupée, l'annonce textuelle de transformation reste visible sans message automatique supplémentaire. Navigation clavier, lecture épurée, A+, lecture audio, animations réduites.

## Logique interne (README uniquement)
Le navigateur collecte les codes des interactions (pas de texte de recherche, pas d'identifiant ni de nom) et les transmet à `/api/chameleon/profile`. D est responsable des pondérations et de l'éligibilité. Le moteur JS de test reproduit ces règles. L'API est sans état, les événements sont conservés en mémoire par produit pendant la session. Une lecture passive est comptée si, après un scroll, une rubrique technique reste visible pendant au moins 6 s dans l'onglet actif. Une seule rubrique proche du centre est retenue par pause. Une ouverture remplace le poids de lecture si supérieur, jamais de cumul par clic répété. Les définitions ont un signal de curiosité technique unique, sans inférer un niveau de pratique.

| Zone | Ouverture / action | Lecture (6 s) |
|---|---:|---:|
| Caractéristiques | 20 | 12 |
| Géométrie ou matériaux | 20 | 15 |
| Transmission ou renforts | 20 | 15 |
| Variantes | 25 | 18 |
| Accessoires | 15 | 10 |
| Entretien | 15 | 10 |
| Recherche technique précise | 25 | 0 |
| Définition technique | 10 | 0 |
| Calcul avancé (règle réservée) | 30 | 0 |

Seuil : 60 points, au moins trois signaux distincts et deux catégories. Les poids sont des heuristiques UX, pas des probabilités scientifiquement validées ni une preuve que le visiteur est professionnel. Aucune clé API nécessaire. En production, le serveur D calcule la décision mais les événements transmis par le navigateur ne constituent pas une preuve d'expertise.

## Sources et limites
Deux JSON originaux Decathlon (prix et stocks archivés). Quatre alternatives issues des fiches officielles consultées le 3 décembre 2026, intégrées dans `similar.js` avec URL de source :
- [GRVL AF Shimano GRX](https://www.vanrysel.com/fr-FR/product/grvl-af_343001--c381m8766972)
- [GRVL AF Microshift Sword](https://www.vanrysel.com/fr-FR/product/grvl-af_344794--c156m8881766)
- [RS 500 hautes](https://www.decathlon.fr/p/chaussettes-de-sport-hautes-artengo-rs-500-marine-blanc-lot-de-3/_/R-p-2451)
- [RS 500 mi-hautes](https://www.decathlon.fr/p/chaussettes-de-sport-adulte-mi-hautes-artengo-rs-500-grises-chinees-lot-de-3/_/R-p-2392)
Les prix des vélos alternatifs sont des prix de vente conseillés et ne sont pas directement équivalents à des prix archivés promotionnels. Prix des chaussettes alternatives, stock et données non vérifiés : non fournis. Le poids du Microshift n'a pas de taille précisée dans la source retenue. Pas d'avis individuels ; seules les notes agrégées sont fournies. Simulations identifiées. Développement assisté par IA, aucun LLM en exécution.

## Tests et déploiement
`node public/sport-lab/test.mjs` : 52 assertions JS. Test de parcours Chromium avec HTML/CSS réels et données originales injectés, réponse API simulée : pause 6 s, ouvertures et définition, apparition automatique de l'annonce et du widget de bienvenue, changement d'article comparable, retour neutre. Navigation HTTP réelle bloquée par l'environnement de développement ; D/DUB non installés, donc `dub test` et le test HTTP sur le serveur D doivent être effectués par l'équipe. Ajouter le lien public et le dépôt au README collectif après déploiement.
