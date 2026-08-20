#!/usr/bin/env python3
"""
重置 iOS Xcode 项目的 UUID
直接替换 project.pbxproj 文件中的所有 UUID 为新的随机 UUID
先备份了一份，成功后，可以将备份的删除
"""
import re
import random
import sys
from pathlib import Path

def print_help():
    """打印帮助信息"""
    help_text = """
重置 iOS Xcode 项目的 UUID

用法:
    python3 reset_ios_uuid.py [选项] [project.pbxproj路径]

选项:
    -h, --help      显示此帮助信息

参数:
    project.pbxproj路径    可选，指定 project.pbxproj 文件的路径
                          如果不指定，默认使用: ios/Runner.xcodeproj/project.pbxproj

示例:
    python3 reset_ios_uuid.py
    python3 reset_ios_uuid.py ios/Runner.xcodeproj/project.pbxproj
    python3 reset_ios_uuid.py --help

说明:
    - 脚本会自动查找并替换 project.pbxproj 中的所有 UUID（24位十六进制）
    - 原文件会自动备份为 .backup 后缀
    - 所有文件引用和项目配置都会保留，只替换 UUID
    """
    print(help_text.strip())

def find_project_root():
    """自动查找项目根目录（包含 pubspec.yaml 或 ios 目录）"""
    # 首先尝试从脚本文件所在位置查找
    script_dir = Path(__file__).parent
    project_root_candidates = [
        script_dir.parent,  # scripts/ 的父目录（项目根目录）
        Path.cwd(),         # 当前工作目录
    ]
    
    # 向上查找，直到找到 pubspec.yaml 或 ios 目录
    for start_path in project_root_candidates:
        for path in [start_path] + list(start_path.parents):
            if (path / "pubspec.yaml").exists() or (path / "ios").exists():
                return path
    
    return Path.cwd()

def reset_ios_uuid(project_path=None):
    """重置 iOS 项目的 UUID"""
    if project_path is None:
        # 自动查找项目根目录
        project_root = find_project_root()
        project_path = project_root / "ios" / "Runner.xcodeproj" / "project.pbxproj"
    else:
        project_path = Path(project_path)
    
    # 如果是相对路径且不存在，尝试从项目根目录查找
    if not project_path.exists() and not project_path.is_absolute():
        project_root = find_project_root()
        potential_path = project_root / project_path
        if potential_path.exists():
            project_path = potential_path
    
    if not project_path.exists():
        print(f"❌ 错误：文件不存在 {project_path.absolute()}")
        print(f"   当前工作目录：{Path.cwd()}")
        print(f"   提示：请在项目根目录运行此脚本，或指定完整的文件路径")
        print(f"   示例：python3 scripts/reset_ios_uuid.py")
        print(f"   或：python3 scripts/reset_ios_uuid.py ios/Runner.xcodeproj/project.pbxproj")
        sys.exit(1)
    
    print(f"正在读取 {project_path}...")
    with open(project_path, 'r', encoding='utf-8') as f:
        content = f.read()
    
    # 找到所有的 UUID（24 位十六进制字符）
    uuid_pattern = r'[0-9A-F]{24}'
    uuids = set(re.findall(uuid_pattern, content))
    
    print(f"找到 {len(uuids)} 个 UUID")
    
    # 为每个 UUID 生成新的随机 UUID
    uuid_map = {}
    for old_uuid in uuids:
        # 生成新的 24 位十六进制 UUID
        new_uuid = ''.join(random.choices('0123456789ABCDEF', k=24))
        uuid_map[old_uuid] = new_uuid
    
    # 替换所有 UUID
    print("正在替换 UUID...")
    for old_uuid, new_uuid in uuid_map.items():
        content = content.replace(old_uuid, new_uuid)
    
    # 备份原文件
    backup_path = project_path.with_suffix('.pbxproj.backup')
    print(f"备份原文件到 {backup_path}...")
    with open(backup_path, 'w', encoding='utf-8') as f:
        with open(project_path, 'r', encoding='utf-8') as original:
            f.write(original.read())
    
    # 写入新文件
    print(f"写入新文件 {project_path}...")
    with open(project_path, 'w', encoding='utf-8') as f:
        f.write(content)
    
    print(f"✅ UUID 重置完成！")
    print(f"   - 替换了 {len(uuid_map)} 个 UUID")
    print(f"   - 备份文件：{backup_path}")
    print(f"   - 示例 UUID 替换：{list(uuid_map.items())[0][0]} -> {list(uuid_map.items())[0][1]}")

if __name__ == "__main__":
    if len(sys.argv) > 1:
        arg = sys.argv[1]
        if arg in ['-h', '--help']:
            print_help()
            sys.exit(0)
        else:
            reset_ios_uuid(arg)
    else:
        reset_ios_uuid()

