#!/usr/bin/env python3
"""
分析 IPA 提取的字符串与项目代码中的字符串匹配率
"""

import sys
import json
from pathlib import Path
from typing import Set, Dict, List, Tuple
from collections import defaultdict


def load_ipa_strings(file_path: str) -> Set[str]:
    """从 IPA 提取的字符串文件中加载字符串"""
    strings = set()
    
    try:
        with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
            for line in f:
                line = line.strip()
                if line and len(line) > 2:  # 过滤掉太短的字符串
                    strings.add(line)
        print(f"✅ 从 IPA 文件加载了 {len(strings)} 个字符串")
    except FileNotFoundError:
        print(f"❌ 文件不存在: {file_path}")
        return set()
    except Exception as e:
        print(f"❌ 读取文件失败: {e}")
        return set()
    
    return strings


def load_project_strings(json_file: str) -> Dict[str, Set[str]]:
    """从项目字符串 JSON 文件中加载字符串"""
    class_strings = {}
    
    try:
        with open(json_file, 'r', encoding='utf-8') as f:
            data = json.load(f)
        
        # 合并所有类的字符串
        all_strings = set()
        for class_name, strings in data.items():
            class_strings[class_name] = set(strings)
            all_strings.update(strings)
        
        print(f"✅ 从项目文件加载了 {len(all_strings)} 个唯一字符串（来自 {len(class_strings)} 个类）")
        return class_strings, all_strings
        
    except FileNotFoundError:
        print(f"❌ 文件不存在: {json_file}")
        return {}, set()
    except Exception as e:
        print(f"❌ 读取文件失败: {e}")
        return {}, set()


def normalize_string(s: str) -> str:
    """标准化字符串用于比较"""
    # 移除前后空白
    s = s.strip()
    # 统一转义字符
    s = s.replace('\\n', '\n').replace('\\t', '\t').replace('\\r', '\r')
    s = s.replace('\\"', '"').replace("\\'", "'")
    return s


def calculate_match_rate(ipa_strings: Set[str], project_strings: Set[str]) -> Tuple[float, Set[str], Set[str], Set[str]]:
    """计算匹配率"""
    # 标准化字符串
    ipa_normalized = {normalize_string(s) for s in ipa_strings if len(s.strip()) > 2}
    project_normalized = {normalize_string(s) for s in project_strings if len(s.strip()) > 2}
    
    # 找到匹配的字符串
    matched = ipa_normalized & project_normalized
    
    # 只在 IPA 中存在的字符串（可能是编译生成的）
    only_in_ipa = ipa_normalized - project_normalized
    
    # 只在项目中存在的字符串（可能被优化掉了）
    only_in_project = project_normalized - ipa_normalized
    
    # 计算匹配率
    if len(ipa_normalized) > 0:
        match_rate = (len(matched) / len(ipa_normalized)) * 100
    else:
        match_rate = 0.0
    
    return match_rate, matched, only_in_ipa, only_in_project


def find_string_in_classes(string: str, class_strings: Dict[str, Set[str]]) -> List[str]:
    """查找字符串出现在哪些类中"""
    matching_classes = []
    normalized_string = normalize_string(string)
    
    for class_name, strings in class_strings.items():
        normalized_class_strings = {normalize_string(s) for s in strings}
        if normalized_string in normalized_class_strings:
            matching_classes.append(class_name)
    
    return matching_classes


