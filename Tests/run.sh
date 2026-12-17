#!/bin/bash
set -eu
cd "$(dirname "$0")/.."

tmp=$(mktemp -d "${TMPDIR:-/tmp}/taplet-tests.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
cache="${TMPDIR:-/tmp}/taplet-module-cache"

echo "==> Bindings & detector tests"
swiftc -module-cache-path "$cache" Taplet/Localization.swift Taplet/Bindings.swift Tests/main.swift -o "$tmp/bindings"
"$tmp/bindings"

echo "==> Event & interval tests"
swiftc -module-cache-path "$cache" Taplet/Localization.swift Taplet/Bindings.swift Taplet/AccessGuide.swift Taplet/Controller.swift Tests/Events/main.swift -o "$tmp/events"
"$tmp/events"

echo "==> AccessGuide tests"
bash Tests/Guide/test.sh

echo "==> Localization tests"
bash Tests/Localization/test.sh

echo "ALL TESTS PASSED"
