#!/bin/zsh
# Construit « mINFO.app » (avec libmediainfo embarquée et extension Finder niveau 1), la signe et l'installe dans
# ~/Applications/Applications Personnelles.
# DEV=1 : édition de développement « mINFO Dev.app » (fr.stephan.minfo.dev, réglages remis à zéro), jamais installée.
set -euo pipefail
cd "$(dirname "$0")"

APP="mINFO.app"
BUNDLE_ID="fr.stephan.minfo"
EXT_ID="fr.stephan.minfo.findersync"

if [ -n "${DEV:-}" ]; then
  APP="mINFO Dev.app"
  BUNDLE_ID="fr.stephan.minfo.dev"
  EXT_ID="fr.stephan.minfo.dev.findersync"
  NO_INSTALL=1
  defaults delete "$BUNDLE_ID" 2>/dev/null || true
  rm -rf "$HOME/Library/Application Support/mINFO Dev"
fi

DEST="$HOME/Applications/Applications Personnelles"
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources" "$APP/Contents/Frameworks" "$APP/Contents/PlugIns/mINFOFinderSync.appex/Contents/MacOS"

# 1. Compilation de l'application principale
swift build -c release
BIN_DIR="$(swift build -c release --show-bin-path)"
cp "$BIN_DIR/mINFO" "$APP/Contents/MacOS/mINFO"
chmod +x "$APP/Contents/MacOS/mINFO"

if [ -f assets/AppIcon.icns ]; then
  cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"
fi
mkdir -p "$APP/Contents/Resources/fonts"
cp assets/fonts/* "$APP/Contents/Resources/fonts/"
cp Resources/Info.plist "$APP/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $BUNDLE_ID" "$APP/Contents/Info.plist"
if [ -n "${DEV:-}" ]; then
  /usr/libexec/PlistBuddy -c "Set :CFBundleName mINFO Dev" "$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleDisplayName mINFO Dev" "$APP/Contents/Info.plist"
  /usr/libexec/PlistBuddy -c "Set :CFBundleURLTypes:0:CFBundleURLSchemes:0 minfo-dev" "$APP/Contents/Info.plist"
fi

# 2. Embarquement de libmediainfo + libzen (autonome, zéro dépendance Homebrew au runtime)
MI_LIB="/opt/homebrew/opt/libmediainfo/lib/libmediainfo.0.dylib"
ZEN_LIB="/opt/homebrew/opt/libzen/lib/libzen.0.dylib"
if [ -f "$MI_LIB" ] && [ -f "$ZEN_LIB" ]; then
  cp "$MI_LIB" "$APP/Contents/Frameworks/libmediainfo.0.dylib"
  cp "$ZEN_LIB" "$APP/Contents/Frameworks/libzen.0.dylib"
  chmod 755 "$APP/Contents/Frameworks/libmediainfo.0.dylib" "$APP/Contents/Frameworks/libzen.0.dylib"
  install_name_tool -id "@rpath/libzen.0.dylib" "$APP/Contents/Frameworks/libzen.0.dylib"
  install_name_tool -id "@rpath/libmediainfo.0.dylib" "$APP/Contents/Frameworks/libmediainfo.0.dylib"
  install_name_tool -change "/opt/homebrew/opt/libzen/lib/libzen.0.dylib" "@loader_path/libzen.0.dylib" "$APP/Contents/Frameworks/libmediainfo.0.dylib"
fi

# 3. Compilation de l'extension Finder Sync (menu contextuel niveau 1)
APPEX="$APP/Contents/PlugIns/mINFOFinderSync.appex"
swiftc -O \
  -parse-as-library \
  -application-extension \
  -target arm64-apple-macosx14.0 \
  -framework Cocoa \
  -framework FinderSync \
  -Xlinker -e -Xlinker _NSExtensionMain \
  Extension/FinderSync.swift \
  -o "$APPEX/Contents/MacOS/mINFOFinderSync"
chmod +x "$APPEX/Contents/MacOS/mINFOFinderSync"
cp Extension/Info.plist "$APPEX/Contents/Info.plist"
/usr/libexec/PlistBuddy -c "Set :CFBundleIdentifier $EXT_ID" "$APPEX/Contents/Info.plist"

# 4. Signature Developer ID (dylibs -> appex sandboxée -> app principale avec SIGN_NO_DEEP=1)
SIGN_APP="/Volumes/OWC 6To/TAF/DEV/_TOOLS/sign_app.sh"
SIGN_BIN="/Volumes/OWC 6To/TAF/DEV/_TOOLS/sign_binary.sh"
if [ -x "$SIGN_APP" ]; then
  if [ -x "$SIGN_BIN" ]; then
    for dylib in "$APP/Contents/Frameworks"/*.dylib(N); do
      "$SIGN_BIN" "$dylib" "${BUNDLE_ID}.$(basename "$dylib" .dylib)"
    done
  fi
  SIGN_ENTITLEMENTS="Extension/mINFOFinderSync.entitlements" "$SIGN_APP" "$APPEX"
  SIGN_NO_DEEP=1 "$SIGN_APP" "$APP"
else
  codesign --force --deep -s - "$APP"
fi

# 5. Installation locale
if [ -z "${NO_INSTALL:-}" ]; then
  mkdir -p "$DEST"
  pkill -x mINFO 2>/dev/null || true
  rm -rf "$DEST/$APP"
  cp -R "$APP" "$DEST/$APP"
  # Enregistrement de l'extension auprès de pluginkit pour qu'elle apparaisse dans Réglages Système
  pluginkit -a "$DEST/$APP/Contents/PlugIns/mINFOFinderSync.appex" 2>/dev/null || true
  echo "Installée : $DEST/$APP"
fi

echo "OK : $APP"
