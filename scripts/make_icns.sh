#!/bin/bash
# Generates assets/AppIcon.icns from the 1024px master icon.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
MASTER="$ROOT/assets/icon-1024.png"
ICNS="$ROOT/assets/AppIcon.icns"
SET="$(mktemp -d)/AppIcon.iconset"

# Regenerate the master from source if the generator is present.
if [ -f "$ROOT/scripts/make_icon.swift" ]; then
    swiftc -O "$ROOT/scripts/make_icon.swift" -o "$(dirname "$SET")/makeicon"
    "$(dirname "$SET")/makeicon" "$MASTER"
fi

mkdir -p "$SET"
for spec in "16 16x16" "32 16x16@2x" "32 32x32" "64 32x32@2x" \
            "128 128x128" "256 128x128@2x" "256 256x256" "512 256x256@2x" \
            "512 512x512" "1024 512x512@2x"; do
    px="${spec%% *}"; name="${spec##* }"
    sips -z "$px" "$px" "$MASTER" --out "$SET/icon_${name}.png" >/dev/null
done

iconutil -c icns "$SET" -o "$ICNS"
rm -rf "$(dirname "$SET")"
echo "wrote $ICNS"
