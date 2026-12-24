#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
app=build/ViewMei.app
version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$app/Contents/Info.plist")
arch=$(lipo -archs "$app/Contents/MacOS/ViewMei")
image="build/ViewMei-$version-$arch.dmg"
codesign --verify --deep --strict "$app"
staging=$(mktemp -d "$PWD/build/dmg.XXXXXX")
trap 'rm -rf "$staging"' EXIT
ditto --noextattr --norsrc "$app" "$staging/ViewMei.app"
ln -s /Applications "$staging/Applications"
codesign --verify --deep --strict "$staging/ViewMei.app"
hdiutil create -volname "ViewMei $version" -srcfolder "$staging" -fs HFS+ -format UDZO -ov "$image"
hdiutil verify "$image"
shasum -a 256 "$image"
