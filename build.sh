#!/bin/bash
# Builds 3mfPreview.app — a host app carrying Quick Look Thumbnail + Preview
# extensions for .3mf files. No Xcode project; pure swiftc + bundle assembly.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")" && pwd)"
SRC="$ROOT/src"
BUILD="$ROOT/build"
APP="$BUILD/3mfPreview.app"
TARGET="arm64-apple-macos13.0"
ENT="$SRC/extension.entitlements"
# A real signing identity is required: macOS will not register Quick Look
# extensions that are only ad-hoc signed. Auto-pick by certificate HASH (names
# can be ambiguous when multiple certs share one). Prefer Developer ID
# Application, then Apple Development. Override via SIGN_ID.
if [ -z "${SIGN_ID:-}" ]; then
    IDENTITIES="$(security find-identity -v -p codesigning)"
    SIGN_ID="$(echo "$IDENTITIES" | grep "Developer ID Application" \
        | grep -oE '[0-9A-F]{40}' | head -1)"
    [ -z "$SIGN_ID" ] && SIGN_ID="$(echo "$IDENTITIES" | grep "Apple Development" \
        | grep -oE '[0-9A-F]{40}' | head -1)"
fi
if [ -z "$SIGN_ID" ]; then
    echo "ERROR: no codesigning identity found. Quick Look extensions require one." >&2
    echo "       Install an Apple Development or Developer ID cert, or set SIGN_ID." >&2
    exit 1
fi

echo "==> Clean"
rm -rf "$BUILD"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/PlugIns"

# ---- Host app --------------------------------------------------------------
echo "==> Build host app"
swiftc -O -target "$TARGET" \
    "$SRC/Host/main.swift" \
    -o "$APP/Contents/MacOS/3mfPreview"
cp "$SRC/Host/Info.plist" "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp "$ROOT/assets/AppIcon.icns" "$APP/Contents/Resources/AppIcon.icns"

# ---- Helper to build one app extension ------------------------------------
build_appex() {
    local name="$1"; shift
    local plist="$1"; shift
    local framework="$1"; shift
    # remaining args: swift sources
    local appex="$APP/Contents/PlugIns/$name.appex"
    echo "==> Build extension: $name"
    mkdir -p "$appex/Contents/MacOS"
    swiftc -parse-as-library -O -target "$TARGET" \
        -framework "$framework" \
        "$@" \
        -Xlinker -e -Xlinker _NSExtensionMain \
        -o "$appex/Contents/MacOS/$name"
    cp "$plist" "$appex/Contents/Info.plist"
}

build_appex "ThumbnailExtension" \
    "$SRC/Thumbnail/Info.plist" "QuickLookThumbnailing" \
    "$SRC/Shared/ThreeMFThumbnail.swift" "$SRC/Thumbnail/ThumbnailProvider.swift"

build_appex "PreviewExtension" \
    "$SRC/Preview/Info.plist" "QuickLookUI" \
    "$SRC/Shared/ThreeMFThumbnail.swift" "$SRC/Preview/PreviewProvider.swift"

# ---- Sign (inside-out: extensions first, then the app) --------------------
echo "==> Code sign (identity: $SIGN_ID)"
# Extensions need the App Sandbox entitlement or pkd will not register them.
codesign --force --sign "$SIGN_ID" --entitlements "$ENT" --timestamp=none \
    "$APP/Contents/PlugIns/ThumbnailExtension.appex"
codesign --force --sign "$SIGN_ID" --entitlements "$ENT" --timestamp=none \
    "$APP/Contents/PlugIns/PreviewExtension.appex"
codesign --force --sign "$SIGN_ID" --timestamp=none "$APP"

echo "==> Verify signature"
codesign --verify --deep --strict --verbose=2 "$APP"

echo "==> Built: $APP"
