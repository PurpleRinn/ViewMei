#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(node -p "require('./codex/plugin.json').version")
cd build/codex-plugin
# Package only the six runtime files, including hidden Codex manifests.
archive="../ViewMei-Codex-$version.zip"
tmp=$(mktemp -d ../plugin-zip.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
zip -Xq "$tmp/plugin.zip" \
  .agents/plugins/marketplace.json \
  plugins/viewmei/{.codex-plugin/plugin.json,.mcp.json,server.cjs,panel.html,ThirdPartyNotices.txt}
unzip -tq "$tmp/plugin.zip"
mv "$tmp/plugin.zip" "$archive"
shasum -a 256 "$archive"
