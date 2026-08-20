#!/bin/bash
# 从 IPA 文件中提取字符串的便捷脚本

set -euo pipefail

echo "=========================================="
echo "IPA 字符串提取工具"
echo "=========================================="

# 检查参数
if [ $# -lt 1 ]; then
    echo "用法: $0 <ipa_file_path> [output_file]"
    echo ""
    echo "参数说明:"
    echo "  ipa_file_path  - IPA 文件路径（必需）"
    echo "  output_file    - 输出文件路径（可选，默认：ipa_strings.txt）"
    echo ""
    echo "示例:"
    echo "  $0 build/ios/ipa/YourApp.ipa"
    echo "  $0 YourApp.ipa output_strings.txt"
    echo ""
    exit 1
fi

IPA_FILE="$1"
OUTPUT_FILE="${2:-ipa_strings.txt}"

# 检查 IPA 文件是否存在
if [ ! -f "$IPA_FILE" ]; then
    echo "❌ 错误: IPA 文件不存在: $IPA_FILE"
    exit 1
fi

echo "IPA 文件: $IPA_FILE"
echo "输出文件: $OUTPUT_FILE"
echo ""

# 创建临时目录
TEMP_DIR=$(mktemp -d)
echo "📂 临时目录: $TEMP_DIR"
echo ""

# 清理函数
cleanup() {
    echo ""
    echo "🧹 清理临时文件..."
    rm -rf "$TEMP_DIR"
    echo "✅ 清理完成"
}

# 注册清理函数
trap cleanup EXIT

# 解压 IPA 文件
echo "=========================================="
echo "步骤 1: 解压 IPA 文件"
echo "=========================================="
echo "正在解压: $IPA_FILE"

if unzip -q "$IPA_FILE" -d "$TEMP_DIR"; then
    echo "✅ 解压成功"
else
    echo "❌ 解压失败"
    exit 1
fi

# 查找 App.framework/App 二进制文件
echo ""
echo "=========================================="
echo "步骤 2: 查找二进制文件"
echo "=========================================="

APP_BINARY=$(find "$TEMP_DIR" -path "*/App.framework/App" -type f | head -1)

if [ -z "$APP_BINARY" ]; then
    echo "⚠️  未找到 App.framework/App 文件"
    echo "   尝试查找其他二进制文件..."
    
    # 查找所有可能的二进制文件
    APP_BINARY=$(find "$TEMP_DIR/Payload" -name "*.app" -type d | head -1)
    if [ -n "$APP_BINARY" ]; then
        APP_BINARY="$APP_BINARY/$(basename "$APP_BINARY" .app)"
        if [ ! -f "$APP_BINARY" ]; then
            echo "❌ 未找到可用的二进制文件"
            exit 1
        fi
    else
        echo "❌ 未找到应用二进制文件"
        exit 1
    fi
fi

echo "✅ 找到二进制文件: $APP_BINARY"
echo ""

# 检查 strings 命令是否可用
if ! command -v strings &> /dev/null; then
    echo "❌ 错误: 未找到 'strings' 命令"
    echo ""
    echo "解决方案:"
    echo "  1. macOS: 安装 Xcode Command Line Tools"
    echo "     xcode-select --install"
    echo ""
    echo "  2. Linux: 安装 binutils"
    echo "     sudo apt-get install binutils  # Debian/Ubuntu"
    echo "     sudo yum install binutils       # CentOS/RHEL"
    exit 1
fi

# 提取字符串
echo "=========================================="
echo "步骤 3: 提取字符串"
echo "=========================================="
echo "正在提取字符串（这可能需要几分钟）..."

# 使用 strings 命令提取字符串
if strings "$APP_BINARY" > "$OUTPUT_FILE" 2>/dev/null; then
    # 统计结果
    TOTAL_LINES=$(wc -l < "$OUTPUT_FILE" | tr -d ' ')
    FILE_SIZE=$(du -h "$OUTPUT_FILE" | cut -f1)
    
    echo "✅ 提取完成！"
    echo ""
    echo "=========================================="
    echo "提取结果统计"
    echo "=========================================="
    echo "输出文件: $OUTPUT_FILE"
    echo "总行数: $TOTAL_LINES"
    echo "文件大小: $FILE_SIZE"
    echo ""
    
    # 显示前20行作为预览
    echo "前20行预览:"
    echo "----------------------------------------"
    head -20 "$OUTPUT_FILE"
    echo "----------------------------------------"
    echo ""
    
    if [ "$TOTAL_LINES" -gt 20 ]; then
        echo "💡 查看完整内容:"
        echo "   cat $OUTPUT_FILE"
        echo "   或"
        echo "   less $OUTPUT_FILE"
        echo ""
    fi
    
    # 搜索敏感字符串
    echo "=========================================="
    echo "敏感字符串检查"
    echo "=========================================="
    
    SENSITIVE_KEYWORDS=("api_key" "token" "secret" "password" "private_key" "encryption")
    FOUND_SENSITIVE=false
    
    for keyword in "${SENSITIVE_KEYWORDS[@]}"; do
        COUNT=$(grep -i "$keyword" "$OUTPUT_FILE" | wc -l | tr -d ' ')
        if [ "$COUNT" -gt 0 ]; then
            if [ "$FOUND_SENSITIVE" = false ]; then
                echo "⚠️  发现可能敏感的字符串:"
                FOUND_SENSITIVE=true
            fi
            echo "  - $keyword: $COUNT 个匹配"
        fi
    done
    
    if [ "$FOUND_SENSITIVE" = false ]; then
        echo "✅ 未发现明显的敏感字符串"
    fi
    
    echo ""
    echo "=========================================="
    echo "✅ 完成！"
    echo "=========================================="
    echo "字符串已保存到: $OUTPUT_FILE"
    echo ""
    echo "💡 提示:"
    echo "  - 查看完整内容: cat $OUTPUT_FILE"
    echo "  - 搜索特定字符串: grep 'keyword' $OUTPUT_FILE"
    echo "  - 分页查看: less $OUTPUT_FILE"
    
else
    echo "❌ 提取失败"
    exit 1
fi
