# Installation, tests et déploiement — Humanity 2046

## 1. Installation locale (Linux)

Installer un compilateur D (LDC), DUB et les bibliothèques de développement OpenSSL/zlib. Git, curl, Python 3 et Node.js sont nécessaires pour récupérer et tester le projet. Docker est une alternative pour construire et exécuter le serveur.

Depuis la racine du dépôt, sur la branche intégrée :
```bash
git switch feature/jonas
git pull --ff-only origin feature/jonas
dub run --compiler=ldc2
```
L'application écoute par défaut sur localhost:8080. Ne pas lancer deux serveurs sur le même port.

| Page | Usage |
|---|---|
| / | Musée virtuel ou accueil terminal |
| /museum-world.html?renderer=software | Musée virtuel en rendu logiciel |
| /museum-plan.html | Plan et chronologie |
| /future-2045.html | Galerie 3D autonome |
| /data-detective.html | Cabinet des futurs V19 et mode jury local |
| /shared-detective.html | Atelier D partagé avec curl |
| /archives.html | Catalogue et votes |
| /api/health | Vérification HTTP |

## 2. Tests locaux

Utiliser un répertoire d'état de test distinct pour ne pas modifier le journal du jury. Dans un premier terminal :
```bash
STATE_DIR="$(mktemp -d)" dub run --compiler=ldc2
```
Dans un second :
```bash
ldc2 -unittest -main -Isource source/models/invention.d source/services/invention_service.d source/services/anomaly_service.d -of=/tmp/humanity-tests
/tmp/humanity-tests
node --test tests/*.test.js
node --experimental-default-type=module public/sport-lab/test.mjs
python3 tests/smoke.py
```
Le script HTTP nécessite un serveur démarré ; il écrit des votes et des décisions. TEST_URL permet de changer l'adresse.

### Résultats automatisés constatés

[GitHub Actions, exécution 47205520090](https://github.com/jonasluap/nuit-info/actions/runs/47205520090) — commit `732f0f2`, succès le 3 décembre 2026.

| Étape | Résultat |
|---|---|
| Tests JS de Donya (moteur et autonomie) | Réussi |
| Construction de l'image Docker / compilation D | Réussi |
| Tests unitaires D (sélection et anomalies) | Réussi |
| Tests HTTP (catalogue V11, erreurs, missions, votes, journal, terminal) | Réussi |

Ces tests ne couvrent pas intégralement l'interface visuelle, le microphone, la lecture audio, les redémarrages en production ni la sécurité d'un service exposé publiquement.

## 3. Construction Docker

```bash
docker build -t humanity2046 .
docker volume create humanity-state
docker run -d --name humanity2046 \
  --restart unless-stopped \
  -p 8080:8080 \
  -v humanity-state:/app/data/runtime \
  humanity2046
curl -fsS http://localhost:8080/api/health
docker logs humanity2046
```

Le Dockerfile construit avec Ubuntu 26.04, LDC et DUB en mode release, puis démarre l'exécutable en utilisateur non-root (UID/GID 10001). Le volume persistant conserve les votes et décisions. Ne pas supprimer le volume lors d'une mise à jour. Pour arrêter le conteneur : `docker stop humanity2046`. Pour remplacer l'image, supprimer le conteneur arrêté, reconstruire et relancer avec le même volume.

## 4. Configuration d'hébergement

| Variable | Valeur locale par défaut | En production |
|---|---|---|
| PORT | 8080 | Port fourni par l'hébergeur |
| BIND_ADDRESS | Boucle locale IPv4 et IPv6 | 0.0.0.0 |
| STATE_DIR | data/runtime | Répertoire persistant accessible en écriture |

Utiliser un hébergeur capable d'exécuter un conteneur ou un processus D. GitHub Pages seul ne peut pas exécuter le serveur D. Configurer une seule instance et un volume persistant, les permissions UID/GID 10001 dans Docker, un reverse proxy HTTPS, le bon Host et X-Forwarded-Proto, ainsi qu'une limite de requêtes adaptée si disponible. Désactiver la mise en tampon du proxy pour /scan/live si nécessaire. L'application n'inclut ni authentification ni protection anti-spam ; ne pas exposer de secrets ni de données personnelles.

Sauvegarder le répertoire d'état avant une mise à jour. Sur un serveur de démonstration public, éviter de lancer les tests d'écriture sur l'état réel.

## 5. Checklist avant rendu

- [ ] Intégrer le front-end final et le défi Decathlon.
- [ ] Fusionner dans main après résolution des conflits et vérifier la CI.
- [ ] Déployer la version finale, relever son URL HTTPS réelle.
- [ ] Vérifier /api/health et l'accueil navigateur depuis un autre réseau.
- [ ] Tester curl à la racine, plusieurs écrans et le scénario de mutation commun.
- [ ] Tester galerie 3D, fallback, navigation clavier et préférences NOVA.
- [ ] Vérifier le journal et les votes après un redémarrage contrôlé.
- [ ] Vérifier les délais, la largeur du terminal, les sources et l'étiquetage des fictions.
- [ ] Renseigner les liens et déposer les livrables selon les fiches officielles.
- [ ] Maintenir le site accessible jusqu'à la date exigée (11 décembre selon le cahier d'équipe).

État au 3 décembre 2026 : la CI du code intégré est verte ; l'URL publique, la fusion finale et la validation externe ne sont pas établies dans le dépôt consulté.

Voir [intégration finale V19](integration-finale.md) pour les nouveaux parcours jury, les distinctions d'état et le TUI original.

Le Sport Lab est accessible sur `/sport-lab/index.html`. Tester les deux fiches, trois interactions techniques distinctes, la transition et le retour à la fiche neutre sur le site hébergé. Le serveur D doit répondre à `POST /api/chameleon/profile` ; ne pas utiliser `?preview=1` pour la validation de cette API.
