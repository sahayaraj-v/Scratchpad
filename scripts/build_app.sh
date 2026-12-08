#!/usr/bin/env bash
set -euo pipefail

if [[ "$(uname -s)" != "Darwin" ]]; then
    echo "Error: Scratchpad is a native macOS app and must be built on macOS." >&2
    exit 1
fi

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
APP_NAME="Scratchpad"
BUILD_DIR="$ROOT_DIR/build"
APP_BUNDLE="$BUILD_DIR/$APP_NAME.app"
CONTENTS_DIR="$APP_BUNDLE/Contents"
MACOS_DIR="$CONTENTS_DIR/MacOS"
RESOURCES_DIR="$CONTENTS_DIR/Resources"

INSTALL_APP=false
OPEN_APP=false

for arg in "$@"; do
    case "$arg" in
        --install) INSTALL_APP=true ;;
        --open) OPEN_APP=true ;;
        *)
            echo "Unknown option: $arg" >&2
            echo "Usage: $0 [--install] [--open]" >&2
            exit 1
            ;;
    esac
done

cd "$ROOT_DIR"

echo "Building $APP_NAME (release)..."
swift build -c release

BIN_PATH="$(swift build -c release --show-bin-path)/$APP_NAME"
if [[ ! -f "$BIN_PATH" ]]; then
    echo "Error: Built binary not found at $BIN_PATH" >&2
    exit 1
fi

echo "Packaging $APP_BUNDLE..."
rm -rf "$APP_BUNDLE"
mkdir -p "$MACOS_DIR" "$RESOURCES_DIR"
cp "$BIN_PATH" "$MACOS_DIR/$APP_NAME"
cp "$ROOT_DIR/Resources/Info.plist" "$CONTENTS_DIR/Info.plist"
chmod +x "$MACOS_DIR/$APP_NAME"

echo "Generating AppIcon.icns..."
swift "$ROOT_DIR/scripts/generate_icon.swift" "$RESOURCES_DIR/AppIcon.icns" "$ROOT_DIR/Resources/AppIconSource.png"

if command -v codesign >/dev/null 2>&1; then
    echo "Ad-hoc signing $APP_BUNDLE..."
    codesign --force --deep --sign - "$APP_BUNDLE"
fi

TARGET_APP="$APP_BUNDLE"

if [[ "$INSTALL_APP" == true ]]; then
    echo "Installing to /Applications/$APP_NAME.app..."
    rm -rf "/Applications/$APP_NAME.app"
    cp -R "$APP_BUNDLE" "/Applications/$APP_NAME.app"
    TARGET_APP="/Applications/$APP_NAME.app"
fi

echo "Done: $TARGET_APP"

if [[ "$OPEN_APP" == true ]]; then
    echo "Launching $TARGET_APP..."
    open "$TARGET_APP"
fi
