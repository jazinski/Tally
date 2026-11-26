#!/usr/bin/env bash
#
# generate-appcast.sh — sign the notarized zip and emit tally-appcast.xml.
#
# Requires: /tmp/bin/sign_update (from the Sparkle release tarball's bin/),
# or set SPARKLE_BIN. The EdDSA private key is portfolio-shared and read
# from Sashay's .signing/ (keys-in-files pattern — NOT the keychain).
#
set -euo pipefail
cd "$(dirname "$0")/.."

APP="Tally"
VERSION="$(grep '^VERSION=' build.sh | cut -d'"' -f2)"
# Sparkle compares sparkle:version against the installed app's CFBundleVersion
# (build number), not the marketing version — ship the build number here.
BUILD="$(grep 'CFBundleVersion' build.sh | grep -o '[0-9][0-9]*' | head -1)"
ZIP="build/$APP-$VERSION.zip"
SIGN_BIN="${SPARKLE_BIN:-/tmp/bin/sign_update}"
KEY_FILE="/Users/cjazinski/Sashay/.signing/sparkle-private-key"

if [[ -z "$BUILD" ]]; then
  echo "✗ could not extract CFBundleVersion from build.sh"
  exit 1
fi

if [[ ! -f "$ZIP" ]]; then
  echo "✗ $ZIP not found — run build.sh + notarize.sh first"
  exit 1
fi
if [[ ! -f "$KEY_FILE" ]]; then
  echo "✗ $KEY_FILE not found — the Sparkle EdDSA private key is required"
  exit 1
fi

echo "▸ Signing $ZIP with Sparkle EdDSA…"
SIG=$("$SIGN_BIN" "$ZIP" --ed-key-file "$KEY_FILE" 2>&1 | grep -o 'edSignature="[A-Za-z0-9+/=]*"' | sed 's/edSignature="//;s/"//')
LENGTH=$(stat -f%z "$ZIP")

if [[ -z "$SIG" ]]; then
  echo "✗ signing failed — check the Sparkle key file"
  exit 1
fi

echo "▸ Generating tally-appcast.xml…"
DATE=$(date -u +"%a, %d %b %Y %H:%M:%S +0000")
URL="https://sashay.dev/download/$APP-$VERSION.zip"

cat > tally-appcast.xml << XML
<?xml version="1.0" encoding="utf-8"?>
<rss version="2.0" xmlns:sparkle="http://www.andymatuschak.org/xml-namespaces/sparkle" xmlns:dc="http://purl.org/dc/elements/1.1/">
  <channel>
    <title>Tally Release Notes</title>
    <link>https://sashay.dev/tally-appcast.xml</link>
    <description>Most recent changes to Tally</description>
    <language>en</language>
    <item>
      <title>Version $VERSION</title>
      <link>https://sashay.dev/</link>
      <sparkle:version>$BUILD</sparkle:version>
      <sparkle:shortVersionString>$VERSION</sparkle:shortVersionString>
      <pubDate>$DATE</pubDate>
      <sparkle:minimumSystemVersion>13.0</sparkle:minimumSystemVersion>
      <enclosure
        url="$URL"
        sparkle:edSignature="$SIG"
        length="$LENGTH"
        type="application/octet-stream"/>
    </item>
  </channel>
</rss>
XML

echo "✓ tally-appcast.xml generated (v$VERSION build $BUILD, $LENGTH bytes, sig ${SIG:0:20}…)"
echo "→ Copy to the sashay.dev repo and push"
