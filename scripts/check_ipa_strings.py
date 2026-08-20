#!/usr/bin/env python3
"""
检查 IPA 包中字符串的可见性
用于验证字符串是否以明文形式存储在 IPA 中
"""

import os
import sys
import zipfile
import subprocess
from pathlib import Path
from typing import List, Set


def extract_ipa_strings(ipa_path: str) -> Set[str]:
    """从 IPA 文件中提取所有字符串"""
    strings = set()
    
    if not os.path.exists(ipa_path):
        print(f"❌ IPA 文件不存在: {ipa_path}")
        return strings
    
    print(f"📦 正在分析 IPA 文件: {ipa_path}")
    
    # 创建临时目录
    temp_dir = Path("/tmp/ipa_analysis")
    temp_dir.mkdir(exist_ok=True)
    
    try:
        # 解压 IPA 文件
        print("📂 正在解压 IPA 文件...")
        with zipfile.ZipFile(ipa_path, 'r') as zip_ref:
            zip_ref.extractall(temp_dir)
        
        # 查找 App.framework/App 二进制文件
        app_binary = None
        for root, dirs, files in os.walk(temp_dir):
            for file in files:
                if file == "App" and "App.framework" in root:
                    app_binary = Path(root) / file
                    break
            if app_binary:
                break
        
        if not app_binary or not app_binary.exists():
            print("⚠️  未找到 App.framework/App 二进制文件")
            print("   可能的原因：")
            print("   1. IPA 文件格式不正确")
            print("   2. Flutter 应用未正确编译")
            return strings
        
        print(f"✅ 找到二进制文件: {app_binary}")
        
        # 使用 strings 命令提取字符串
        print("🔍 正在提取字符串...")
        try:
            result = subprocess.run(
                ['strings', str(app_binary)],
                capture_output=True,
                text=True,
                timeout=60
            )
            
            if result.returncode == 0:
                extracted_strings = set(result.stdout.split('\n'))
                # 过滤掉空字符串和过短的字符串
                strings = {s for s in extracted_strings if len(s.strip()) > 3}
                print(f"✅ 成功提取 {len(strings)} 个字符串")
            else:
                print(f"⚠️  strings 命令执行失败: {result.stderr}")
                
        except FileNotFoundError:
            print("⚠️  未找到 'strings' 命令")
            print("   在 macOS 上，strings 命令应该可用")
            print("   如果不可用，请安装 Xcode Command Line Tools")
        except subprocess.TimeoutExpired:
            print("⏱️  提取字符串超时")
        
    except Exception as e:
        print(f"❌ 处理 IPA 文件时出错: {e}")
    finally:
        # 清理临时文件
        import shutil
        if temp_dir.exists():
            shutil.rmtree(temp_dir)
    
    return strings


def check_sensitive_strings(strings: Set[str], sensitive_keywords: List[str]) -> List[str]:
    """检查字符串中是否包含敏感关键词"""
    found_sensitive = []
    
    for keyword in sensitive_keywords:
        matching = [s for s in strings if keyword.lower() in s.lower()]
        if matching:
            found_sensitive.extend(matching[:10])  # 只显示前10个匹配项
    
    return found_sensitive


