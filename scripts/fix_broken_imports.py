#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
修复项目中的错误导入路径
"""

import os
import re
from pathlib import Path

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(SCRIPT_DIR)
LIB_DIR = os.path.join(PROJECT_ROOT, "lib")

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
NEW_PREFIX = "msx"

def find_file_by_name(filename, start_dir):
    """在目录中查找文件"""
    for root, _, files in os.walk(start_dir):
        if filename in files:
            rel_path = os.path.relpath(os.path.join(root, filename), LIB_DIR).replace("\\", "/")
            return rel_path
    return None

def fix_path(rel_path):
    """修复路径"""
    # 路径映射规则
    path_mappings = [
        ("biz/", f"{NEW_PREFIX}_biz/"),
        ("wallets/", f"{NEW_PREFIX}_wallets/"),
        ("extension/", f"{NEW_PREFIX}_extension/"),
        ("user_center/", f"{NEW_PREFIX}_user_center/"),
        ("preferences_setting/", f"{NEW_PREFIX}_preferences_setting/"),
        ("spot_funds_history/", f"{NEW_PREFIX}_spot_funds_history/"),
        ("transfer/", f"{NEW_PREFIX}_transfer/"),
        ("common/", f"{NEW_PREFIX}_common/"),
    ]
    
    # 尝试每个映射规则
    for old_prefix, new_prefix in path_mappings:
        if rel_path.startswith(old_prefix):
            filename = os.path.basename(rel_path)
            dir_part = os.path.dirname(rel_path)
            
            # 替换目录部分
            new_dir = dir_part.replace(old_prefix, new_prefix, 1)
            
            # 处理文件名
            if filename == "index.dart":
                # 查找可能的 index 文件
                target_dir = os.path.join(LIB_DIR, new_dir)
                if os.path.exists(target_dir):
                    # 尝试多种可能的文件名
                    possible_names = [
                        f"{NEW_PREFIX}_index.dart",
                        f"{NEW_PREFIX}_{os.path.basename(new_dir)}_index.dart",  # 如 msx_futures_index.dart
                        f"{os.path.basename(new_dir)}_index.dart",  # 如 futures_index.dart
                    ]
                    for name in possible_names:
                        found = find_file_by_name(name, target_dir)
                        if found:
                            return found
            else:
                # 如果文件名还没有前缀，添加前缀
                if not filename.startswith(f"{NEW_PREFIX}_"):
                    new_filename = f"{NEW_PREFIX}_{filename}"
                else:
                    new_filename = filename
                
                new_path = os.path.join(new_dir, new_filename).replace("\\", "/")
                full_path = os.path.join(LIB_DIR, new_path)
                if os.path.exists(full_path):
                    return new_path
    
    return None

def fix_file(file_path):
    """修复文件中的导入路径"""
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()
        
        original_content = content
        changed = False
        
        # 匹配 package: 路径
        pattern = rf"package:{PROJECT_NAME}/([^\s'\"]+)"
        
        def replace_path(match):
            nonlocal changed
            full_match = match.group(0)
            rel_path = match.group(1)
            
            # 检查路径是否存在
            full_check_path = os.path.join(LIB_DIR, rel_path)
            if os.path.exists(full_check_path):
                return full_match
            
            # 尝试修复路径
            fixed_path = fix_path(rel_path)
            if fixed_path:
                changed = True
                return f"package:{PROJECT_NAME}/{fixed_path}"
            
            return full_match
        
        content = re.sub(pattern, replace_path, content)
        
        if changed:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(content)
            return True
    except Exception as e:
        print(f"  ⚠️  处理文件失败: {file_path}, 错误: {e}")
    
    return False

def main():
    print("=" * 60)
    print("  修复项目中的错误导入路径")
    print("=" * 60)
    print()
    
    if not PROJECT_NAME:
        print("❌ 错误: 无法获取项目名称")
        return
    
    fixed_count = 0
    
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"):
                continue
            
            file_path = os.path.join(root, file)
            if fix_file(file_path):
                fixed_count += 1
    
    print(f"✅ 修复完成，共修复了 {fixed_count} 个文件。")

if __name__ == "__main__":
    main()
