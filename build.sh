#!/bin/bash
set -eu
cd "$(dirname "$0")"
app="Duinlicht.app"
mkdir -p "$app/Contents/"{MacOS,Resources}
swiftc -swift-version 6 -parse-as-library -target "$(uname -m)-apple-macosx14.0" -O *.swift -o "$app/Contents/MacOS/Duinlicht"
cp Assets/*.png "$app/Contents/Resources/"
cp Info.plist "$app/Contents/"
codesign --force --sign - "$app"
codesign --verify --strict "$app"
