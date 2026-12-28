#!/bin/bash
# Builds the Mac app for Intel and Apple silicon, signs it with the Developer ID, has Apple notarize it and zips it:
# scripts/release-mac.sh [out folder]. Same recipe as flamingo/scripts/release-mac.sh. It doesn't publish anything.
# Needs the Developer ID in ~/.appstoreconnect/devid and `asc` signed in.
set -euo pipefail
cd "$(dirname "$0")/../ios"
ID_DIR=${ID_DIR:-$HOME/.appstoreconnect/devid}; OUT=$(mkdir -p "${1:-build/release}" && cd "${1:-build/release}" && pwd)
export DEVELOPER_DIR=${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}
WORK=$(mktemp -d); KC="$WORK/sign.keychain-db"; KP=$(uuidgen)
BEFORE=$(security list-keychains -d user | tr -d '" ')
cleanup() { security list-keychains -d user -s $BEFORE; security delete-keychain "$KC" 2>/dev/null || true; rm -rf "${WORK:?}"; }
trap cleanup EXIT

# On macOS 13 a new keychain sometimes can't find Apple's chain, so each is tried on a small file first.
keys() {
  security list-keychains -d user -s $BEFORE; security delete-keychain "$KC" 2>/dev/null || true
  KC="$WORK/sign$(uuidgen).keychain-db"
  security create-keychain -p "$KP" "$KC"; security unlock-keychain -p "$KP" "$KC"; security set-keychain-settings "$KC"
  security import "$ID_DIR/devid.p12" -k "$KC" -P "$(cat "$ID_DIR/devid.p12.pass")" -T /usr/bin/codesign > /dev/null
  [ -f "$ID_DIR/g2.cer" ] && security import "$ID_DIR/g2.cer" -k "$KC" > /dev/null 2>&1 || true
  security set-key-partition-list -S apple-tool:,apple: -s -k "$KP" "$KC" > /dev/null
  security list-keychains -d user -s "$KC" $BEFORE
  WHO=$(security find-identity -v -p codesigning "$KC" | awk '/Developer ID Application/ {print $2; exit}')
  [ -n "$WHO" ] || { echo "no Developer ID found in $ID_DIR"; exit 1; }
  cp /bin/ls "$WORK/try"; codesign --force -s "$WHO" "$WORK/try" 2> /dev/null && echo "keychain ready"
}
for n in 1 2 3 4 5 6 7 8 9 10; do keys && break; [ $n = 10 ] && { echo "codesign can't use the certificate"; exit 1; }; sleep 15; done

echo "1. build"
"${XCODEGEN:-$HOME/.local/share/xcodegen/bin/xcodegen}" > /dev/null
xcodebuild build -quiet -scheme BestChoice -configuration Release -destination "generic/platform=macOS,variant=Mac Catalyst" \
  -derivedDataPath "$WORK/dd" ARCHS="arm64 x86_64" ONLY_ACTIVE_ARCH=NO COMPILER_INDEX_STORE_ENABLE=NO \
  CODE_SIGN_IDENTITY=- CODE_SIGN_STYLE=Manual DEVELOPMENT_TEAM= PROVISIONING_PROFILE_SPECIFIER= > "$WORK/build.log" 2>&1 &
X=$!; held=0
# Xcode can sit for minutes in its last LaunchServices step on the iMac, after the app is already built.
while kill -0 $X 2>/dev/null; do
  sleep 10
  pgrep -f "lsregister .*$(basename "$WORK")" > /dev/null && held=$((held+10))
  [ $held -ge 20 ] && { kill $X; break; }
done
wait $X 2>/dev/null || true
if grep -q 'error:' "$WORK/build.log"; then grep 'error:' "$WORK/build.log" | head; exit 1; fi
APP="$WORK/Best Choice.app"; ditto "$WORK/dd/Build/Products/Release-maccatalyst/BestChoice.app" "$APP"
VERSION=$(defaults read "$APP/Contents/Info.plist" CFBundleShortVersionString)
[ "$(lipo -archs "$APP/Contents/MacOS/BestChoice" | tr ' ' '\n' | sort | xargs)" = "arm64 x86_64" ] || { echo "not a universal build"; exit 1; }

echo "2. sign $VERSION"
codesign --force --options runtime --timestamp -s "$WHO" "$APP"
codesign --verify --strict "$APP"

echo "3. notarize"
ZIP="$OUT/BestChoice-mac.zip"   # the same name every time, so the site's download link never changes
ditto -c -k --keepParent "$APP" "$WORK/upload.zip"
asc notarization submit --file "$WORK/upload.zip" --wait --output json | tee "$WORK/notary.json"
grep -q Accepted "$WORK/notary.json" || { echo "Apple didn't accept it"; exit 1; }
xcrun stapler staple -q "$APP"
spctl -a -t exec "$APP"
rm -f "$ZIP"; ditto -c -k --keepParent "$APP" "$ZIP"
echo "ready: $ZIP ($VERSION)"
