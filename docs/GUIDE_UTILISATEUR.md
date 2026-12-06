# mINFO — Guide utilisateur

**mINFO** est un inspecteur technique macOS natif pour les fichiers vidéo, audio et image. Il lit les pistes, codecs, cadences, espaces couleur et métadonnées sans jamais modifier les fichiers d'origine.

![Aperçu de mINFO](screenshot.png)

## 1. Installation et ouverture

1. Glissez `mINFO.app` dans votre dossier Applications.
2. Ouvrez un ou plusieurs fichiers de l'une des façons suivantes :
   - **Glisser-déposer** de fichiers ou d'un dossier complet dans la fenêtre ou sur l'icône du Dock.
   - **Menu contextuel du Finder (niveau 1)** : clic droit sur un fichier pris en charge → **Inspecter avec mINFO**.
   - **Menu Fichier → Ouvrir…** (`⌘O`) ou le bouton **Ouvrir des fichiers…**.

Fermer la fenêtre principale quitte directement l'application.

## 2. Activer l'extension Finder (clic droit niveau 1)

Lors du premier lancement, si l'extension Finder est désactivée, un bandeau apparaît sous la zone de dépôt avec un bouton **Activer l'extension**.

Vous pouvez aussi vérifier son état à tout moment dans **Réglages (`⌘,`) → Intégration Finder** :
- Pastille **✓ Active** : l'entrée **Inspecter avec mINFO** apparaît au premier niveau du menu clic droit dans le Finder pour tous les formats vidéo, audio et image pris en charge.
- Pastille **Désactivée** : cliquez sur **Activer l'extension** pour l'enregistrer ou ouvrir directement le panneau Extensions de macOS.

## 3. Les trois vues

Dans la barre supérieure, basculez entre trois niveaux de lecture :
- **Essentiel** : en-tête à pastilles (conteneur, définition, cadence, couleur, durée, taille), alerte automatique et cartes regroupées par piste (Vidéo, Audio, Général, Sous-titres & Chapitres).
- **Complet** : ajoute les champs techniques étendus (profil, matrice/transfert, balayage, taille de flux, date d'encodage, DPI, appareil photo).
- **Brut** : sortie texte complète au format MediaInfo, sélectionnable et copiable.

### Détection automatique
- **VFR (cadence variable)** : mINFO affiche un badge `VFR` dans la barre latérale et un avertissement dans l'en-tête pour repérer les rushs qui risquent de désynchroniser un montage.
- **HDR** : signale les profils HDR10, HLG ou Dolby Vision.

## 4. Comparaison côte à côte (A/B)

Lorsque deux fichiers ou plus sont ouverts, cliquez sur **Comparer** dans la barre supérieure :
- Le tableau compare les propriétés clés (conteneur, taille avec pourcentage d'écart, codec vidéo, définition, cadence, chrominance, espace couleur, débit global, audio).
- Les différences sont mises en avant en texte pêche ; un gain de taille apparaît en menthe.
- **Afficher les différences seules** filtre les lignes identiques.
- **Inverser A ↔ B** permute la référence et la cible.
- **Copier le tableau** copie la comparaison au format Markdown.

## 5. Copie et export

- **Copier le résumé (`⌘C`)** : copie une synthèse courte sur 2 à 4 lignes, prête à coller dans un message ou un mail.
- **Exporter… (`⌘E`)** : ouvre la feuille d'export avec aperçu en direct et 4 formats :
  - **Résumé** (`.TXT` court)
  - **Texte** (`.TXT` complet)
  - **JSON** (`.JSON` structuré)
  - **Markdown** (`.MD` en tableaux)

## 6. Réglages (`⌘,`)

- **Apparence** : Sombre, Clair (sable) ou Auto (suit macOS), et vue par défaut à l'ouverture.
- **Analyse & alertes** : activation du signalement VFR et choix entre unités décimales macOS (Go / Mo) ou binaires (Gio / Mio).
- **Intégration Finder** : état en direct de l'extension et bouton d'activation.
- **Mises à jour** : vérification quotidienne sur les releases GitHub signées Developer ID, installation automatique optionnelle et recherche manuelle.

## 7. Formats pris en charge

- **Vidéo** : `.MOV`, `.MP4`, `.M4V`, `.MKV`, `.WEBM`, `.MXF`, `.AVI`, `.TS`, `.M2TS`, `.MPG`, `.R3D`, `.BRAW`…
- **Audio** : `.WAV`, `.FLAC`, `.MP3`, `.AAC`, `.M4A`, `.AIFF`, `.OGG`, `.OPUS`, `.AC3`, `.EAC3`, `.DTS`…
- **Image** : `.PNG`, `.JPG`, `.HEIC`, `.WEBP`, `.TIFF`, `.EXR`, `.DNG`, `.CR2`, `.CR3`, `.NEF`, `.ARW`, `.AVIF`, `.PSD`…
