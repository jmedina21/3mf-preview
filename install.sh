#!/bin/bash
# Installs 3mfPreview.app into /Applications and registers its Quick Look
# extensions so Finder shows .3mf previews.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
APP="$ROOT/build/3mfPreview.app"
DEST="/Applications/3mfPreview.app"
LSREG="/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister"

[ -d "$APP" ] || { echo "ERROR: $APP not found. Run ./build.sh first." >&2; exit 1; }

echo "==> Installing to $DEST"
rm -rf "$DEST"
cp -R "$APP" "$DEST"

echo "==> Registering with Launch Services"
"$LSREG" -f "$DEST"

echo "==> Launching once to register extensions"
open "$DEST"
sleep 2

echo "==> Refreshing Quick Look + Finder icon caches"
qlmanage -r >/dev/null 2>&1 || true
qlmanage -r cache >/dev/null 2>&1 || true

echo "==> Verifying extension registration"
if pluginkit -m 2>/dev/null | grep -q "com.threemfpreview.app.thumbnail"; then
    echo "    Thumbnail extension registered."
else
    echo "    WARNING: thumbnail extension not listed by pluginkit." >&2
fi

echo "==> Done. Finder will show .3mf previews; existing icons may take a moment"
echo "    to refresh (or relaunch Finder: killall Finder)."
