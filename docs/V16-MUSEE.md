# V16 — Musée complet : organisation des collections

Démarrage depuis la racine : `py -m http.server 8000`.
Entrée de cette partie : http://localhost:8000/public/museum-plan.html

- Plan interactif : six salles, 12 pièces (identifiants 13–24 inchangés).
- Visite guidée 3D : `public/future-2045.html?tour=thematic` parcourt automatiquement les salles. Les liens `?room=body`, `communication`, `mobility`, `habitat`, `culture`, `ocean` limitent le parcours à une salle.
- Exposition permanente : chronologie des 24 archives de 2006 à 2046 ; huit notices historiques avec les sources du catalogue préexistant, projections clairement indiquées comme fictives.
- Exposition éphémère fictive « Les objets disparus » : `public/future-2045.html?room=insolite` ; quatre pièces issues de la collection, sans dupliquer les données.
- Même NOVA, mêmes préférences locales. Le hall présente automatiquement les salles et archives ; pause disponible et préférence de mouvement réduit prise en compte.
- Data Detective et atelier jury V15 conservés. Seul un lien vers le plan est ajouté à leur HTML.
- La galerie V15 par défaut reste accessible ; seules la navigation et la sélection de parcours sont étendues.
- Le catalogue reste inchangé. Les liens de provenance historiques existants ne sont pas un nouvel audit documentaire. Pas de nouvelle archive historique inventée.
- Aucun `index.html` ajouté afin de ne pas écraser la page d'accueil de l'équipe. Manal peut ajouter un lien vers `museum-plan.html` dans son menu. Le backend D, le terminal et Décathlon ne sont pas intégrés par ce ZIP.

## Tests
`node --test tests/*.test.js` depuis la racine si Node.js est installé.
Les scénarios de démonstration sont fictifs, non médicaux et exécutés localement.
