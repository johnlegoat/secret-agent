#!/bin/sh
# Build build/SecretAgent.app (no Xcode project, no dependencies).
set -eu
cd "$(dirname "$0")"

APP=build/SecretAgent.app
rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp Info.plist "$APP/Contents/Info.plist"
mkdir -p "$APP/Contents/Resources"
cp assets/AppIcon.icns "$APP/Contents/Resources/AppIcon.icns"

swiftc -O -parse-as-library \
    -target "$(uname -m)-apple-macos14.0" \
    Sources/*.swift \
    -o "$APP/Contents/MacOS/SecretAgent"

codesign --force --sign - "$APP"
echo "built $APP"
