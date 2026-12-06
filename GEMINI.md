# mINFO — Consignes de développement

- **Interface** : suivre le design system Socle (`/Volumes/SKYRIM/TOOLS/DESIGN/Socle`), variante **Flat Round · rayon 12 · palette pastel**.
- **Mode clair (sable)** : couleur d'accent obligatoire **orange sable** (`#e78a4e`, texte sur accent `#1c180e`, texte accent `#a8501c`).
- **Mode sombre** : aucun fond teinté brunâtre/jaunâtre sur les lignes (y compris en comparaison : fond neutre `rgba(255,255,255,.035)` et texte pastel seul).
- **Sélection & pastilles** : zéro contour / bordure colorée sur une pastille ou tuile sélectionnée — aplat plein uniquement.
- **Équilibre & centrage** : jamais de ligne orpheline (ex. 3 + 1) — utiliser une grille symétrique (ex. 2 × 2) centrée.
- **Barre de titre** : compacte (36 px), une seule ligne alignée sur l'axe des boutons de fenêtre.
- **Maquettes HTML** : toujours rendues statiquement en HTML + pilotables en CSS pur, et ouvertes dans le **navigateur intégré** via un serveur local `http://127.0.0.1:<port>/...` (jamais seulement un lien `file://` qui s'ouvre dans l'éditeur de code).
