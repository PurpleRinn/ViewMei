#!/bin/bash
set -eu
swiftc -module-cache-path build/swift-cache macOS/AppUpdates.swift tests/Updates.swift -o build/update-test
build/update-test
swiftc -module-cache-path build/swift-cache macOS/{Viewer,Render,Watcher}.swift tests/integration/main.swift -o build/integration
build/integration "${1:-$PWD/build/ViewMei.app}"
