#!/bin/bash
set -eu
cd "$(dirname "$0")/../.."
swiftc -module-cache-path "${TMPDIR:-/tmp}/taplet-module-cache" Taplet/Localization.swift Taplet/Bindings.swift Taplet/AccessGuide.swift Tests/Guide/main.swift -o "${TMPDIR:-/tmp}/taplet-guide-test"
"${TMPDIR:-/tmp}/taplet-guide-test"
