#!/bin/bash
# 編譯並安裝到 ~/Applications/海洋 卡通風格001.app（需要 Xcode Command Line Tools）
set -e
cd "$(dirname "$0")"
APP="$HOME/Applications/海洋 卡通風格001.app"
pkill -f "MacOS/Ocean001" 2>/dev/null || true
mkdir -p "$APP/Contents/MacOS" "$APP/Contents/Resources"
cp Info.plist "$APP/Contents/Info.plist"
cp ocean.html "$APP/Contents/Resources/ocean.html"
swiftc -O main.swift -o "$APP/Contents/MacOS/Ocean001"
codesign -s - --force "$APP"
open "$APP"
echo "已安裝並啟動：$APP"
