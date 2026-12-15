#!/bin/bash
# Builds Spreadbook.app (Universal: Apple Silicon + Intel) and packages it as a .dmg.
#
#   ./scripts/build-dmg.sh
#       Ad-hoc signed. Your friend must allow it once in System Settings → Privacy & Security → "Open Anyway".
#
#   SIGN_IDENTITY="Developer ID Application: Your Name (TEAMID)" NOTARY_PROFILE=spreadbook ./scripts/build-dmg.sh
#       Signed + notarized: opens normally on any Mac with no warnings.
#       Create the notary profile once with:
#       xcrun notarytool store-credentials spreadbook --apple-id you@example.com --team-id TEAMID
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
APP_NAME="Spreadbook"
BUILD="$ROOT/build"
DIST="$ROOT/dist"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"

echo "==> Generating app icon"
ICONSET="$ROOT/Sources/Assets.xcassets/AppIcon.appiconset"
mkdir -p "$ICONSET"
cat > "$ROOT/Sources/Assets.xcassets/Contents.json" <<'JSON'
{ "info" : { "author" : "xcode", "version" : 1 } }
JSON
mkdir -p "$BUILD"
swift "$ROOT/scripts/make-icon.swift" "$BUILD/icon-1024.png" >/dev/null
IMAGES=""
for s in 16 32 128 256 512; do
  for scale in 1 2; do
    px=$((s * scale))
    suffix=""; if [ "$scale" = 2 ]; then suffix="@2x"; fi
    name="icon_${s}x${s}${suffix}.png"
    sips -z $px $px "$BUILD/icon-1024.png" --out "$ICONSET/$name" >/dev/null
    IMAGES="$IMAGES{\"idiom\":\"mac\",\"size\":\"${s}x${s}\",\"scale\":\"${scale}x\",\"filename\":\"$name\"},"
  done
done
echo "{\"images\":[${IMAGES%,}],\"info\":{\"author\":\"xcode\",\"version\":1}}" > "$ICONSET/Contents.json"

echo "==> Generating Xcode project"
xcodegen generate --quiet

echo "==> Building (Release, Universal)"
EXTRA_FLAGS=()
if [ "$SIGN_IDENTITY" != "-" ]; then
  EXTRA_FLAGS+=(OTHER_CODE_SIGN_FLAGS="--timestamp")
fi
xcodebuild \
  -project "$APP_NAME.xcodeproj" \
  -scheme "$APP_NAME" \
  -configuration Release \
  -derivedDataPath "$BUILD/DerivedData" \
  ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO \
  CODE_SIGN_IDENTITY="$SIGN_IDENTITY" \
  CODE_SIGN_STYLE=Manual \
  ENABLE_HARDENED_RUNTIME=YES \
  ${EXTRA_FLAGS[@]+"${EXTRA_FLAGS[@]}"} \
  -quiet build

APP="$BUILD/DerivedData/Build/Products/Release/$APP_NAME.app"
codesign --verify --deep --strict "$APP"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$APP/Contents/Info.plist")

echo "==> Creating DMG"
mkdir -p "$DIST"
STAGE="$BUILD/dmg-stage"
rm -rf "$STAGE"; mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"
DMG="$DIST/$APP_NAME-$VERSION.dmg"
rm -f "$DMG"
hdiutil create -volname "$APP_NAME" -srcfolder "$STAGE" -ov -format UDZO "$DMG" >/dev/null

if [ "$SIGN_IDENTITY" != "-" ]; then
  echo "==> Signing DMG"
  codesign --sign "$SIGN_IDENTITY" --timestamp "$DMG"
  if [ -n "${NOTARY_PROFILE:-}" ]; then
    echo "==> Notarizing (this can take a few minutes)"
    xcrun notarytool submit "$DMG" --keychain-profile "$NOTARY_PROFILE" --wait
    xcrun stapler staple "$DMG"
  fi
fi

echo ""
echo "Done: $DMG"
