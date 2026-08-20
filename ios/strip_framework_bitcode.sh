#!/bin/bash
# 移除第三方 Framework 中的 bitcode（Apple 自 Xcode 14 起不再接受含 bitcode 的可执行文件）
# 用法:
#   ./ios/strip_framework_bitcode.sh                    # 处理源码中的 DXRisk.xcframework
#   ./ios/strip_framework_bitcode.sh <binary_path>      # 处理指定二进制

set -e

strip_if_needed() {
  local binary="$1"
  if [ ! -f "$binary" ]; then
    return 0
  fi
  if otool -l "$binary" 2>/dev/null | grep -q "__LLVM"; then
    echo "Stripping bitcode: $binary"
    xcrun bitcode_strip -r "$binary" -o "${binary}.tmp"
    mv "${binary}.tmp" "$binary"
  fi
}

if [ -n "$1" ]; then
  strip_if_needed "$1"
  exit 0
fi

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
XCFRAMEWORK="$SCRIPT_DIR/MSX/DXRisk/DXRisk.xcframework"

for slice in ios-arm64 ios-arm64_x86_64-simulator; do
  strip_if_needed "$XCFRAMEWORK/$slice/DXRisk.framework/DXRisk"
done

echo "✅ DXRisk bitcode 检查完成"
