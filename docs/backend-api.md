# Contrat API — Humanity 2046

Base locale : http://localhost:8080. JSON UTF-8, les erreurs API renvoient `{"error":"..."}`. Les POST acceptent les formulaires URL-encodés (recommandés) ou JSON. 

| Méthode | Route | Entrées / résultat |
|---|---|---|
| GET | /api/health | status |
| GET | /api/inventions | q, category, year, type (historique/futur), sort (asc/desc) |
| GET | /api/inventions/:id | objet invention ; 404 si absent |
| GET | /api/categories | tableau {name,count} |
| GET | /api/stats | raw,total,unique,errors,score,historical,future,categories,anomalies |
| GET | /api/anomalies | scenario=duplicate/date/source/type/none ; rows,stats,issues (key,i,kind,msg,proposedRows,proposedStats) |
| POST | /api/corrections | scenario, key, decision=accept/review, reason ; snapshot corrigé ou conservé + decision |
| GET | /api/history | tableau des décisions persistantes |
| GET | /api/votes | objet id → nombre de votes |
| POST | /api/votes | id ; {id,votes}, HTTP 201 |
| GET | /data/inventions.json | compatibilité, catalogue original |

Exemples :
```bash
curl -s 'http://localhost:8080/api/inventions?category=Espace'
curl -s -d 'scenario=duplicate' http://localhost:8080/api/simulation
# Remplacer la clé par celle renvoyée dans issues (12:duplicate pour le corpus initial).
curl -s -d 'scenario=duplicate&key=12:duplicate&decision=accept&reason=Identifiant%20duplique' http://localhost:8080/api/corrections
curl -s http://localhost:8080/api/history
curl -s -d 'id=1' http://localhost:8080/votes
curl -s http://localhost:8080/votes
```

La simulation partagée est persistée dans data/runtime/simulation.json. POST /api/simulation (scenario=duplicate/date/source/type/none) active ou réinitialise la mission. GET /api/anomalies sans scénario retourne l'état courant, active, revision et history ; avec scénario, aperçu sans mutation. POST /api/corrections agit sur la mission active ; revision (facultative) protège contre une décision obsolète. Le catalogue original reste intact. Le cas type peut produire deux anomalies (classification et source). 

Terminal : GET /, /inventions, /timeline, /categories, /stats, /votes ; POST /votes avec id. Le navigateur a accès à /archives.html, avec filtres et votes synchronisés. Si public/index.html existe, il devient l'accueil web.

Déploiement : configurer PORT, BIND_ADDRESS=0.0.0.0 et STATE_DIR, volume persistant ; une seule instance. Hébergement public et HTTPS à configurer ; conserver en ligne jusqu'au 11 décembre 2026. Vérifier depuis un réseau externe. Ne pas saisir de données personnelles dans les motifs publics.

L'interface Data Detective appelle désormais les API D pour toutes les missions, les propositions et les décisions. Le journal est chargé du serveur à chaque ouverture ; la simulation active est conservée au rechargement. NOVA et la cartographie conservent leurs événements JavaScript.

Terminal ANSI : /archives, /archives/:id, /missions, /journal, /scan, /scan/live ; POST /missions (mission), /missions/fix (action, reason, key facultative), /reset. Le navigateur se synchronise toutes les 2,5 secondes lorsqu'il est visible.

## Intégration Donya V11
Le catalogue passe à 24 archives. Les pages /future-2045.html et /data-detective.html chargent la référence via /api/inventions et affichent l'état du laboratoire D. Le moteur avancé JS et les incidents autonomes restent locaux (import, annulation et restauration), sans écrire dans l'état collectif. /shared-detective.html conserve les quatre missions D synchronisées avec curl. Un changement du catalogue réinitialise la simulation active mais conserve le journal et les votes. L'accueil sans index est la galerie 2045.
