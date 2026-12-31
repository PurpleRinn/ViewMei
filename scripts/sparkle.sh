#!/bin/bash
# Sourced from build and release scripts at the repository root.
sparkle_version=2.11.2
sparkle_sha=5bf1bedbee125ed4de7fa2499969976ba5bd8e2a5bd0c2e3a6ad8757178ac528
sparkle="build/sparkle-$sparkle_version"
archive="build/Sparkle-$sparkle_version.tar.xz"
mkdir -p build
if [[ ! -f "$archive" ]]; then
  curl --fail --silent --show-error --location --proto '=https' --proto-redir '=https' \
    "https://github.com/sparkle-project/Sparkle/releases/download/$sparkle_version/Sparkle-$sparkle_version.tar.xz" \
    -o "$archive.part"
  mv "$archive.part" "$archive"
fi
echo "$sparkle_sha  $archive" | shasum -a 256 -c -
if [[ ! -f "$sparkle/.verified" || "$archive" -nt "$sparkle/.verified" ]]; then
  mkdir -p "$sparkle"
  tar -xf "$archive" -C "$sparkle" ./Sparkle.framework ./bin ./LICENSE
  touch "$sparkle/.verified"
fi