def main():
    """主函数"""
    if len(sys.argv) < 2:
        print("=" * 80)
        print("IPA 字符串可见性检查工具")
        print("=" * 80)
        print("\n用法:")
        print("  python3 check_ipa_strings.py <ipa_file_path> [output_dir]")
        print("\n参数说明:")
        print("  ipa_file_path  - IPA 文件路径（必需）")
        print("  output_dir     - 输出目录（可选，默认保存在 IPA 文件所在目录）")
        print("\n示例:")
        print("  python3 check_ipa_strings.py build/ios/ipa/YourApp.ipa")
        print("  python3 check_ipa_strings.py /path/to/YourApp.ipa")
        print("  python3 check_ipa_strings.py YourApp.ipa ./output")
        print("\n输出文件:")
        print("  结果将保存为: <ipa所在目录>/ipa_strings_analysis.txt")
        print("  或: <指定目录>/ipa_strings_analysis.txt")
        print("\n文件内容:")
        print("  - 敏感字符串列表")
        print("  - 所有提取的字符串（前1000个）")
        print("  - 统计信息")
        sys.exit(1)
    
    ipa_path = sys.argv[1]
    
    print("=" * 80)
    print("IPA 字符串可见性检查工具")
    print("=" * 80)
    print()
    
    # 提取字符串
    strings = extract_ipa_strings(ipa_path)
    
    if not strings:
        print("\n❌ 未能提取到字符串，请检查 IPA 文件是否正确")
        sys.exit(1)
    
    print(f"\n📊 统计信息:")
    print(f"   总字符串数量: {len(strings)}")
    
    # 检查敏感字符串
    sensitive_keywords = [
        'api_key', 'apikey', 'token', 'secret', 'password', 'passwd',
        'private_key', 'privatekey', 'encryption', 'encrypt',
        'database', 'db_url', 'connection', 'mongodb', 'mysql',
        'sk_live', 'sk_test', 'pk_live', 'pk_test',  # Stripe keys
        'firebase', 'google-services', 'adjust', 'amplitude',
        'aws_access', 'aws_secret', 's3_bucket',
        'jwt', 'bearer', 'authorization',
    ]
    
    print(f"\n🔍 检查敏感字符串...")
    sensitive_strings = check_sensitive_strings(strings, sensitive_keywords)
    
    if sensitive_strings:
        print(f"\n⚠️  发现 {len(sensitive_strings)} 个可能敏感的字符串:")
        print("-" * 80)
        for s in sensitive_strings[:20]:  # 只显示前20个
            # 截断过长的字符串
            display = s[:100] + "..." if len(s) > 100 else s
            print(f"  • {display}")
        if len(sensitive_strings) > 20:
            print(f"  ... 还有 {len(sensitive_strings) - 20} 个敏感字符串")
    else:
        print("✅ 未发现明显的敏感字符串（但这不意味着完全安全）")
    
    # 保存结果
    # 输出文件保存在 IPA 文件所在的目录
    output_file = Path(ipa_path).parent / "ipa_strings_analysis.txt"
    
    # 如果指定了输出目录参数
    if len(sys.argv) >= 3:
        output_dir = Path(sys.argv[2])
        if output_dir.is_dir():
            output_file = output_dir / "ipa_strings_analysis.txt"
        else:
            print(f"⚠️  指定的输出目录不存在: {output_dir}，将使用默认位置")
    
    try:
        print(f"\n💾 正在保存结果到: {output_file}")
        with open(output_file, 'w', encoding='utf-8') as f:
            f.write("IPA 字符串分析结果\n")
            f.write("=" * 80 + "\n\n")
            f.write(f"IPA 文件路径: {ipa_path}\n")
            f.write(f"分析时间: {__import__('datetime').datetime.now().strftime('%Y-%m-%d %H:%M:%S')}\n")
            f.write(f"总字符串数量: {len(strings)}\n\n")
            
            if sensitive_strings:
                f.write("=" * 80 + "\n")
                f.write("⚠️  敏感字符串列表\n")
                f.write("=" * 80 + "\n")
                for s in sensitive_strings:
                    f.write(f"{s}\n")
                f.write("\n")
            
            f.write("=" * 80 + "\n")
            f.write("所有提取的字符串（前1000个）\n")
            f.write("=" * 80 + "\n")
            f.write("注意：如果字符串数量超过1000个，只显示前1000个\n")
            f.write("可以使用 'strings' 命令提取完整列表\n\n")
            
            for i, s in enumerate(sorted(strings), 1):
                if i > 1000:
                    f.write(f"\n... 还有 {len(strings) - 1000} 个字符串未显示\n")
                    f.write(f"完整列表可以使用以下命令获取：\n")
                    f.write(f"  strings Payload/*/Frameworks/App.framework/App > all_strings.txt\n")
                    break
                f.write(f"{s}\n")
        
        print(f"✅ 结果已成功保存！")
        print(f"📁 文件位置: {output_file.absolute()}")
        print(f"📄 文件大小: {output_file.stat().st_size / 1024:.2f} KB")
        print(f"\n💡 查看结果:")
        print(f"   cat {output_file}")
        print(f"   或")
        print(f"   open {output_file}")
    except Exception as e:
        print(f"\n❌ 保存结果失败: {e}")
        import traceback
        traceback.print_exc()
    
    # 结论
    print("\n" + "=" * 80)
    print("结论:")
    print("=" * 80)
    print("✅ 字符串在 IPA 包中是以明文形式存储的")
    print("⚠️  任何人都可以使用 'strings' 命令提取这些字符串")
    print("🔒 建议对敏感字符串进行混淆或加密处理")
    print("\n详细的安全建议请参考: scripts/string_security_analysis.md")


if __name__ == '__main__':
    main()
