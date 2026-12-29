#!/bin/bash
set -eu
cd "$(dirname "$0")"
tmp=$(mktemp -d)
for test in Checks LiveChecks PerformanceChecks DesktopChecks; do
 swiftc -swift-version 6 Model.swift Wallhaven.swift Dunes.swift Live.swift LiveGallery.swift Tests/$test.swift -o "$tmp/$test"
 "$tmp/$test"
done
