#!/usr/bin/env bash
# Build FindMyWindow.app (universal arm64 + x86_64) and a drag-to-Applications DMG.
#
#   scripts/build.sh              -> build/FindMyWindow.app + build/FindMyWindow-<version>.dmg
#   scripts/build.sh --install    -> also copy to /Applications and launch
#
# Signing: ad-hoc by default. Set SIGN_IDENTITY="Developer ID Application: ..." to sign for real.
set -euo pipefail

cd "$(dirname "$0")/.."
VERSION="${VERSION:-$(cat VERSION)}"
BUILD="${BUILD:-$(git rev-list --count HEAD 2>/dev/null || echo 1)}"
SIGN_IDENTITY="${SIGN_IDENTITY:--}"
NAME=FindMyWindow
OUT=build
APP="$OUT/$NAME.app"
DMG="$OUT/$NAME-$VERSION.dmg"

rm -rf "$OUT"
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"

source scripts/sdk.sh

echo "==> Compiling $NAME $VERSION ($BUILD) with $(basename "$SDKROOT")"
for arch in arm64 x86_64; do
  swiftc -O -swift-version 5 -sdk "$SDKROOT" -target "$arch-apple-macos13.0" \
    Sources/main.swift -o "$OUT/$NAME-$arch"
done
lipo -create "$OUT/$NAME-arm64" "$OUT/$NAME-x86_64" -output "$APP/Contents/MacOS/$NAME"
rm "$OUT/$NAME-arm64" "$OUT/$NAME-x86_64"

sed -e "s/__VERSION__/$VERSION/" -e "s/__BUILD__/$BUILD/" Resources/Info.plist > "$APP/Contents/Info.plist"
plutil -lint "$APP/Contents/Info.plist" >/dev/null

echo "==> Icon"
swift scripts/make-icon.swift "$OUT/AppIcon.iconset"
iconutil -c icns "$OUT/AppIcon.iconset" -o "$APP/Contents/Resources/AppIcon.icns"
rm -rf "$OUT/AppIcon.iconset"

echo "==> Signing ($SIGN_IDENTITY)"
if [ "$SIGN_IDENTITY" = "-" ]; then
  codesign --force --deep --sign - "$APP"
else
  codesign --force --deep --options runtime --timestamp --sign "$SIGN_IDENTITY" "$APP"
fi
codesign --verify --strict "$APP"

echo "==> DMG"
STAGE="$OUT/dmg"
BG_TMP="$OUT/dmg-bg"
RW_DMG="$OUT/$NAME-rw.dmg"
mkdir -p "$STAGE/.background" "$BG_TMP"
cp -R "$APP" "$STAGE/"
ln -s /Applications "$STAGE/Applications"

swift scripts/make-dmg-bg.swift "$BG_TMP"
tiffutil -cathidpicheck "$BG_TMP/bg.png" "$BG_TMP/bg@2x.png" -out "$STAGE/.background/background.tiff" >/dev/null
rm -rf "$BG_TMP"

hdiutil create -volname "$NAME" -srcfolder "$STAGE" -fs HFS+ -format UDRW -ov "$RW_DMG" >/dev/null
rm -rf "$STAGE"

ATTACH_OUT="$(hdiutil attach -readwrite -noverify -noautoopen "$RW_DMG")"
DEV="$(printf '%s\n' "$ATTACH_OUT" | awk '/\/Volumes\// {print $1; exit}')"
MNT="$(printf '%s\n' "$ATTACH_OUT" | awk -F'\t' '/\/Volumes\// {print $NF; exit}')"
trap 'hdiutil detach -force "$DEV" >/dev/null 2>&1 || true' EXIT

SetFile -a V "$MNT/.background" 2>/dev/null || true

# Configure Finder window size, Retina background, and icon positions.
# Skips Finder automation over SSH (no GUI session) or when SKIP_DMG_LAYOUT=1, and bounds it with a timeout.
if [ -n "${SSH_CONNECTION:-}" ] || [ "${SKIP_DMG_LAYOUT:-0}" = "1" ]; then
  echo "Skipping Finder DMG layout (SSH or SKIP_DMG_LAYOUT=1)" >&2
elif perl -e 'alarm 25; exec @ARGV' osascript <<EOF >/dev/null 2>&1
set volAlias to POSIX file "$MNT" as alias
set bgAlias to POSIX file "$MNT/.background/background.tiff" as alias
tell application "Finder"
    set volFolder to folder volAlias
    open volFolder
    set w to container window of volFolder
    set current view of w to icon view
    set toolbar visible of w to false
    set statusbar visible of w to false
    set bounds of w to {200, 160, 740, 508}
    set opts to icon view options of w
    set arrangement of opts to not arranged
    set icon size of opts to 96
    set text size of opts to 13
    set background picture of opts to bgAlias
    set position of item "$NAME.app" of w to {140, 142}
    set position of item "Applications" of w to {400, 142}
    close w
    open volFolder
    update volFolder without registering applications
    delay 1
    close container window of volFolder
end tell
EOF
then
  sync
else
  echo "Warning: skipped Finder DMG layout (headless or Finder automation unavailable)" >&2
fi

# Add custom volume icon after Finder closes so Finder does not strip it during layout.
cp "$APP/Contents/Resources/AppIcon.icns" "$MNT/.VolumeIcon.icns"
SetFile -a C "$MNT" 2>/dev/null || true
SetFile -a V "$MNT/.VolumeIcon.icns" 2>/dev/null || true

rm -rf "$MNT/.fseventsd" "$MNT/.Trashes" 2>/dev/null || true
sync
hdiutil detach "$DEV" >/dev/null || hdiutil detach -force "$DEV" >/dev/null
trap - EXIT

hdiutil convert "$RW_DMG" -format UDZO -imagekey zlib-level=9 -ov -o "$DMG" >/dev/null
rm -f "$RW_DMG"
[ "$SIGN_IDENTITY" = "-" ] || codesign --force --sign "$SIGN_IDENTITY" --timestamp "$DMG"

echo "Built $APP"
echo "Built $DMG"

if [ "${1:-}" = "--install" ]; then
  echo "==> Installing to /Applications"
  pkill -x "$NAME" 2>/dev/null || true
  rm -rf "/Applications/$NAME.app"
  cp -R "$APP" /Applications/
  if [ "$SIGN_IDENTITY" = "-" ]; then
    # Ad-hoc signatures change each build; clear stale TCC entries so macOS records the new cdhash.
    tccutil reset Accessibility com.penguinstone.findmywindow >/dev/null 2>&1 || true
    tccutil reset ScreenCapture com.penguinstone.findmywindow >/dev/null 2>&1 || true
  fi
  open "/Applications/$NAME.app"
fi
