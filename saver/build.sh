#!/bin/bash
# 編譯並安裝螢幕保護程式到 ~/Library/Screen Savers
set -e
cd "$(dirname "$0")"
SAVER="$HOME/Library/Screen Savers/海洋 卡通風格001.saver"
rm -rf "$SAVER"
mkdir -p "$SAVER/Contents/MacOS" "$SAVER/Contents/Resources"
cp Info.plist "$SAVER/Contents/Info.plist"
cp ../ocean.html "$SAVER/Contents/Resources/ocean.html"
swiftc -O -parse-as-library -emit-library -module-name OceanSaver OceanSaverView.swift \
  -framework ScreenSaver -framework WebKit -o "$SAVER/Contents/MacOS/OceanSaver"
codesign -s - --force "$SAVER"
echo "已安裝：$SAVER"
