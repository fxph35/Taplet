#!/bin/bash
set -eu
cd "$(dirname "$0")"

universal=true
version=""
output=""
for arg in "$@"; do
    case "$arg" in
        --native) universal=false ;;
        --universal) universal=true ;;
        --version=*) version="${arg#--version=}" ;;
        --help|-h)
            echo "Usage: bash dmg.sh [--universal|--native] [--version=X.Y.Z] [output.dmg]"
            exit 0 ;;
        *) output="$arg" ;;
    esac
done

build_args=()
if $universal; then build_args+=(--universal); fi
if [ -n "$version" ]; then build_args+=(--version="$version"); fi
bash build.sh "${build_args[@]}"

if [ -z "$output" ]; then
    ver="${version:-$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' Taplet.app/Contents/Info.plist)}"
    output="Taplet-${ver}.dmg"
fi

stage=$(mktemp -d "${TMPDIR:-/tmp}/taplet-dmg.XXXXXX")
trap 'rm -rf "$stage"' EXIT
cp -R Taplet.app "$stage/"
ln -s /Applications "$stage/Applications"

rm -f "$output"
hdiutil create -volname "Taplet" -srcfolder "$stage" -ov -format UDZO "$output" >/dev/null
shasum -a 256 "$output"
