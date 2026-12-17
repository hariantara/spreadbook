#!/bin/bash
# Writes the Sparkle update feed (appcast.xml) for one release, signed with the EdDSA key in your Keychain.
#
#   ./scripts/make-appcast.sh dist/Spreadbook-0.6.0.dmg notes.html
#       Upload dist/appcast.xml to the GitHub release together with the DMG. The app reads
#       https://github.com/hariantara/spreadbook/releases/latest/download/appcast.xml
#
#   ./scripts/make-appcast.sh some.dmg notes.html http://127.0.0.1:8765/ out.xml
#       Same, with another download location and output file (for testing an update locally).
#
# notes.html is a short HTML fragment shown in the update window ("What's new").
# The signing key was created with Sparkle's generate_keys. Keep a backup of it:
#   build/DerivedData/SourcePackages/artifacts/sparkle/Sparkle/bin/generate_keys -x spreadbook-sparkle-key.txt
set -euo pipefail

cd "$(dirname "$0")/.."
ROOT="$(pwd)"
DMG="$1"
NOTES="$2"
BASE_URL="${3:-}"
OUT="${4:-$ROOT/dist/appcast.xml}"

SIGN_UPDATE="${SIGN_UPDATE:-$(find "$ROOT/build/DerivedData/SourcePackages/artifacts" -path "*Sparkle/bin/sign_update" 2>/dev/null | head -1)}"
if [ -z "$SIGN_UPDATE" ]; then
  echo "sign_update not found. Run ./scripts/build-dmg.sh first (it downloads Sparkle)." >&2
  exit 1
fi

# Read the version from the app inside the DMG.
MOUNT="$(mktemp -d)"
hdiutil attach -nobrowse -readonly -mountpoint "$MOUNT" "$DMG" >/dev/null
PLIST="$MOUNT/Spreadbook.app/Contents/Info.plist"
VERSION=$(/usr/libexec/PlistBuddy -c "Print CFBundleShortVersionString" "$PLIST")
BUILD_NUMBER=$(/usr/libexec/PlistBuddy -c "Print CFBundleVersion" "$PLIST")
MIN_OS=$(/usr/libexec/PlistBuddy -c "Print LSMinimumSystemVersion" "$PLIST")
hdiutil detach "$MOUNT" >/dev/null
rmdir "$MOUNT"

if [ -z "$BASE_URL" ]; then
  BASE_URL="https://github.com/hariantara/spreadbook/releases/download/v$VERSION/"
fi
FILE="$(basename "$DMG")"
SIGNATURE="$("$SIGN_UPDATE" "$DMG")"   # sparkle:edSignature="…" length="…"
PUB_DATE="$(LC_ALL=C date -u "+%a, %d %b %Y %H:%M:%S +0000")"

mkdir -p "$(dirname "$OUT")"
cat > "$OUT" <<XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle">
  <channel>
    <title>Spreadbook</title>
    <item>
      <title>Version $VERSION</title>
      <pubDate>$PUB_DATE</pubDate>
      <sparkle:version>$BUILD_NUMBER</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <sparkle:minimumSystemVersion>$MIN_OS</sparkle:minimumSystemVersion>
      <description><![CDATA[
$(cat "$NOTES")
      ]]></description>
      <enclosure url="$BASE_URL$FILE" $SIGNATURE type="application/octet-stream"/>
    </item>
  </channel>
</rss>
XML
echo "Wrote $OUT for $VERSION (build $BUILD_NUMBER)"
