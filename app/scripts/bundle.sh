#!/bin/sh
# Builds app/build/Kumo.app. A bare SwiftPM binary gets no Dock icon or menu bar focus.
set -eu
cd "$(dirname "$0")/.."
swift build -c release
app=build/Kumo.app
mkdir -p "$app/Contents/MacOS"
cp "$(swift build -c release --show-bin-path)/Kumo" "$app/Contents/MacOS/"
cp Info.plist "$app/Contents/"
mkdir -p "$app/Contents/Resources"
cp Sources/Kumo/Resources/* "$app/Contents/Resources/"
cp AppIcon.icns "$app/Contents/Resources/"
codesign --force --sign - "$app"
echo "$PWD/$app"
