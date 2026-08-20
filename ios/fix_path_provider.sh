#!/bin/bash

# 修复 path_provider_foundation 模块问题的脚本
# 这个脚本会在每次构建后自动修复 GeneratedPluginRegistrant.m 文件

GENERATED_FILE="MSX/GeneratedPluginRegistrant.m"

if [ ! -f "$GENERATED_FILE" ]; then
    echo "错误: 找不到 $GENERATED_FILE"
    exit 1
fi

# 修复导入语句
sed -i '' 's/#if __has_include(<path_provider_foundation\/PathProviderPlugin.h>)/\/\/ path_provider_foundation is a pure Dart plugin, no native code needed\
\/\/ #if __has_include(<path_provider_foundation\/PathProviderPlugin.h>)/' "$GENERATED_FILE"
sed -i '' 's/#import <path_provider_foundation\/PathProviderPlugin.h>/\/\/ #import <path_provider_foundation\/PathProviderPlugin.h>/' "$GENERATED_FILE"
sed -i '' 's/@import path_provider_foundation;/\/\/ @import path_provider_foundation;/' "$GENERATED_FILE"
sed -i '' 's/#endif/\/\/ #endif/' "$GENERATED_FILE" | head -1

# 修复注册代码
sed -i '' 's/\[PathProviderPlugin registerWithRegistrar:\[registry registrarForPlugin:@"PathProviderPlugin"\]\];/\/\/ path_provider_foundation is a pure Dart plugin, no native registration needed\
  \/\/ [PathProviderPlugin registerWithRegistrar:[registry registrarForPlugin:@"PathProviderPlugin"]];/' "$GENERATED_FILE"

echo "✅ 已修复 path_provider_foundation 问题"
