#!/bin/bash

# 用户行为日志解密脚本
# 用法: ./decrypt.sh [加密文件路径]

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

echo "======================================"
echo "  用户行为日志解密工具"
echo "======================================"
echo ""

# 检查参数
if [ $# -eq 0 ]; then
    echo "自动查找最新加密文件..."
    dart "$SCRIPT_DIR/decrypt_user_behavior_logs.dart"
else
    echo "解密指定文件: $1"
    dart "$SCRIPT_DIR/decrypt_user_behavior_logs.dart" --input "$1"
fi

echo ""
echo "======================================"
echo "  解密完成"
echo "======================================"

