#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="Memory Pulse.app"
cache="${SWIFT_CACHE:-$TMPDIR/MemoryPulseBuild}"
mkdir -p "$app/Contents/MacOS" "$app/Contents/Resources" "$cache/AppIcon.iconset"
cp Info.plist "$app/Contents/"
swiftc -module-cache-path "$cache" Artwork/Icon.swift -o "$cache/icon-render"
"$cache/icon-render" "$cache/AppIcon.iconset"
iconutil -c icns "$cache/AppIcon.iconset" -o "$app/Contents/Resources/AppIcon.icns"
swiftc -O -module-cache-path "$cache" Sources/*.swift -o "$app/Contents/MacOS/Memory Pulse"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
