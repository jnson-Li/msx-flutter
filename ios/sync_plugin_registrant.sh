#!/bin/bash
# Flutter 默认将 GeneratedPluginRegistrant 生成到 ios/Runner/，
# 而 MSX 原生宿主工程引用的是 ios/MSX/ 下的同名文件。
# 每次 flutter pub get 后需运行此脚本同步。

set -e

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
SRC="$SCRIPT_DIR/Runner/GeneratedPluginRegistrant.h"
SRC_M="$SCRIPT_DIR/Runner/GeneratedPluginRegistrant.m"
DEST="$SCRIPT_DIR/MSX"

if [ ! -f "$SRC" ] || [ ! -f "$SRC_M" ]; then
  echo "错误: 未找到 Runner/GeneratedPluginRegistrant.*，请先运行 flutter pub get"
  exit 1
fi

cp "$SRC" "$DEST/GeneratedPluginRegistrant.h"
cp "$SRC_M" "$DEST/GeneratedPluginRegistrant.m"
echo "✅ 已同步 GeneratedPluginRegistrant 到 MSX/"
