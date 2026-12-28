#!/bin/bash
set -eu
cd "$(dirname "$0")"
bash build.sh
app="$PWD/Memory Pulse.app/Contents/MacOS/Memory Pulse"
"$app" --test
preview=$(mktemp -d "${TMPDIR:-/tmp}/MemoryPulse-preview.XXXXXXXX")
(cd "$preview" && "$app" --preview)
printf 'Vorschauen in %s\n' "$preview"
