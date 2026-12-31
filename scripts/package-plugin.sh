#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
version=$(node -p "require('./codex/plugin.json').version")
cd build/codex-plugin
# Include the icon and both hidden Codex manifests in the portable marketplace.
archive="../ViewMei-Codex-$version.zip"
tmp=$(mktemp -d ../plugin-zip.XXXXXX)
trap 'rm -rf "$tmp"' EXIT
zip -Xq "$tmp/plugin.zip" \
  .agents/plugins/marketplace.json \
  plugins/viewmei/{.codex-plugin/plugin.json,.mcp.json,assets/viewmei.png,server.cjs,panel.html,ThirdPartyNotices.txt}
unzip -tq "$tmp/plugin.zip"
mv "$tmp/plugin.zip" "$archive"
shasum -a 256 "$archive"
