#!/bin/zsh
set -euo pipefail

cd "$(dirname "$0")"

APP_NAME="Bottle Utility"
EXECUTABLE_NAME="BottleUtility"
BUILD_DIR="build"
APP_BUNDLE="${BUILD_DIR}/${APP_NAME}.app"
ICONSET_DIR="${BUILD_DIR}/AppIcon.iconset"

echo "1. Preparing a clean app bundle..."
rm -rf "${APP_BUNDLE}"
mkdir -p "${APP_BUNDLE}/Contents/MacOS"
mkdir -p "${APP_BUNDLE}/Contents/Resources"

echo "2. Writing Info.plist..."
cat > "${APP_BUNDLE}/Contents/Info.plist" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>BottleUtility</string>
    <key>CFBundleIdentifier</key>
    <string>com.bottleutility.macos</string>
    <key>CFBundleName</key>
    <string>Bottle Utility</string>
    <key>CFBundleDisplayName</key>
    <string>Bottle Utility</string>
    <key>CFBundleVersion</key>
    <string>2.13.0</string>
    <key>CFBundleShortVersionString</key>
    <string>2.13.0</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIconName</key>
    <string>BottleUtility</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
EOF

if [ -d "assets/BottleUtility.icon" ]; then
    if xcrun --find actool >/dev/null 2>&1; then
        echo "🎨 Compiling the Light, Dark, Clear, and Tinted app icon variants..."
        PARTIAL_PLIST="$(mktemp "${BUILD_DIR}/icon-partial.XXXXXX")"
        xcrun actool "assets/BottleUtility.icon" \
            --compile "${APP_BUNDLE}/Contents/Resources" \
            --platform macosx \
            --minimum-deployment-target 13.0 \
            --app-icon BottleUtility \
            --compress-pngs \
            --enable-on-demand-resources NO \
            --development-region en \
            --target-device mac \
            --output-partial-info-plist "$PARTIAL_PLIST" \
            --output-format human-readable-text
        /usr/libexec/PlistBuddy -c "Merge \"${PARTIAL_PLIST}\"" "${APP_BUNDLE}/Contents/Info.plist"
        rm -f "$PARTIAL_PLIST"
    elif [ "${CI:-}" = "true" ]; then
        echo "Error: Xcode with actool is required to build the dynamic app icon." >&2
        exit 1
    else
        echo "Warning: actool is unavailable; using the legacy static icon for this local build." >&2
    fi
fi

# Keep the generated asset-catalog ICNS as the legacy fallback when available.
# Generate the larger standalone icon only for local builds without actool.
if [ ! -f "${APP_BUNDLE}/Contents/Resources/BottleUtility.icns" ]; then
    echo "Generating a legacy fallback icon..."
    swift -module-cache-path /tmp/clang-module-cache scripts/generate_icon.swift "${ICONSET_DIR}" "assets/icon_mac.png"
    iconutil -c icns "${ICONSET_DIR}" -o "${APP_BUNDLE}/Contents/Resources/AppIcon.icns"
fi

echo "3. Compiling ClamshellFix.dylib (universal x86_64 + arm64)..."
clang -shared -fobjc-arc \
    -arch x86_64 -arch arm64 \
    -Os -dead_strip \
    -framework AppKit -framework CoreGraphics \
    Sources/ClamshellFix.m \
    -o "${APP_BUNDLE}/Contents/Resources/ClamshellFix.dylib"

echo "4. Compiling ${APP_NAME} (targeting arm64-apple-macos13.0)..."
swiftc -Osize \
    -wmo \
    -Xlinker -dead_strip \
    -target arm64-apple-macos13.0 \
    -module-cache-path /tmp/clang-module-cache \
    Sources/*.swift \
    -o "${APP_BUNDLE}/Contents/MacOS/${EXECUTABLE_NAME}" \
    -framework SwiftUI \
    -framework AppKit \
    -framework Metal

strip -rSTx "${APP_BUNDLE}/Contents/MacOS/${EXECUTABLE_NAME}"

echo "5. Signing ${APP_BUNDLE}..."
codesign --force --deep --sign - "${APP_BUNDLE}"
codesign --verify --deep --strict "${APP_BUNDLE}"

echo "✅ Built ${APP_BUNDLE} successfully!"
echo "To install to /Applications:"
echo "  cp -R \"${APP_BUNDLE}\" /Applications/"
