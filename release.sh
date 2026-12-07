#!/bin/zsh
# Construit, notarise et prépare l'archive de release GitHub pour mINFO.
set -euo pipefail
cd "$(dirname "$0")"

NO_INSTALL=1 ./build_app.sh

VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Resources/Info.plist)"
mkdir -p dist
ZIP="dist/mINFO-${VERSION}.zip"
rm -f "$ZIP"

NOTARIZE="/Volumes/OWC 6To/TAF/DEV/_TOOLS/notarize_app.sh"
if [ -x "$NOTARIZE" ]; then
  "$NOTARIZE" "mINFO.app"
  # L'archive publiée contient la copie agrafée, pas la compilation locale.
  rm -rf "mINFO.app" && ditto "$(dirname "$NOTARIZE")/notarized/mINFO.app" "mINFO.app"
fi

ditto -c -k --sequesterRsrc --keepParent "mINFO.app" "$ZIP"
echo "Archive prête : $ZIP"
