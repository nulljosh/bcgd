#!/bin/bash
# Signs the iPhone app that GitHub built (artifact "ios-store" of the Apps workflow) and makes the .ipa to upload:
#   scripts/appstore-ios.sh <BCGD-unsigned.zip> <out folder> <build number>
# GitHub builds it because the store wants the newest Xcode; the certificate never leaves this Mac.
# It doesn't upload or submit. Same recipe as flamingo/scripts/appstore-ios.sh.
set -euo pipefail
KEYS=${KEYS:-$HOME/.appstoreconnect}; ZIP=$1; OUT=$(mkdir -p "$2" && cd "$2" && pwd); BUILD=$3
PROFILE=$KEYS/doorstock/IOS.mobileprovision; PASS="$KEYS/ios/dist.p12.pass"; ID=com.joshuatrommel.bcgd
WORK=$(mktemp -d); KC="$WORK/sign.keychain-db"; KP=$(uuidgen)
BEFORE=$(security list-keychains -d user | tr -d '" ')
cleanup() { security list-keychains -d user -s $BEFORE; security delete-keychain "$KC" 2>/dev/null || true; rm -rf "${WORK:?}"; }
trap cleanup EXIT

mkdir "$WORK/Payload"; ditto -x -k "$ZIP" "$WORK/Payload"; APP="$WORK/Payload/BCGD.app"
[ "$(defaults read "$APP/Info.plist" CFBundleIdentifier)" = $ID ] || { echo "not the right app"; exit 1; }
VERSION=$(defaults read "$APP/Info.plist" CFBundleShortVersionString)
/usr/libexec/PlistBuddy -c "Set :CFBundleVersion $BUILD" "$APP/Info.plist"
# Only HTTPS, which the store's export question does not count.
/usr/libexec/PlistBuddy -c "Add :ITSAppUsesNonExemptEncryption bool false" "$APP/Info.plist" 2>/dev/null || true

# On macOS 13 a new keychain sometimes can't find Apple's chain, so each one is tried on a small file first.
keys() {
  security list-keychains -d user -s $BEFORE; security delete-keychain "$KC" 2>/dev/null || true
  KC="$WORK/sign$(uuidgen).keychain-db"
  security create-keychain -p "$KP" "$KC"; security unlock-keychain -p "$KP" "$KC"; security set-keychain-settings "$KC"
  security import "$KEYS/ios/dist.p12" -k "$KC" -P "$(cat "$PASS")" -T /usr/bin/codesign > /dev/null
  security import "$KEYS/wwdr-g3.cer" -k "$KC" > /dev/null
  security set-key-partition-list -S apple-tool:,apple: -s -k "$KP" "$KC" > /dev/null
  security list-keychains -d user -s "$KC" $BEFORE
  WHO=$(security find-identity -v -p codesigning "$KC" | awk '/Apple Distribution/ {print $2; exit}')
  [ -n "$WHO" ] || { echo "a signing certificate is missing"; exit 1; }
  cp /bin/ls "$WORK/try"; codesign --force -s "$WHO" "$WORK/try" 2> /dev/null && echo "keychain ready"
}
for n in 1 2 3 4 5 6 7 8 9 10; do keys && break; [ $n = 10 ] && { echo "codesign can't use the certificate"; exit 1; }; sleep 15; done

cp "$PROFILE" "$APP/embedded.mobileprovision"; xattr -cr "$APP"; chmod -R a+rX "$APP"
security cms -D -i "$PROFILE" > "$WORK/p.plist"; plutil -extract Entitlements xml1 -o "$WORK/e.plist" "$WORK/p.plist"
# Its own keychain group and no other: where the shop's sign-in has always been kept.
plutil -replace keychain-access-groups -json "[\"$(plutil -extract application-identifier raw "$WORK/e.plist")\"]" "$WORK/e.plist"
find "$APP" \( -name "*.framework" -o -name "*.dylib" \) -prune -exec codesign --force --timestamp -s "$WHO" {} \;
codesign --force --timestamp --entitlements "$WORK/e.plist" -s "$WHO" "$APP"
codesign --verify --strict "$APP"
(cd "$WORK" && rm -f "$OUT/BestChoice-$VERSION.ipa" && zip -qry "$OUT/BestChoice-$VERSION.ipa" Payload)
echo "ready: $OUT/BestChoice-$VERSION.ipa ($VERSION build $BUILD)"
