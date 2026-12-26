#!/bin/bash
# Builds the universal app into plugin/app/Softboiled.
# Without SIGN_IDENTITY the app is signed ad hoc, which is fine for your own Mac.
# The folder has no .app suffix, so macOS only registers the installed copy.
set -euo pipefail
cd "$(dirname "$0")/.."
unset SDKROOT

version=$(plutil -extract version raw plugin/.claude-plugin/plugin.json)
sdk=$(xcrun --sdk macosx --show-sdk-path)
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
contents="$tmp/Softboiled/Contents"
mkdir -p "$contents/MacOS" "$contents/Resources"

pids=()
for arch in arm64 x86_64; do
  swiftc -O -whole-module-optimization -module-name Softboiled -sdk "$sdk" -target "$arch-apple-macosx13.0" \
    Sources/SoftboiledCore/*.swift Sources/Softboiled/*.swift -o "$tmp/$arch" &
  pids+=($!)
done
for pid in "${pids[@]}"; do wait "$pid"; done
lipo -create "$tmp/arm64" "$tmp/x86_64" -output "$contents/MacOS/softboiled"
strip -x "$contents/MacOS/softboiled"

cp -R Resources/*.lproj "$contents/Resources/"
sed "s/VERSION/$version/" Resources/Info.plist > "$contents/Info.plist"
"$contents/MacOS/softboiled" icon plugin/.claude-plugin/icon.png "$contents/Resources/AppIcon.icns"

xattr -cr "$tmp/Softboiled"
codesign --force --timestamp=none --sign "${SIGN_IDENTITY:--}" ${SIGN_KEYCHAIN:+--keychain "$SIGN_KEYCHAIN"} "$tmp/Softboiled"
codesign --verify --strict "$tmp/Softboiled"

rm -rf plugin/app
mkdir -p plugin/app
mv "$tmp/Softboiled" plugin/app/Softboiled
echo "Built Softboiled $version ($(lipo -archs plugin/app/Softboiled/Contents/MacOS/softboiled)), signed: ${SIGN_IDENTITY:-ad hoc}"
