#!/usr/bin/env bash
set -euo pipefail

VERSION="2.14.2"
BUILD_NUM="2142"
BUNDLE_ID="tv.gadalka.desktop"
APP_NAME="Gadalka"

ROOT="/Users/vadim/.gemini/antigravity/scratch/gadalka-mobile-app"
SRC_DIR="$ROOT/apps/desktop/macos"
OUT_DIR="$ROOT/builds/desktop/macos"
ICON_SRC="$ROOT/apps/mobile/assets/icon.png"

APP_BUNDLE="$OUT_DIR/${APP_NAME}.app"
DMG_PATH="$OUT_DIR/${APP_NAME}-${VERSION}-macOS.dmg"
ZIP_PATH="$OUT_DIR/${APP_NAME}-${VERSION}-macOS.zip"
JSON_PATH="$OUT_DIR/latest-mac.json"

rm -rf "$OUT_DIR"
mkdir -p "$OUT_DIR" "$APP_BUNDLE/Contents/MacOS" "$APP_BUNDLE/Contents/Resources"

echo "[1/6] Compiling universal binary (arm64 + x86_64)..."
swiftc -O -target arm64-apple-macosx13.0 \
  -framework AppKit -framework WebKit -framework UniformTypeIdentifiers \
  "$SRC_DIR/GadalkaDesktop.swift" -o "$OUT_DIR/${APP_NAME}-arm64"

swiftc -O -target x86_64-apple-macosx13.0 \
  -framework AppKit -framework WebKit -framework UniformTypeIdentifiers \
  "$SRC_DIR/GadalkaDesktop.swift" -o "$OUT_DIR/${APP_NAME}-x86_64"

lipo -create "$OUT_DIR/${APP_NAME}-arm64" "$OUT_DIR/${APP_NAME}-x86_64" \
  -output "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
chmod 755 "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"
rm -f "$OUT_DIR/${APP_NAME}-arm64" "$OUT_DIR/${APP_NAME}-x86_64"
lipo -info "$APP_BUNDLE/Contents/MacOS/${APP_NAME}"

echo "[2/6] Generating AppIcon.icns via sips + iconutil..."
ICONSET_DIR="$OUT_DIR/AppIcon.iconset"
mkdir -p "$ICONSET_DIR"
for sz in 16 32 128 256 512; do
  sips -z "$sz" "$sz" "$ICON_SRC" --out "$ICONSET_DIR/icon_${sz}x${sz}.png" >/dev/null
  dbl=$((sz * 2))
  sips -z "$dbl" "$dbl" "$ICON_SRC" --out "$ICONSET_DIR/icon_${sz}x${sz}@2x.png" >/dev/null
done
iconutil -c icns "$ICONSET_DIR" -o "$APP_BUNDLE/Contents/Resources/AppIcon.icns"
rm -rf "$ICONSET_DIR"

echo "[3/6] Writing Info.plist..."
cat > "$APP_BUNDLE/Contents/Info.plist" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key>
    <string>en</string>
    <key>CFBundleDisplayName</key>
    <string>${APP_NAME}</string>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIconFile</key>
    <string>AppIcon</string>
    <key>CFBundleIdentifier</key>
    <string>${BUNDLE_ID}</string>
    <key>CFBundleInfoDictionaryVersion</key>
    <string>6.0</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>${VERSION}</string>
    <key>CFBundleVersion</key>
    <string>${BUILD_NUM}</string>
    <key>LSApplicationCategoryType</key>
    <string>public.app-category.lifestyle</string>
    <key>LSMinimumSystemVersion</key>
    <string>13.0</string>
    <key>NSHighResolutionCapable</key>
    <true/>
    <key>NSHumanReadableCopyright</key>
    <string>Copyright © 2026 Gadalka.tv. All rights reserved.</string>
    <key>NSSupportsAutomaticGraphicsSwitching</key>
    <true/>
</dict>
</plist>
EOF
plutil -lint "$APP_BUNDLE/Contents/Info.plist"

echo "[4/6] Ad-hoc code signing and verifying..."
codesign --force --deep --sign - "$APP_BUNDLE"
codesign --verify --deep --strict --verbose=2 "$APP_BUNDLE"

echo "[5/6] Packaging compressed DMG and ZIP..."
DMG_STAGE="$OUT_DIR/_dmg_stage"
rm -rf "$DMG_STAGE"
mkdir -p "$DMG_STAGE"
ditto "$APP_BUNDLE" "$DMG_STAGE/${APP_NAME}.app"
ln -s /Applications "$DMG_STAGE/Applications"
hdiutil create -volname "${APP_NAME} ${VERSION}" -srcfolder "$DMG_STAGE" -ov -format UDZO "$DMG_PATH" >/dev/null
rm -rf "$DMG_STAGE"
hdiutil verify "$DMG_PATH" >/dev/null

ditto -c -k --sequesterRsrc --keepParent "$APP_BUNDLE" "$ZIP_PATH"

echo "[6/6] Computing SHA256 and writing latest-mac.json..."
DMG_SHA=$(shasum -a 256 "$DMG_PATH" | awk '{print $1}')
ZIP_SHA=$(shasum -a 256 "$ZIP_PATH" | awk '{print $1}')
DMG_BYTES=$(stat -f%z "$DMG_PATH")
ZIP_BYTES=$(stat -f%z "$ZIP_PATH")

cat > "$JSON_PATH" <<EOF
{
  "version": "${VERSION}",
  "url": "https://app.gadalka.tv/downloads/${APP_NAME}-${VERSION}-macOS.dmg",
  "sha256": "${DMG_SHA}",
  "size": ${DMG_BYTES},
  "zip_url": "https://app.gadalka.tv/downloads/${APP_NAME}-${VERSION}-macOS.zip",
  "zip_sha256": "${ZIP_SHA}",
  "zip_size": ${ZIP_BYTES},
  "arch": "universal",
  "min_macos": "13.0",
  "release_date": "2026-12-30"
}
EOF

echo "=== MACOS BUILD COMPLETE ==="
ls -lh "$DMG_PATH" "$ZIP_PATH" "$JSON_PATH"
cat "$JSON_PATH"
