#!/bin/sh
set -eu

ROOT=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
CONFIGURATION=${CONFIGURATION:-release}
APP_NAME="QuotaRosette"
APP_DIR="$ROOT/dist/$APP_NAME.app"
CONTENTS="$APP_DIR/Contents"
MACOS="$CONTENTS/MacOS"
ICONS_SRC="$ROOT/Resources/Icons"
ICONS_DST="$CONTENTS/Resources/Icons"
APP_ICON_SRC="$ROOT/Resources/Brand/QuotaRosette.icns"
RESOURCES_DST="$CONTENTS/Resources"

# 菜单栏中心图标：两份 provider 识别资产和一份项目自有 relay mask。
# 64px 供 renderScale = 4 的离屏合成使用，缺了会退化成放大 32px 的发虚线条。
ICON_NAMES="openai-blossom-template relay-template claude-template"
ICON_SIZES="16 20 32 64"

cd "$ROOT"
swift build -c "$CONFIGURATION" --product UsageMonitorApp
BIN_DIR=$(swift build -c "$CONFIGURATION" --show-bin-path)

rm -rf "$APP_DIR"
mkdir -p "$MACOS" "$CONTENTS/Resources" "$ICONS_DST"
cp "$BIN_DIR/UsageMonitorApp" "$MACOS/UsageMonitorApp"
cp "$ROOT/Resources/Info.plist" "$CONTENTS/Info.plist"
cp "$APP_ICON_SRC" "$RESOURCES_DST/QuotaRosette.icns"
cp "$ROOT/LICENSE" "$RESOURCES_DST/LICENSE"
cp "$ROOT/THIRD_PARTY_NOTICES.md" "$RESOURCES_DST/THIRD_PARTY_NOTICES.md"
chmod 755 "$MACOS/UsageMonitorApp"

for name in $ICON_NAMES; do
  for size in $ICON_SIZES; do
    cp "$ICONS_SRC/$name-$size.png" "$ICONS_DST/$name-$size.png"
  done
done

# 打包后校验：每个菜单栏图标必须存在、非空，且带 alpha 通道。
missing=0
for name in $ICON_NAMES; do
  for size in $ICON_SIZES; do
    file="$ICONS_DST/$name-$size.png"
    if [ ! -s "$file" ]; then
      echo "missing or empty bundled icon: $file" >&2
      missing=$((missing + 1))
      continue
    fi
    alpha=$(/usr/bin/sips -g hasAlpha "$file" | /usr/bin/awk '/hasAlpha/ { print $2 }')
    if [ "$alpha" != "yes" ]; then
      echo "bundled icon lacks alpha channel: $file" >&2
      missing=$((missing + 1))
    fi
  done
done
if [ "$missing" -ne 0 ]; then
  echo "icon verification failed: $missing problem(s)" >&2
  exit 1
fi
echo "verified $(ls "$ICONS_DST" | wc -l | tr -d ' ') bundled icons in $ICONS_DST"

for resource in QuotaRosette.icns LICENSE THIRD_PARTY_NOTICES.md; do
  if [ ! -s "$RESOURCES_DST/$resource" ]; then
    echo "missing or empty bundled resource: $RESOURCES_DST/$resource" >&2
    exit 1
  fi
done
ICON_FILE=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "$CONTENTS/Info.plist")
if [ "$ICON_FILE" != "QuotaRosette.icns" ]; then
  echo "unexpected CFBundleIconFile: $ICON_FILE" >&2
  exit 1
fi

/usr/bin/codesign --force --deep --sign - "$APP_DIR"

printf '%s
' "$APP_DIR"
