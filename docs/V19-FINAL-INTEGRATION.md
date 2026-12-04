# HUMANITY 2046 — V19 : version individuelle finale

## Lancer le musée sur Windows

Depuis la racine `nuit-info`, arrêter l'ancien serveur (Ctrl+C), puis lancer :

```powershell
py nova_server.py
```

Ouvrir http://localhost:8000/public/museum-world.html?renderer=software puis Ctrl+F5. La voix locale Windows utilise exactement le pont V18.7 (inchangé). Ne pas le publier sur Internet : la synthèse navigateur est le mode prévu pour le déploiement public. Le navigateur peut demander une interaction pour la lecture vocale. Les sous-titres demeurent disponibles.

## Organisation et liens stables

| Espace | Pièces | Adresse relative à `public/` |
|---|---|---|
| Hall | Accueil | museum-world.html |
| 01 Corps augmenté | Aether Heart, MirrorCare | museum-world.html?room=body |
| 02 Communication & IA | NOVA Prime, Lingua Lens | museum-world.html?room=communication |
| 03 Mobilité & habitat | SkyDrive One, Habitat One | museum-world.html?room=mobility |
| 04 Culture & environnement | Memory Seed, Ocean Keeper | museum-world.html?room=culture |
| Exposition temporaire | Halo Ring, HoloCards, NutriCaps, ThermoWeave | museum-world.html?room=insolite |

Chaque objet apparaît physiquement une seule fois. L'ancien identifiant de salle `habitat` est redirigé vers `mobility`, `ocean` vers `culture`. Les ID des 12 inventions restent 13–24. Les 24 archives de 2006 à 2046 sont conservées. Toutes les inventions de 2045 sont des projections fictives et les incidents sont simulés sur des copies locales.

## Pour Manal et l'équipe

Depuis une page située dans `public/` :

```html
<a href="museum-world.html">Visite virtuelle 3D</a>
<a href="museum-plan.html">Plan et chronologie</a>
<a href="future-2045.html">Galerie immersive</a>
<a href="data-detective.html">Data Detective</a>
<a href="data-detective.html#jury-panel">Atelier du jury</a>
```

Exemple de lien ciblé : `data-detective.html?exhibit=15` ouvre l'enquête SkyDrive One. Le catalogue commun est `data/inventions.json`, l'organisation des salles `public/js/museum-rooms.js`, et la liste des simulations `public/js/future-catalog.js`. Aucun fichier `index.html` n'est imposé : la page d'accueil de Manal est préservée. Aucun backend D ou terminal d'un coéquipier n'est inclus ; le branchement des API et le déploiement restent collectifs. Les réparations sont locales et ne changent pas le catalogue original.

## Vérification avant le push

- Faire un tour automatique et ouvrir les salles 03, 04 et EX.
- Vérifier que la voix Windows fonctionne comme en V18.7.
- Tester un cas du mode jury (acceptation ou report, avec justification).
- Vérifier les liens galerie / musée / Data Detective.
- Si Node.js est installé : `node --test tests/*.test.js`.
- Contrôler `git status` et la branche `feature/donya`. Ajouter les nouveaux fichiers et notamment `nova_server.py`, puis commit et push sur cette branche. Ne pas écraser les fichiers des coéquipiers ni forcer un push sur main. Avant fusion, vérifier que les historiques ont un ancêtre commun.

Tests de livraison : 39 sous-tests Node réussis ; syntaxe JavaScript et Python vérifiée ; contrôles Chromium avec ressources embarquées (salles fusionnées, plan, liens contextuels, catalogue). Le test HTTP réel est bloqué dans l'environnement de création ; le son Windows et le parcours complet sur le PC final doivent être confirmés. Le moteur de voix V18.7 est conservé octet pour octet. Les optimisations du rendu logiciel sont conservées, les décors des deux salles fusionnées combinent les motifs préexistants.
