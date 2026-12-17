#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
tmp=$(mktemp -d "${TMPDIR:-/tmp}/taplet-languages.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
swiftc -module-cache-path "${TMPDIR:-/tmp}/taplet-module-cache" Taplet/Localization.swift Tests/Localization/main.swift -o "$tmp/check"
cp -R "${1:-Taplet/Languages}"/*.lproj "$tmp/"
"$tmp/check"
mkdir "$tmp/test.lproj"
echo '"language.name" = "Test";' > "$tmp/test.lproj/Localizable.strings"
"$tmp/check" --fallback
