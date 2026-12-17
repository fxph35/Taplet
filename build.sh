#!/bin/bash
set -eu
cd "$(dirname "$0")"
universal=false
version=""
for arg in "$@"; do
    case "$arg" in
        --universal) universal=true ;;
        --version=*) version="${arg#--version=}" ;;
        *) echo "Usage: bash build.sh [--universal] [--version=X.Y.Z]" >&2; exit 1 ;;
    esac
done
contents=Taplet.app/Contents
mkdir -p "$contents/MacOS" "$contents/Resources"
rm -rf "$contents/Resources/"*.lproj
cp -R Taplet/Languages/*.lproj "$contents/Resources/"
cp Taplet/Info.plist "$contents/Info.plist"
plutil -replace CFBundleIconFile -string AppIcon.icns "$contents/Info.plist"
if [ -n "$version" ]; then
    plutil -replace CFBundleShortVersionString -string "$version" "$contents/Info.plist"
fi
work=$(mktemp -d "${TMPDIR:-/tmp}/taplet-build.XXXXXX")
trap 'rm -rf "$work"' EXIT
mkdir "$work/AppIcon.iconset"
cp Taplet/Assets.xcassets/AppIcon.appiconset/*.png "$work/AppIcon.iconset/"
iconutil -c icns "$work/AppIcon.iconset" -o "$contents/Resources/AppIcon.icns"
if $universal; then
    swiftc -O -target arm64-apple-macos13.0 -module-cache-path "${TMPDIR:-/tmp}/taplet-module-cache-arm64" Taplet/*.swift -o "$work/Taplet-arm64"
    swiftc -O -target x86_64-apple-macos13.0 -module-cache-path "${TMPDIR:-/tmp}/taplet-module-cache-x86_64" Taplet/*.swift -o "$work/Taplet-x86_64"
    lipo -create "$work/Taplet-arm64" "$work/Taplet-x86_64" -output "$contents/MacOS/Taplet"
else
    swiftc -O -target "$(uname -m)-apple-macos13.0" -module-cache-path "${TMPDIR:-/tmp}/taplet-module-cache" Taplet/*.swift -o "$contents/MacOS/Taplet"
fi
codesign --force --sign - --identifier pq.taplet.keys Taplet.app
codesign --verify --strict Taplet.app
