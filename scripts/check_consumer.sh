#!/usr/bin/env bash

set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
CONSUMER_DIR="$(mktemp -d "${TMPDIR:-/tmp}/realtime-api-consumer.XXXXXX")"
trap 'rm -rf "$CONSUMER_DIR"' EXIT

ln -s "$REPO_ROOT" "$CONSUMER_DIR/RealtimeAPIKit"
mkdir -p "$CONSUMER_DIR/Sources/Consumer"
cat > "$CONSUMER_DIR/Package.swift" <<'SWIFT'
// swift-tools-version: 6.4
import PackageDescription

let package = Package(
    name: "Consumer",
    platforms: [.macOS(.v27)],
    dependencies: [.package(path: "RealtimeAPIKit")],
    targets: [
        .executableTarget(
            name: "Consumer",
            dependencies: [.product(name: "RealtimeAPIKit", package: "RealtimeAPIKit")]
        )
    ]
)
SWIFT

awk '/^```swift$/{emit=1; next} /^```$/{emit=0} emit' "$REPO_ROOT/README.md" > "$CONSUMER_DIR/snippets.swift"
sed -n '/^import Foundation$/,$p' "$CONSUMER_DIR/snippets.swift" > "$CONSUMER_DIR/Sources/Consumer/main.swift"

swift build --package-path "$CONSUMER_DIR" "$@"
