#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
APP_NAME=QuotaRosette
APP_DIR="$ROOT/dist/$APP_NAME.app"
SOURCE_PLIST="$ROOT/Resources/Info.plist"

plist_value() {
  /usr/libexec/PlistBuddy -c "Print :$1" "$2"
}

[ -f "$SOURCE_PLIST" ] || { echo "missing source plist: $SOURCE_PLIST" >&2; exit 1; }
VERSION_VALUE=$(plist_value CFBundleShortVersionString "$SOURCE_PLIST")
[ -n "$VERSION_VALUE" ] || { echo "source plist has no version" >&2; exit 1; }

if [ "${VERSION+x}" = x ] && [ "$VERSION" != "$VERSION_VALUE" ]; then
  echo "VERSION=$VERSION does not match plist version $VERSION_VALUE" >&2
  exit 1
fi
if [ "${TAG+x}" = x ]; then
  case "$TAG" in
    v*) TAG_VERSION=${TAG#v} ;;
    *) TAG_VERSION=$TAG ;;
  esac
  [ "$TAG_VERSION" = "$VERSION_VALUE" ] || {
    echo "TAG=$TAG does not match plist version $VERSION_VALUE" >&2
    exit 1
  }
fi

# build-app.sh is the sole app-bundle builder; invoke it from the repository root.
"$ROOT/scripts/build-app.sh" >/dev/null

[ -d "$APP_DIR" ] || { echo "missing built app: $APP_DIR" >&2; exit 1; }
APP_PLIST="$APP_DIR/Contents/Info.plist"
APP_EXECUTABLE="$APP_DIR/Contents/MacOS/UsageMonitorApp"
[ -f "$APP_PLIST" ] || { echo "missing app plist: $APP_PLIST" >&2; exit 1; }
[ -x "$APP_EXECUTABLE" ] || { echo "missing app executable: $APP_EXECUTABLE" >&2; exit 1; }
[ "$(plist_value CFBundleName "$APP_PLIST")" = QuotaRosette ] || exit 1
[ "$(plist_value CFBundlePackageType "$APP_PLIST")" = APPL ] || exit 1
[ "$(plist_value CFBundleExecutable "$APP_PLIST")" = UsageMonitorApp ] || exit 1
[ "$(plist_value CFBundleIconFile "$APP_PLIST")" = QuotaRosette.icns ] || exit 1
[ -s "$APP_DIR/Contents/Resources/QuotaRosette.icns" ] || exit 1
[ -s "$APP_DIR/Contents/Resources/LICENSE" ] || exit 1
[ -s "$APP_DIR/Contents/Resources/THIRD_PARTY_NOTICES.md" ] || exit 1
[ "$(plist_value CFBundleShortVersionString "$APP_PLIST")" = "$VERSION_VALUE" ] || exit 1
[ "$(plist_value CFBundleVersion "$APP_PLIST")" = 1 ] || exit 1
[ "$(plist_value LSMinimumSystemVersion "$APP_PLIST")" = 13.0 ] || exit 1

HOST_ARCH=$(uname -m)
case "$HOST_ARCH" in
  arm64) ARCH=arm64 ;;
  x86_64) ARCH=x86_64 ;;
  *) echo "unsupported host architecture: $HOST_ARCH" >&2; exit 1 ;;
esac
FILE_OUTPUT=$(/usr/bin/file "$APP_EXECUTABLE")
case "$FILE_OUTPUT" in
  *universal*) echo "universal app binaries are not allowed: $FILE_OUTPUT" >&2; exit 1 ;;
esac
printf '%s\n' "$FILE_OUTPUT" | /usr/bin/grep -Eq "$ARCH" || {
  echo "app executable is not $ARCH: $FILE_OUTPUT" >&2
  exit 1
}
/usr/bin/codesign --verify --deep --strict "$APP_DIR"
SIGNATURE=$(/usr/bin/codesign -dv --verbose=4 "$APP_DIR" 2>&1 || true)
printf '%s\n' "$SIGNATURE"
printf '%s\n' "$SIGNATURE" | /usr/bin/grep -q 'Signature=adhoc' || {
  echo "app is not ad-hoc signed" >&2
  exit 1
}

DIST_DIR="$ROOT/dist"
ZIP="$DIST_DIR/$APP_NAME-v$VERSION_VALUE-macos-$ARCH-adhoc.zip"
CHECKSUM="$ZIP.sha256"
rm -f "$ZIP" "$CHECKSUM"
/usr/bin/ditto -c -k --keepParent --sequesterRsrc "$APP_DIR" "$ZIP"
ZIP_NAME=$(basename "$ZIP")
CHECKSUM_NAME=$(basename "$CHECKSUM")
(
  cd "$DIST_DIR"
  /usr/bin/shasum -a 256 "$ZIP_NAME" > "$CHECKSUM_NAME"
  /usr/bin/shasum -a 256 -c "$CHECKSUM_NAME"
)
printf '%s\n' "$ZIP" "$CHECKSUM"
