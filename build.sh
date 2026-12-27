#!/bin/bash
set -e

cd "$(dirname "$0")"

echo "Building Otis for macOS..."
swift build -c release 2>&1

BINARY=".build/release/Otis"
APP="Otis.app"
CONTENTS="$APP/Contents"
MACOS="$CONTENTS/MacOS"
RESOURCES="$CONTENTS/Resources"

rm -rf "$APP"
mkdir -p "$MACOS"
mkdir -p "$RESOURCES"

cp "$BINARY" "$MACOS/Otis"
cp "Info.plist" "$CONTENTS/Info.plist"

if [ -f "Resources/AppIcon.icns" ]; then
    cp "Resources/AppIcon.icns" "$RESOURCES/AppIcon.icns"
fi

if [ -f "Resources/fractals-logo.png" ]; then
    cp "Resources/fractals-logo.png" "$RESOURCES/fractals-logo.png"
fi

# Ad-hoc sign so macOS Keychain and Gatekeeper behave cleanly locally
codesign --force --deep --sign - "$APP" 2>/dev/null || true

echo ""
echo "Done! Otis.app is ready."
echo "Run:  open Otis.app"
