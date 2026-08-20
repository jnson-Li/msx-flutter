#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
项目验证脚本
检查项目中的常见问题：
1. 错误的导入路径
2. 缺失的文件
3. 其他常见错误
"""

import os
import re
from pathlib import Path

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(SCRIPT_DIR)
LIB_DIR = os.path.join(PROJECT_ROOT, "lib")

# 常见错误路径模式
ERROR_PATTERNS = [
    (r"package:msx/common/", "错误的 common/ 路径"),
    (r"import\s+['\"].*common/string_extension", "错误的 string_extension 导入"),
    (r"package:msx/common/string_extension", "错误的 string_extension 路径"),
]

def get_project_name():
    """获取项目包名"""
    pubspec = os.path.join(PROJECT_ROOT, "pubspec.yaml")
    if not os.path.exists(pubspec):
        return None
    with open(pubspec, 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip().startswith("name:"):
                return line.split(":")[1].strip()
    return None

PROJECT_NAME = get_project_name()

def check_import_paths():
    """检查导入路径"""
    print("🔍 检查导入路径...")
    errors = []
    
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"):
                continue
            
            file_path = os.path.join(root, file)
            try:
                with open(file_path, 'r', encoding='utf-8') as f:
                    content = f.read()
                
                # 检查错误模式
                for pattern, description in ERROR_PATTERNS:
                    matches = re.finditer(pattern, content)
                    for match in matches:
                        line_num = content[:match.start()].count('\n') + 1
                        errors.append({
                            'file': os.path.relpath(file_path, PROJECT_ROOT),
                            'line': line_num,
                            'description': description,
                            'content': match.group(0)
                        })
                
                # 检查 package: 路径是否存在
                package_pattern = rf"package:{PROJECT_NAME}/([^\s'\"]+)"
                for match in re.finditer(package_pattern, content):
                    rel_path = match.group(1)
                    full_path = os.path.join(LIB_DIR, rel_path)
                    if not os.path.exists(full_path):
                        line_num = content[:match.start()].count('\n') + 1
                        errors.append({
                            'file': os.path.relpath(file_path, PROJECT_ROOT),
                            'line': line_num,
                            'description': f"文件不存在: {rel_path}",
                            'content': match.group(0)
                        })
            except Exception as e:
                print(f"  ⚠️  读取文件失败: {file_path}, 错误: {e}")
    
    return errors

def main():
    print("=" * 60)
    print("  项目验证脚本")
    print("=" * 60)
    print()
    
    if not PROJECT_NAME:
        print("❌ 错误: 无法获取项目名称")
        return
    
    errors = check_import_paths()
    
    if errors:
        print(f"\n❌ 发现 {len(errors)} 个问题:\n")
        for i, error in enumerate(errors[:20], 1):  # 只显示前20个
            print(f"{i}. {error['file']}:{error['line']}")
            print(f"   {error['description']}")
            print(f"   {error['content']}")
            print()
        
        if len(errors) > 20:
            print(f"... 还有 {len(errors) - 20} 个问题未显示")
        
        print(f"\n💡 建议运行重构脚本修复这些问题:")
        print(f"   python3 scripts/refactor_full_flutter.py")
    else:
        print("✅ 未发现明显问题！")

if __name__ == "__main__":
    main()
