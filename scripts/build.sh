#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export DEVELOPER_DIR="${DEVELOPER_DIR:-/Applications/Xcode.app/Contents/Developer}"
source scripts/sparkle.sh
app=build/ViewMei.app
ext="$app/Contents/PlugIns/ViewMeiPreview.appex"
mkdir -p "$app/Contents/"{MacOS,Resources} "$ext/Contents/"{MacOS,Resources} build/ViewMei.iconset
python3 scripts/info.py
mkdir -p "$app/Contents/Frameworks"
framework="$app/Contents/Frameworks/Sparkle.framework"
ditto "$sparkle/Sparkle.framework" "$framework"
cp "$sparkle/LICENSE" "$app/Contents/Resources/Sparkle-LICENSE.txt"
if [[ "${SIGN_ID:--}" != "-" ]]; then
  for component in XPCServices/{Installer,Downloader}.xpc Autoupdate Updater.app; do
    codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$framework/Versions/B/$component"
  done
  codesign --force --options runtime --timestamp --sign "$SIGN_ID" "$framework"
fi
flags=(-O -swift-version 5 -module-cache-path "$PWD/build/swift-cache" -target "$(uname -m)-apple-macosx14.0" -sdk "$(xcrun --sdk macosx --show-sdk-path)")
xcrun swiftc "${flags[@]}" -F "$sparkle" -framework Sparkle -Xlinker -rpath -Xlinker @executable_path/../Frameworks \
  -module-name ViewMei macOS/*.swift -o "$app/Contents/MacOS/ViewMei"
xcrun swiftc "${flags[@]}" -module-name ViewMeiPreview -application-extension -parse-as-library -Xlinker -e -Xlinker _NSExtensionMain -framework Foundation -framework AppKit macOS/Render.swift QuickLook/PreviewProvider.swift -o "$ext/Contents/MacOS/ViewMeiPreview"
cp build/core.js build/reader.html build/ThirdPartyNotices.txt "$app/Contents/Resources/"
cp build/core.js renderer/document.css build/ThirdPartyNotices.txt "$ext/Contents/Resources/"
if [[ ! -f build/ViewMei.icns || ! -f build/wordmark-light.png || ! -f build/wordmark-dark.png ||
      scripts/Icon.swift -nt build/ViewMei.icns || assets/ViewMei.svg -nt build/ViewMei.icns ]]; then
  xcrun swift -module-cache-path build/swift-cache scripts/Icon.swift
  for size in 16 32 128 256 512; do
    sips -z "$size" "$size" build/icon.png --out "build/ViewMei.iconset/icon_${size}x${size}.png" >/dev/null
    sips -z "$((2*size))" "$((2*size))" build/icon.png --out "build/ViewMei.iconset/icon_${size}x${size}@2x.png" >/dev/null
  done
  iconutil -c icns build/ViewMei.iconset
fi
cp build/ViewMei.icns build/wordmark-{light,dark}.png "$app/Contents/Resources/"
for bundle in "$ext" "$app"; do
  profile=reader
  if [[ "$bundle" = "$app" ]]; then profile=app; fi
  codesign --force --sign "${SIGN_ID:--}" --timestamp=none --entitlements "build/$profile.entitlements" "$bundle"
done
codesign --verify --deep --strict --verbose=2 "$app"
