#!/usr/bin/env bash
# Compiles the testable core out of Sources/main.swift together with Tests/SwitcherTests.swift and runs it.
set -euo pipefail
cd "$(dirname "$0")/.."
mkdir -p build
source scripts/sdk.sh
# Everything before the macOS runtime section is pure testable logic.
sed '/^\/\/ MARK: - macOS runtime/,$d' Sources/main.swift > build/Core.swift
cp Tests/SwitcherTests.swift build/main.swift
swiftc -swift-version 5 -sdk "$SDKROOT" build/Core.swift build/main.swift -o build/switcher-tests
./build/switcher-tests
