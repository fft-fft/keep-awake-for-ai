#!/bin/bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/KeepAwake.app"
VERSION="$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "$ROOT/Support/Info.plist")"
DIST="$ROOT/dist"
STAGE="$DIST/dmg"
DMG="$DIST/KeepAwake-${VERSION}.dmg"
VOL="Keep Awake"

if [[ ! -d "$APP" ]]; then
  echo "KeepAwake.app is missing. Run make first." >&2
  exit 1
fi

rm -rf "$STAGE"
mkdir -p "$STAGE"
cp -R "$APP" "$STAGE/KeepAwake.app"
ln -s /Applications "$STAGE/Applications"
cat > "$STAGE/安装说明.txt" <<'EOF'
Keep Awake

1. 把 KeepAwake.app 拖到 Applications（应用程序）文件夹。
2. 打开「应用程序」里的 Keep Awake。它只出现在屏幕顶部菜单栏，没有 Dock 图标。
3. 如果系统提示无法打开，请在访达里右键 KeepAwake.app，选择「打开」，再确认一次。
4. 打开面板后，第一屏顶部标签右侧可以直接在中文和 English 之间切换。

需要 macOS 14 或更新。Apple Silicon 和 Intel Mac 都可以用。

---

1. Drag KeepAwake.app into the Applications folder.
2. Open Keep Awake from Applications. It appears only in the menu bar at the top of the screen, with no Dock icon.
3. If macOS says it cannot be opened, right-click KeepAwake.app in Finder, choose Open, and confirm once more.
4. After opening the panel, the first screen has 中文 and English at the top, to the right of the tabs.

Needs macOS 14 or later. Apple Silicon and Intel Macs are both supported.
EOF

rm -f "$DMG"
hdiutil create \
  -volname "$VOL" \
  -srcfolder "$STAGE" \
  -ov \
  -format UDZO \
  "$DMG"

echo "$DMG"