def analyze_strings(ipa_file: str, project_json_file: str, output_file: str = None):
    """分析字符串匹配情况"""
    print("=" * 80)
    print("字符串匹配率分析")
    print("=" * 80)
    print()
    
    # 加载数据
    print("📂 加载数据...")
    ipa_strings = load_ipa_strings(ipa_file)
    
    if not ipa_strings:
        print("❌ 无法加载 IPA 字符串，退出")
        return
    
    class_strings, all_project_strings = load_project_strings(project_json_file)
    
    if not all_project_strings:
        print("❌ 无法加载项目字符串，退出")
        return
    
    print()
    
    # 计算匹配率
    print("🔍 分析匹配情况...")
    match_rate, matched, only_in_ipa, only_in_project = calculate_match_rate(
        ipa_strings, all_project_strings
    )
    
    # 显示统计信息
    print()
    print("=" * 80)
    print("统计结果")
    print("=" * 80)
    print(f"IPA 中的字符串总数: {len(ipa_strings):,}")
    print(f"项目中的字符串总数: {len(all_project_strings):,}")
    print(f"匹配的字符串数量: {len(matched):,}")
    print(f"只在 IPA 中的字符串: {len(only_in_ipa):,}")
    print(f"只在项目中的字符串: {len(only_in_project):,}")
    print()
    print(f"📊 匹配率: {match_rate:.2f}%")
    print()
    
    # 分析只在 IPA 中的字符串（可能是编译生成的）
    print("=" * 80)
    print("只在 IPA 中的字符串（前50个）")
    print("=" * 80)
    print("这些字符串可能是：")
    print("  - 编译时生成的字符串")
    print("  - 第三方库的字符串")
    print("  - Flutter 框架的字符串")
    print("  - 系统库的字符串")
    print()
    
    sorted_only_ipa = sorted(only_in_ipa, key=len, reverse=True)[:50]
    for i, s in enumerate(sorted_only_ipa, 1):
        display = s[:100] + "..." if len(s) > 100 else s
        print(f"{i:3d}. {display}")
    
    if len(only_in_ipa) > 50:
        print(f"\n... 还有 {len(only_in_ipa) - 50} 个字符串未显示")
    
    print()
    
    # 分析只在项目中的字符串（可能被优化掉了）
    print("=" * 80)
    print("只在项目中的字符串（前50个）")
    print("=" * 80)
    print("这些字符串可能是：")
    print("  - 被编译器优化掉了")
    print("  - 条件编译未包含的代码")
    print("  - 未使用的字符串")
    print()
    
    sorted_only_project = sorted(only_in_project, key=len, reverse=True)[:50]
    for i, s in enumerate(sorted_only_project, 1):
        display = s[:100] + "..." if len(s) > 100 else s
        print(f"{i:3d}. {display}")
    
    if len(only_in_project) > 50:
        print(f"\n... 还有 {len(only_in_project) - 50} 个字符串未显示")
    
    print()
    
    # 分析匹配的字符串（按类分组）
    print("=" * 80)
    print("匹配的字符串分析（按类）")
    print("=" * 80)
    
    # 统计每个类匹配了多少字符串
    class_match_count = defaultdict(int)
    class_match_strings = defaultdict(list)
    
    for string in matched:
        classes = find_string_in_classes(string, class_strings)
        for class_name in classes:
            class_match_count[class_name] += 1
            if len(class_match_strings[class_name]) < 10:  # 每个类只保存前10个
                class_match_strings[class_name].append(string)
    
    # 按匹配数量排序
    sorted_classes = sorted(class_match_count.items(), key=lambda x: x[1], reverse=True)
    
    print(f"\n匹配字符串最多的前20个类：")
    print("-" * 80)
    for i, (class_name, count) in enumerate(sorted_classes[:20], 1):
        print(f"{i:2d}. {class_name}: {count} 个匹配")
    
    print()
    
    # 敏感字符串检查
    print("=" * 80)
    print("敏感字符串检查")
    print("=" * 80)
    
    sensitive_keywords = [
        'api_key', 'apikey', 'token', 'secret', 'password', 'passwd',
        'private_key', 'privatekey', 'encryption', 'encrypt',
        'database', 'db_url', 'connection', 'mongodb', 'mysql',
        'sk_live', 'sk_test', 'pk_live', 'pk_test',
        'firebase', 'google-services', 'adjust', 'amplitude',
        'aws_access', 'aws_secret', 's3_bucket',
        'jwt', 'bearer', 'authorization',
    ]
    
    sensitive_in_ipa = []
    sensitive_in_project = []
    
    for keyword in sensitive_keywords:
        for s in only_in_ipa:
            if keyword.lower() in s.lower():
                sensitive_in_ipa.append(s)
                break
        
        for s in all_project_strings:
            if keyword.lower() in s.lower():
                sensitive_in_project.append(s)
                break
    
    if sensitive_in_ipa:
        print(f"⚠️  在 IPA 中发现 {len(sensitive_in_ipa)} 个可能敏感的字符串：")
        for s in sensitive_in_ipa[:20]:
            display = s[:100] + "..." if len(s) > 100 else s
            print(f"  - {display}")
    else:
        print("✅ IPA 中未发现明显的敏感字符串")
    
    print()
    
    # 保存详细报告
    if output_file:
        print(f"💾 保存详细报告到: {output_file}")
        
        report = {
            "summary": {
                "ipa_strings_count": len(ipa_strings),
                "project_strings_count": len(all_project_strings),
                "matched_count": len(matched),
                "only_in_ipa_count": len(only_in_ipa),
                "only_in_project_count": len(only_in_project),
                "match_rate": match_rate
            },
            "matched_strings": sorted(list(matched))[:1000],  # 只保存前1000个
            "only_in_ipa": sorted(list(only_in_ipa))[:1000],
            "only_in_project": sorted(list(only_in_project))[:1000],
            "class_match_stats": dict(sorted_classes[:100]),
            "sensitive_strings": {
                "in_ipa": sensitive_in_ipa[:100],
                "in_project": list(sensitive_in_project)[:100]
            }
        }
        
        with open(output_file, 'w', encoding='utf-8') as f:
            json.dump(report, f, ensure_ascii=False, indent=2)
        
        print("✅ 报告已保存")
    
    print()
    print("=" * 80)
    print("分析完成")
    print("=" * 80)


def main():
    """主函数"""
    if len(sys.argv) < 3:
        print("用法: python3 analyze_string_match.py <ipa_strings_file> <project_strings_json> [output_report]")
        print()
        print("参数说明:")
        print("  ipa_strings_file      - 从 IPA 提取的字符串文件（如：my_strings.txt）")
        print("  project_strings_json  - 项目字符串 JSON 文件（如：flutter_strings_output.json）")
        print("  output_report         - 输出报告文件（可选，默认：string_match_report.json）")
        print()
        print("示例:")
        print("  python3 analyze_string_match.py my_strings.txt flutter_strings_output.json")
        print("  python3 analyze_string_match.py my_strings.txt flutter_strings_output.json report.json")
        sys.exit(1)
    
    ipa_file = sys.argv[1]
    project_file = sys.argv[2]
    output_file = sys.argv[3] if len(sys.argv) > 3 else "string_match_report.json"
    
    # 检查文件是否存在
    if not Path(ipa_file).exists():
        print(f"❌ IPA 字符串文件不存在: {ipa_file}")
        print("   请先使用以下命令提取字符串：")
        print(f"   ./scripts/extract_strings_from_ipa.sh YourApp.ipa {ipa_file}")
        sys.exit(1)
    
    if not Path(project_file).exists():
        print(f"❌ 项目字符串文件不存在: {project_file}")
        print("   请先使用以下命令扫描项目字符串：")
        print(f"   python3 scripts/string_work_flutter.py")
        sys.exit(1)
    
    analyze_strings(ipa_file, project_file, output_file)


if __name__ == '__main__':
    main()
