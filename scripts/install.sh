#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
dest="$HOME/Applications/ViewMei.app"
if [[ -e "$dest" && "$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$dest/Contents/Info.plist")" != dev.viewmei.reader ]]; then
  echo "다른 앱이 같은 위치에 있습니다." >&2
  exit 1
fi
if pgrep -x ViewMei >/dev/null; then
  echo "업데이트하려면 ViewMei를 종료해 주세요." >&2
  exit 1
fi
codesign --verify --deep --strict build/ViewMei.app
mkdir -p "$HOME/Applications"
ditto build/ViewMei.app "$dest"
codesign --verify --deep --strict "$dest"
pluginkit -a "$dest/Contents/PlugIns/ViewMeiPreview.appex"
codex plugin marketplace add "$PWD/build/marketplace" --json
codex plugin add viewmei@viewmei-local --json
