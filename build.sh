#!/usr/bin/env bash
set -euo pipefail

APP_NAME="Buds Bar"
BUNDLE_DIR="build/${APP_NAME}.app"

mkdir -p "${BUNDLE_DIR}/Contents/MacOS"
mkdir -p "${BUNDLE_DIR}/Contents/Resources"

cat > "${BUNDLE_DIR}/Contents/Info.plist" << 'PLIST'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>BudsBar</string>
    <key>CFBundleIdentifier</key>
    <string>dev.parhamkm.budsbar</string>
    <key>CFBundleName</key>
    <string>Buds Bar</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSBluetoothAlwaysUsageDescription</key>
    <string>Buds Bar connects directly to your paired Galaxy Buds over Bluetooth SPP to toggle ANC, Ambient mode, EQ, and Voice Detect.</string>
</dict>
</plist>
PLIST

swiftc -O -framework IOBluetooth -framework Carbon -framework AppKit -framework SwiftUI Sources/BudsController.swift Sources/PushToHear.swift Sources/main.swift -o "${BUNDLE_DIR}/Contents/MacOS/BudsBar"
codesign --force --deep --sign - "${BUNDLE_DIR}" >/dev/null 2>&1 || true

echo "Built: ${BUNDLE_DIR}"
