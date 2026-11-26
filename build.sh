#!/bin/zsh
set -euo pipefail
cd "$(dirname "$0")"

APP=build/WindowSwitch.app
swift build -c release

rm -rf "$APP"
mkdir -p "$APP/Contents/MacOS"
cp .build/release/WindowSwitch "$APP/Contents/MacOS/"
cat > "$APP/Contents/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleIdentifier</key><string>local.windowswitch</string>
    <key>CFBundleName</key><string>WindowSwitch</string>
    <key>CFBundleExecutable</key><string>WindowSwitch</string>
    <key>CFBundlePackageType</key><string>APPL</string>
    <key>CFBundleShortVersionString</key><string>0.1</string>
    <key>LSMinimumSystemVersion</key><string>14.0</string>
    <key>LSUIElement</key><true/>
</dict>
</plist>
PLIST

# Set SIGN_IDENTITY to a stable cert so the Accessibility grant survives rebuilds.
codesign --force --sign "${SIGN_IDENTITY:--}" "$APP"
echo "Built $APP"
