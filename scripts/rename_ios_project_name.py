#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""
iOS 项目重命名脚本：将 MXCM 重命名为 MSX（工程名 / target / 源码目录）。

不修改 Bundle Identifier。

用法：
  python3 scripts/rename_ios_project_name.py --yes
"""

import os
import re
import shutil
import subprocess
import sys
from pathlib import Path

# 配置
OLD_NAME = "MXCM"
NEW_NAME = "MSX"
# 脚本在 scripts 目录，需要指向 ios 目录
SCRIPT_DIR = Path(__file__).parent.absolute()
PROJECT_ROOT = SCRIPT_DIR.parent
IOS_DIR = PROJECT_ROOT / "ios"

def print_step(step, message):
    """打印步骤信息"""
    print(f"\n[{step}] {message}")

def replace_in_file(file_path, old_text, new_text, is_regex=False):
    """在文件中替换文本"""
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()
        
        if is_regex:
            new_content = re.sub(old_text, new_text, content)
        else:
            new_content = content.replace(old_text, new_text)
        
        if new_content != content:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(new_content)
            return True
        return False
    except Exception as e:
        print(f"  警告: 处理文件 {file_path} 时出错: {e}")
        return False

def rename_directory(old_path, new_path):
    """重命名目录"""
    try:
        if os.path.exists(old_path):
            # 如果目标目录已存在，先删除它
            if os.path.exists(new_path):
                print(f"  警告: 目标目录 {os.path.basename(new_path)} 已存在，正在删除...")
                shutil.rmtree(new_path)
                print(f"  ✓ 已删除旧的目标目录")
            
            os.rename(old_path, new_path)
            print(f"  ✓ 重命名目录: {os.path.basename(old_path)} -> {os.path.basename(new_path)}")
            return True
        else:
            print(f"  跳过: 源目录 {os.path.basename(old_path)} 不存在")
    except Exception as e:
        print(f"  ✗ 重命名目录失败 {old_path}: {e}")
    return False

def rename_file(old_path, new_path):
    """重命名文件"""
    try:
        if os.path.exists(old_path):
            # 如果目标文件已存在，先删除它
            if os.path.exists(new_path):
                print(f"  警告: 目标文件 {os.path.basename(new_path)} 已存在，正在删除...")
                os.remove(new_path)
                print(f"  ✓ 已删除旧的目标文件")
            
            os.rename(old_path, new_path)
            print(f"  ✓ 重命名文件: {os.path.basename(old_path)} -> {os.path.basename(new_path)}")
            return True
        else:
            print(f"  跳过: 源文件 {os.path.basename(old_path)} 不存在")
    except Exception as e:
        print(f"  ✗ 重命名文件失败 {old_path}: {e}")
    return False

def parse_args():
    import argparse
    parser = argparse.ArgumentParser(description=f"将 iOS 工程 {OLD_NAME} 重命名为 {NEW_NAME}")
    parser.add_argument("--yes", action="store_true", help="跳过确认提示")
    parser.add_argument("--skip-flutter-setup", action="store_true", default=True,
                        help="不自动执行 flutter clean / pub get / pod install（默认跳过）")
    return parser.parse_args()


def main():
    args = parse_args()
    print("=" * 60)
    print("iOS 项目重命名脚本")
    print(f"将 '{OLD_NAME}' 重命名为 '{NEW_NAME}'")
    print("=" * 60)
    
    # 检查 ios 目录是否存在
    if not IOS_DIR.exists():
        print(f"\n错误: 找不到 ios 目录: {IOS_DIR}")
        print("请确保在项目根目录下运行此脚本")
        sys.exit(1)
    
    # 检查是否已经重命名过
    new_xcodeproj = IOS_DIR / f"{NEW_NAME}.xcodeproj"
    old_xcodeproj = IOS_DIR / f"{OLD_NAME}.xcodeproj"
    
    if new_xcodeproj.exists() and not old_xcodeproj.exists():
        print(f"\n⚠️  检测到项目可能已经重命名过（{NEW_NAME}.xcodeproj 存在，{OLD_NAME}.xcodeproj 不存在）")
        if not args.yes:
            print("操作已取消（需要 --yes 才会在已重命名状态下继续）")
            sys.exit(0)
        print("  已指定 --yes，继续执行")
    
    # 检查是否完全没有重命名过
    if not old_xcodeproj.exists() and not new_xcodeproj.exists():
        print(f"\n错误: 找不到 {OLD_NAME}.xcodeproj 或 {NEW_NAME}.xcodeproj")
        print("请确保在正确的项目目录下运行此脚本")
        sys.exit(1)
    
    # 步骤 1: 重命名主要目录和文件
    print_step(1, "重命名主要目录和文件")
    
    # 重命名 MXCM.xcodeproj -> MSX.xcodeproj
    old_xcodeproj = IOS_DIR / f"{OLD_NAME}.xcodeproj"
    new_xcodeproj = IOS_DIR / f"{NEW_NAME}.xcodeproj"
    rename_directory(old_xcodeproj, new_xcodeproj)
    
    # 重命名 MXCM.xcworkspace -> MSX.xcworkspace
    old_xcworkspace = IOS_DIR / f"{OLD_NAME}.xcworkspace"
    new_xcworkspace = IOS_DIR / f"{NEW_NAME}.xcworkspace"
    rename_directory(old_xcworkspace, new_xcworkspace)
    
    # 重命名 MXCM/ -> MSX/
    old_runner_dir = IOS_DIR / OLD_NAME
    new_runner_dir = IOS_DIR / NEW_NAME
    rename_directory(old_runner_dir, new_runner_dir)
    
    # 步骤 2: 重命名 Runner 目录内的文件
    print_step(2, "重命名 Runner 目录内的文件")
    
    runner_dir = new_runner_dir if os.path.exists(new_runner_dir) else old_runner_dir
    
    # 重命名 MXCM.entitlements -> MSX.entitlements
    old_entitlements = runner_dir / f"{OLD_NAME}.entitlements"
    new_entitlements = runner_dir / f"{NEW_NAME}.entitlements"
    rename_file(old_entitlements, new_entitlements)
    
    # 重命名 MXCM-Bridging-Header.h -> MSX-Bridging-Header.h
    old_bridging = runner_dir / f"{OLD_NAME}-Bridging-Header.h"
    new_bridging = runner_dir / f"{NEW_NAME}-Bridging-Header.h"
    rename_file(old_bridging, new_bridging)
    
    # 步骤 3: 修改 project.pbxproj 文件
    print_step(3, "修改 Xcode 项目文件 (project.pbxproj)")
    
    pbxproj_file = new_xcodeproj / "project.pbxproj" if os.path.exists(new_xcodeproj) else old_xcodeproj / "project.pbxproj"
    
    if os.path.exists(pbxproj_file):
        # 替换各种 Runner 引用
        # 注意：顺序很重要，先替换长的、具体的，再替换短的、通用的
        replacements = [
            # Target 名称和产品名称
            (f'name = {OLD_NAME}Tests;', f'name = {NEW_NAME}Tests;'),
            (f'name = {OLD_NAME};', f'name = {NEW_NAME};'),
            (f'productName = {OLD_NAME}Tests;', f'productName = {NEW_NAME}Tests;'),
            (f'productName = {OLD_NAME};', f'productName = {NEW_NAME};'),
            (f'remoteInfo = {OLD_NAME};', f'remoteInfo = {NEW_NAME};'),
            # 文件路径
            (f'CODE_SIGN_ENTITLEMENTS = {OLD_NAME}/{OLD_NAME}.entitlements', 
             f'CODE_SIGN_ENTITLEMENTS = {NEW_NAME}/{NEW_NAME}.entitlements'),
            (f'SWIFT_OBJC_BRIDGING_HEADER = "{OLD_NAME}/{OLD_NAME}-Bridging-Header.h"',
             f'SWIFT_OBJC_BRIDGING_HEADER = "{NEW_NAME}/{NEW_NAME}-Bridging-Header.h"'),
            # 文件组路径（path = Runner;）
            (f'path = {OLD_NAME}Tests;', f'path = {NEW_NAME}Tests;'),
            (f'path = {OLD_NAME};', f'path = {NEW_NAME};'),
            # TEST_HOST 中的可执行文件路径
            (f'/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{OLD_NAME}";', f'/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{NEW_NAME}";'),
            (f'/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{OLD_NAME}', f'/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/{NEW_NAME}'),
            # Bundle Identifier 中的 RunnerTests
            (f'com.example.flutterJc.{OLD_NAME}Tests', f'com.example.flutterJc.{NEW_NAME}Tests'),
            (f'/{OLD_NAME}/', f'/{NEW_NAME}/'),
            # 产品名称
            (f'{OLD_NAME}Tests.xctest', f'{NEW_NAME}Tests.xctest'),
            (f'{OLD_NAME}.app', f'{NEW_NAME}.app'),
            (f'{OLD_NAME}.entitlements', f'{NEW_NAME}.entitlements'),
            (f'{OLD_NAME}-Bridging-Header.h', f'{NEW_NAME}-Bridging-Header.h'),
            # These source paths also cover quoted and unquoted INFOPLIST_FILE values.
            (f'{OLD_NAME}/Info.plist', f'{NEW_NAME}/Info.plist'),
            (f'{OLD_NAME}/Info-Store.plist', f'{NEW_NAME}/Info-Store.plist'),
            (f'{OLD_NAME}Tests.swift', f'{NEW_NAME}Tests.swift'),
            # Pods 相关
            (f'Pods-{OLD_NAME}Tests', f'Pods-{NEW_NAME}Tests'),
            (f'Pods_{OLD_NAME}Tests', f'Pods_{NEW_NAME}Tests'),
            (f'Pods-{OLD_NAME}', f'Pods-{NEW_NAME}'),
            (f'Pods_{OLD_NAME}', f'Pods_{NEW_NAME}'),
            # 注释（文件组名称）
            (f'/* {OLD_NAME}Tests */', f'/* {NEW_NAME}Tests */'),
            (f'/* {OLD_NAME} */', f'/* {NEW_NAME} */'),
            (f'/* {OLD_NAME}Tests.swift', f'/* {NEW_NAME}Tests.swift'),
            (f'/* {OLD_NAME}Tests.xctest', f'/* {NEW_NAME}Tests.xctest'),
        ]
        
        for old, new in replacements:
            replace_in_file(pbxproj_file, old, new)
        
        print(f"  ✓ 已更新 {pbxproj_file.name}")
    
    # 步骤 4: 修改 Podfile
    print_step(4, "修改 Podfile")
    
    podfile = IOS_DIR / "Podfile"
    if os.path.exists(podfile):
        replace_in_file(podfile, f"project '{OLD_NAME}'", f"project '{NEW_NAME}'")
        replace_in_file(podfile, f"target '{OLD_NAME}'", f"target '{NEW_NAME}'")
        replace_in_file(podfile, f"target '{OLD_NAME}Tests'", f"target '{NEW_NAME}Tests'")
        print(f"  ✓ 已更新 Podfile")
    
    # 步骤 5: 修改 workspace 文件
    print_step(5, "修改 workspace 文件")
    
    workspace_file = new_xcworkspace / "contents.xcworkspacedata" if os.path.exists(new_xcworkspace) else old_xcworkspace / "contents.xcworkspacedata"
    if os.path.exists(workspace_file):
        replace_in_file(workspace_file, f"{OLD_NAME}.xcodeproj", f"{NEW_NAME}.xcodeproj")
        print(f"  ✓ 已更新 workspace 文件")
    
    # 步骤 6: 修改 xcscheme 文件
    print_step(6, "修改 xcscheme 文件")
    
    xcodeproj_dir = new_xcodeproj if os.path.exists(new_xcodeproj) else old_xcodeproj
    xcshareddata = xcodeproj_dir / "xcshareddata" / "xcschemes"
    if os.path.exists(xcshareddata):
        # 重命名 scheme 文件
        old_scheme = xcshareddata / f"{OLD_NAME}.xcscheme"
        new_scheme = xcshareddata / f"{NEW_NAME}.xcscheme"
        
        # 如果旧 scheme 存在，先备份内容（用于后续创建 Runner scheme）
        old_scheme_content = ""
        if os.path.exists(old_scheme):
            with open(old_scheme, 'r', encoding='utf-8') as f:
                old_scheme_content = f.read()
            rename_file(old_scheme, new_scheme)
        
        # 更新所有 scheme 文件内容（包括新创建的 MSX scheme）
        for scheme_file in xcshareddata.glob("*.xcscheme"):
            replace_in_file(scheme_file, f"{OLD_NAME}.app", f"{NEW_NAME}.app")
            replace_in_file(scheme_file, f"{OLD_NAME}Tests.xctest", f"{NEW_NAME}Tests.xctest")
            replace_in_file(scheme_file, f'BlueprintName = "{OLD_NAME}"', f'BlueprintName = "{NEW_NAME}"')
            replace_in_file(scheme_file, f'BlueprintName = "{OLD_NAME}Tests"', f'BlueprintName = "{NEW_NAME}Tests"')
            replace_in_file(scheme_file, f"container:{OLD_NAME}.xcodeproj", f"container:{NEW_NAME}.xcodeproj")
            print(f"  ✓ 已更新 {scheme_file.name}")
        
        # 为 Flutter 兼容性创建 Runner scheme（指向 MSX target）
        runner_scheme = xcshareddata / "Runner.xcscheme"
        if not os.path.exists(runner_scheme):
            template_scheme = new_scheme if os.path.exists(new_scheme) else None
            scheme_content = ""
            
            if template_scheme and os.path.exists(template_scheme):
                with open(template_scheme, 'r', encoding='utf-8') as f:
                    scheme_content = f.read()
            elif old_scheme_content:
                scheme_content = old_scheme_content
                scheme_content = scheme_content.replace(f"{OLD_NAME}.app", f"{NEW_NAME}.app")
                scheme_content = scheme_content.replace(f"{OLD_NAME}Tests.xctest", f"{NEW_NAME}Tests.xctest")
                scheme_content = scheme_content.replace(f'BlueprintName = "{OLD_NAME}"', f'BlueprintName = "{NEW_NAME}"')
                scheme_content = scheme_content.replace(f'BlueprintName = "{OLD_NAME}Tests"', f'BlueprintName = "{NEW_NAME}Tests"')
                scheme_content = scheme_content.replace(f"container:{OLD_NAME}.xcodeproj", f"container:{NEW_NAME}.xcodeproj")
            
            if scheme_content:
                with open(runner_scheme, 'w', encoding='utf-8') as f:
                    f.write(scheme_content)
                print(f"  ✓ 已创建 Runner.xcscheme（Flutter 兼容性，指向 {NEW_NAME} target）")
            else:
                print("  ⚠️  无法创建 Runner.xcscheme：找不到模板内容")
    
    # 步骤 7: 修改 RunnerTests
    print_step(7, "修改 RunnerTests")
    
    old_tests_dir = IOS_DIR / f"{OLD_NAME}Tests"
    new_tests_dir = IOS_DIR / f"{NEW_NAME}Tests"
    if os.path.exists(old_tests_dir):
        rename_directory(old_tests_dir, new_tests_dir)
        
        # 修改测试文件中的引用
        test_file = new_tests_dir / f"{OLD_NAME}Tests.swift"
        if os.path.exists(test_file):
            new_test_file = new_tests_dir / f"{NEW_NAME}Tests.swift"
            rename_file(test_file, new_test_file)
            
            # 更新测试文件内容
            if os.path.exists(new_test_file):
                replace_in_file(new_test_file, f"import {OLD_NAME}", f"import {NEW_NAME}")
                replace_in_file(new_test_file, f"class {OLD_NAME}Tests", f"class {NEW_NAME}Tests")
    
    # 步骤 8: 修改 Flutter 相关配置文件
    print_step(8, "修改 Flutter 相关配置文件")
    
    flutter_dir = IOS_DIR / "Flutter"
    if os.path.exists(flutter_dir):
        # 修改 Debug.xcconfig 和 Release.xcconfig
        for config_file in [flutter_dir / "Debug.xcconfig", flutter_dir / "Release.xcconfig"]:
            if os.path.exists(config_file):
                replace_in_file(config_file, f"{OLD_NAME}/", f"{NEW_NAME}/")
                replace_in_file(config_file, f"Pods-{OLD_NAME}", f"Pods-{NEW_NAME}")
                print(f"  ✓ 已更新 {config_file.name}")
    
    # 步骤 9: 验证主清单及工程实际引用的 Store 清单。
    print_step(9, "检查应用清单")
    if pbxproj_file.is_file():
        project_text = pbxproj_file.read_text()
        names = ["Info.plist"]
        if "Info-Store.plist" in project_text or "Release-Store" in project_text:
            names.append("Info-Store.plist")
        for name in names:
            if not (runner_dir / name).is_file():
                raise FileNotFoundError(f"缺少应用清单：{runner_dir / name}")
            if f"{OLD_NAME}/{name}" in project_text:
                raise ValueError(f"Xcode 工程还引用旧清单路径：{OLD_NAME}/{name}")
            if f"{NEW_NAME}/{name}" not in project_text:
                raise ValueError(f"Xcode 工程缺少应用清单路径：{NEW_NAME}/{name}")
            print(f"  ✓ {name} 已随应用目录迁移")

    # 步骤 10: 清理和验证
    print_step(10, "清理和验证")
    
    # 验证关键文件是否存在
    verification_errors = []
    
    if not os.path.exists(new_xcodeproj):
        verification_errors.append(f"  ✗ {NEW_NAME}.xcodeproj 不存在")
    else:
        print(f"  ✓ {NEW_NAME}.xcodeproj 存在")
    
    if not os.path.exists(new_xcworkspace):
        print(f"  ⚠️  {NEW_NAME}.xcworkspace 不存在（可在 pod install 后生成）")
    else:
        print(f"  ✓ {NEW_NAME}.xcworkspace 存在")
    
    if not os.path.exists(new_runner_dir):
        verification_errors.append(f"  ✗ {NEW_NAME}/ 目录不存在")
    else:
        print(f"  ✓ {NEW_NAME}/ 目录存在")
    
    # 验证 scheme 文件
    xcodeproj_dir = new_xcodeproj if os.path.exists(new_xcodeproj) else old_xcodeproj
    xcshareddata = xcodeproj_dir / "xcshareddata" / "xcschemes"
    if os.path.exists(xcshareddata):
        msx_scheme = xcshareddata / f"{NEW_NAME}.xcscheme"
        runner_scheme = xcshareddata / "Runner.xcscheme"
        
        if os.path.exists(msx_scheme):
            print(f"  ✓ {NEW_NAME}.xcscheme 存在")
        else:
            verification_errors.append(f"  ✗ {NEW_NAME}.xcscheme 不存在")
        
        if os.path.exists(runner_scheme):
            print("  ✓ Runner.xcscheme (Flutter 兼容) 存在")
        else:
            print("  ⚠️  Runner.xcscheme (Flutter 兼容) 不存在")
    
    # 验证 Podfile
    podfile = IOS_DIR / "Podfile"
    if os.path.exists(podfile):
        with open(podfile, 'r', encoding='utf-8') as f:
            podfile_content = f.read()
            if f"project '{NEW_NAME}'" in podfile_content and f"target '{NEW_NAME}'" in podfile_content:
                print(f"  ✓ Podfile 已正确更新")
            else:
                verification_errors.append(f"  ✗ Podfile 可能未正确更新")
    
    print("\n" + "=" * 60)
    if verification_errors:
        print("重命名完成，但发现以下问题：")
        for error in verification_errors:
            print(error)
        print("=" * 60)
    else:
        print("重命名完成！所有验证通过。")
        print("=" * 60)
    print("\n接下来需要执行以下步骤：")
    print("1. 运行: cd ios && pod deintegrate")
    print("2. 运行: LANG=en_US.UTF-8 pod install")
    print("3. 在 Xcode 中打开 MSX.xcworkspace")
    print("4. 检查项目设置，确保所有引用都正确")
    print("5. 清理构建: Product -> Clean Build Folder")
    print("6. 重新构建项目")
    print("\n重要提示：")
    print("- 已创建 Runner.xcscheme 用于 Flutter 兼容性")
    print("- Bundle Identifier 不会被本脚本修改")
    print("\n注意：如果遇到问题，请检查：")
    print("- Bundle Identifier 是否正确")
    print("- Code Signing 设置")
    print("- 所有文件引用路径")
    print("- Scheme 配置是否正确")
    
    # 步骤 11: 可选 Flutter 清理和 Pod 安装
    if args.skip_flutter_setup:
        print_step(11, "跳过自动 flutter/pod（使用 --skip-flutter-setup 默认开启）")
        print("  请稍后手动执行 flutter pub get 与 pod install")
        print("\n" + "=" * 60)
        print("所有步骤完成！")
        print("=" * 60)
        return

    print_step(11, "执行 Flutter 清理和 Pod 安装")
    
    import subprocess
    
    # 切换到项目根目录
    os.chdir(PROJECT_ROOT)
    
    # 执行 puro flutter clean
    print("  执行: puro flutter clean")
    try:
        result = subprocess.run(
            ["puro", "flutter", "clean"],
            cwd=PROJECT_ROOT,
            capture_output=True,
            text=True,
            timeout=300
        )
        if result.returncode == 0:
            print("  ✓ flutter clean 执行成功")
        else:
            print(f"  ⚠️  flutter clean 执行失败: {result.stderr}")
    except FileNotFoundError:
        print("  ⚠️  puro 命令未找到，跳过 flutter clean")
    except subprocess.TimeoutExpired:
        print("  ⚠️  flutter clean 执行超时")
    except Exception as e:
        print(f"  ⚠️  flutter clean 执行出错: {e}")
    
    # 执行 puro flutter pub get
    print("  执行: puro flutter pub get")
    try:
        result = subprocess.run(
            ["puro", "flutter", "pub", "get"],
            cwd=PROJECT_ROOT,
            capture_output=True,
            text=True,
            timeout=300
        )
        if result.returncode == 0:
            print("  ✓ flutter pub get 执行成功")
        else:
            print(f"  ⚠️  flutter pub get 执行失败: {result.stderr}")
    except FileNotFoundError:
        print("  ⚠️  puro 命令未找到，跳过 flutter pub get")
    except subprocess.TimeoutExpired:
        print("  ⚠️  flutter pub get 执行超时")
    except Exception as e:
        print(f"  ⚠️  flutter pub get 执行出错: {e}")
    
    # 切换到 ios 目录并执行 pod install
    print("  执行: cd ios && pod install")
    try:
        # 设置环境变量以避免编码问题
        env = os.environ.copy()
        env['LANG'] = 'en_US.UTF-8'
        
        result = subprocess.run(
            ["pod", "install"],
            cwd=IOS_DIR,
            capture_output=True,
            text=True,
            timeout=600,
            env=env
        )
        if result.returncode == 0:
            print("  ✓ pod install 执行成功")
        else:
            print(f"  ⚠️  pod install 执行失败")
            print(f"     错误信息: {result.stderr[:500]}")  # 只显示前500个字符
            print("     请手动运行: cd ios && LANG=en_US.UTF-8 pod install")
    except FileNotFoundError:
        print("  ⚠️  pod 命令未找到，请确保已安装 CocoaPods")
        print("     请手动运行: cd ios && pod install")
    except subprocess.TimeoutExpired:
        print("  ⚠️  pod install 执行超时")
        print("     请手动运行: cd ios && pod install")
    except Exception as e:
        print(f"  ⚠️  pod install 执行出错: {e}")
        print("     请手动运行: cd ios && pod install")
    
    print("\n" + "=" * 60)
    print("所有步骤完成！")
    print("=" * 60)

if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        print("\n\n操作已取消")
        sys.exit(1)
    except Exception as e:
        print(f"\n\n错误: {e}")
        import traceback
        traceback.print_exc()
        sys.exit(1)
