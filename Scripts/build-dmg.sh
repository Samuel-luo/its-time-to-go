#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT_DIR/ItsTimeToGo.xcodeproj"
SCHEME="ItsTimeToGo"
BUILD_DIR="$ROOT_DIR/build"
DMG_PATH="$BUILD_DIR/ItsTimeToGo.dmg"
STAGING_DIR="$BUILD_DIR/dmg-staging"
APP_NAME="ItsTimeToGo.app"
ENTITLEMENTS_PATH="$BUILD_DIR/adhoc.entitlements"

# Local ad-hoc DMG:
#   ./Scripts/build-dmg.sh

mkdir -p "$BUILD_DIR"
rm -rf "$STAGING_DIR" "$DMG_PATH" "$ENTITLEMENTS_PATH"
mkdir -p "$STAGING_DIR"

echo "==> Generating Xcode project"
xcodegen generate --spec "$ROOT_DIR/project.yml"

echo "==> Building ad-hoc Release .app"
xcodebuild \
  -project "$PROJECT" \
  -scheme "$SCHEME" \
  -configuration Release \
  -derivedDataPath "$BUILD_DIR/DerivedData" \
  -destination "platform=macOS" \
  build \
  CODE_SIGN_STYLE=Manual \
  CODE_SIGN_IDENTITY="-" \
  DEVELOPMENT_TEAM="" \
  CODE_SIGNING_REQUIRED=YES \
  CODE_SIGNING_ALLOWED=YES

APP_PATH="$BUILD_DIR/DerivedData/Build/Products/Release/$APP_NAME"

echo "==> Ad-hoc signing .app"
codesign -d --entitlements - --xml "$APP_PATH" > "$ENTITLEMENTS_PATH"
/usr/libexec/PlistBuddy -c "Delete :com.apple.security.get-task-allow" "$ENTITLEMENTS_PATH" >/dev/null 2>&1 || true
codesign --force --sign - --entitlements "$ENTITLEMENTS_PATH" "$APP_PATH"

cp -R "$APP_PATH" "$STAGING_DIR/"
ln -s /Applications "$STAGING_DIR/Applications"

echo "==> Creating DMG"
hdiutil create \
  -volname "Its Time To Go" \
  -srcfolder "$STAGING_DIR" \
  -ov \
  -format UDZO \
  "$DMG_PATH"

echo "==> Ad-hoc signing DMG"
codesign --force --sign - "$DMG_PATH"

echo "Done: $DMG_PATH"
