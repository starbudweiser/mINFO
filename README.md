# mINFO

Inspecteur technique moderne et lisible pour vos fichiers vidéo, audio et image sur macOS.

## About

Modern and readable technical inspector for video, audio, and image files on macOS.

- **Authors:** Starbudweiser & Gemini (Google)
- **License:** MIT License. © 2026 Starbudweiser.
- **Disclaimer:** Provided as is, without warranty.
- **Origin:** Inspired by MediaInfo, not affiliated with its authors. Part of the **DESKTOP MAC TOOLKIT**.
- Also accessible from the app menu (**About mINFO**).

## Fonctions principales

- **Trois vues adaptées au besoin** : Essentiel (pastilles clés et cartes par piste), Complet (propriétés étendues) et Brut (sortie texte MediaInfo).
- **Détection automatique** : signale les cadences variables (`VFR`) et les profils HDR (`HDR10`, `HLG`, `Dolby Vision`).
- **Comparaison côte à côte** : tableau A/B avec mise en évidence des différences et calcul de l'écart de poids.
- **Menu contextuel Finder (niveau 1)** : clic droit sur un fichier vidéo, audio ou image pris en charge → **Inspecter avec mINFO** (via l'extension Finder Sync incluse).
- **Export et copie** : résumé court, `.TXT`, `.JSON` et `.MD`.
- **Autonome** : embarque `libmediainfo` et utilise `ImageIO` pour les images, sans dépendance externe.
- **Confort de lecture** : police très lisible (Atkinson Hyperlegible Next), taille du texte de 100 à 150 %, taille de l'interface de 90 à 150 % (⌥ + / ⌥ − / ⌥ 0).
- **Quatre langues** : français, anglais, espagnol et italien.

## Documentation

- [Guide utilisateur (FR)](docs/GUIDE_UTILISATEUR.md)
- [User Guide (EN)](docs/USER_GUIDE_EN.md)
- [Fiche de présentation FR / EN (PDF)](docs/mINFO-presentation-FR-EN.pdf)
- [Guide complet FR / EN (PDF)](docs/mINFO-guide-FR-EN.pdf)

![mINFO](docs/screenshot.png)

## Compilation locale

```zsh
chmod +x build_app.sh release.sh
./build_app.sh
```

Pour l'édition de test isolée (`fr.stephan.minfo.dev`) :

```zsh
DEV=1 ./build_app.sh
```

## Support / Soutenir

[Soutenir le projet sur GitHub Sponsors](https://github.com/sponsors/starbudweiser)
