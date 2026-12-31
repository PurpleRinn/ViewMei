#!/bin/bash
# Publish build/appcast.xml alongside the exact DMG it describes.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/sparkle.sh
plist=build/ViewMei.app/Contents/Info.plist
version=$(plutil -extract CFBundleShortVersionString raw "$plist")
account=$(plutil -extract CFBundleIdentifier raw "$plist")
if [[ "$("$sparkle/bin/generate_keys" --account "$account" -p)" != "$(plutil -extract SUPublicEDKey raw "$plist")" ]]; then
  echo "ViewMei 업데이트 서명 키가 이 Mac의 키체인에 없거나 앱의 공개 키와 일치하지 않습니다." >&2
  exit 1
fi
stage=$(mktemp -d "$PWD/build/update.XXXXXX")
trap 'rm -rf "$stage"' EXIT
image="ViewMei-$version-arm64.dmg"
cp "build/$image" "$stage/"
prefix="https://github.com/PurpleRinn/ViewMei/releases/download/v$version/"
"$sparkle/bin/generate_appcast" --account "$account" --maximum-deltas 0 \
  --download-url-prefix "$prefix" -o "$stage/appcast.xml" "$stage"
"$sparkle/bin/sign_update" --account "$account" --verify "$stage/appcast.xml"
signature=$(python3 - "$stage/appcast.xml" "$prefix$image" "$plist" <<'PY'
import plistlib, sys, xml.etree.ElementTree as ET
feed, url, plist = sys.argv[1:]
info = plistlib.load(open(plist, 'rb'))
ns = '{http://www.andymatuschak.org/xml-namespaces/sparkle}'
item, = ET.parse(feed).findall('./channel/item')
asset = item.find('enclosure')
if (asset.get('url') != url or item.findtext(ns+'version') != info['CFBundleVersion'] or
        item.findtext(ns+'shortVersionString') != info['CFBundleShortVersionString']):
    sys.exit('DMG와 업데이트 정보의 버전 또는 URL이 다릅니다.')
print(asset.attrib[ns+'edSignature'])
PY
)
"$sparkle/bin/sign_update" --account "$account" --verify "build/$image" "$signature"
mv "$stage/appcast.xml" build/appcast.xml
shasum -a 256 build/appcast.xml
