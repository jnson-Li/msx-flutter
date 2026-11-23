#!/usr/bin/env python3
"""

Flutter 资源文件重组和混淆脚本

========================================
功能概述
========================================

本脚本提供两个主要功能：
一、修改 asset 目录结构（重组资源文件）
二、修改资源的 hash 值（混淆图片和 JSON）

========================================
功能一：资源文件重组
========================================

1. 扫描 pubspec.yaml 中配置的所有资源文件
 2. 将所有资源文件移动到 assets/ominImage/ 目录
3. 统一文件名格式：
   - 如果文件名不是以 ASSET_BRAND 开头，添加 "{ASSET_BRAND}_" 前缀
   - 处理重名问题（添加 _数字 后缀）
4. 删除原文件（重组完成后）
 5. 更新 pubspec.yaml（只保留 assets/ominImage/）
6. 生成路径映射文件（scripts/image_path_mapping.json）
7. 自动替换项目中的引用（字符串路径和常量引用）
8. 运行 generate_assets.dart 生成新的常量

文件处理分类：
- 会被重组和重命名的文件（不改 hash）：
  * .riv  - Rive 动画文件
  * .js   - JavaScript 文件
  * .html - HTML 文件
  * .mp4  - 视频文件
  * 其他非图片/JSON 的资源文件

- 会被重组、重命名并修改 hash 的文件：
  * 图片文件（.png, .jpg, .jpeg, .webp, .gif, .bmp, .svg）
  * .json - JSON 配置文件

========================================
功能二：资源文件 hash 混淆
========================================

只对图片和 JSON 文件进行 hash 修改：

1. 图片文件混淆：
   - 位图（PNG, JPG, WEBP 等）：微调亮度、对比度，添加轻微噪点
   - SVG：添加不可见注释
   - 保持视觉效果不变，但 MD5 值改变
   - 透明通道完全保持不变

2. JSON 文件混淆：
   - 在文件末尾追加空格（最安全的方式）
   - 不修改 JSON 数据结构，不影响解析和遍历 Key 的业务逻辑

【处理时机说明】
Hash 混淆（添加噪点）需要显式指定 --obfuscate 参数，脚本会自动判断执行模式：

执行模式1：只混淆（assets/ominImage/ 目录已存在）
- 跳过重组步骤
- 直接扫描 imageRes 目录中的图片和 JSON 文件
- 对每个文件进行 hash 混淆
- 不会重新移动或重命名文件

执行模式2：重组并混淆（assets/ominImage/ 目录不存在）
执行流程：
1. 重组阶段（reorganize_images）
   - 复制文件到 imageRes
   - 删除旧文件
   - 清理空文件夹
   ↓
2. 更新 pubspec.yaml
   ↓
3. 替换项目引用
   ↓
4. 清理旧的常量类
   ↓
5. Hash 混淆阶段（obfuscate_images_after_reorganize）
   - 扫描 imageRes 目录中的图片和 JSON 文件
   - 对每个文件进行 hash 混淆
   - 添加噪点的具体位置：obfuscate_bitmap_image() 函数第 344-348 行

默认配置：
- 亮度调整范围: (-0.01, 0.01)
- 对比度调整范围: (-0.01, 0.01)
- 噪点强度: 1（0-2，非常轻微）
- 是否添加噪点: True

注意：
- 如果不指定 --obfuscate，只会重组文件，不会修改 hash 值
- 添加噪点只对非透明像素进行处理，透明通道完全保持不变
- 脚本会自动检测 assets/ominImage/ 目录是否存在，决定执行模式
- 混淆完成后会自动删除图片资源备份（assets_backup 目录和 image_obfuscate_mapping.json）

========================================
使用说明
========================================

【步骤 1】安装依赖
pip3 install -r scripts/requirements.txt
或
pip3 install Pillow numpy

【步骤 2】预览模式（不实际修改，查看将要执行的操作）
python3 scripts/obfuscate_images.py --dry-run

【步骤 3】执行资源重组
python3 scripts/obfuscate_images.py

执行后会：
1. 扫描所有资源文件
2. 移动到 imageRes 目录并重命名
3. 询问是否继续更新 pubspec.yaml 和替换引用
4. 如果确认，会自动：
   - 更新 pubspec.yaml
   - 替换项目中的引用
   - 运行 generate_assets.dart 生成新常量

【步骤 4】对图片和 JSON 进行 hash 混淆（可选）

有两种使用方式：

方式1：只混淆已重组的文件（推荐）
如果文件已经重组过（assets/ominImage/ 目录已存在），只想修改 hash 值：
python3 scripts/obfuscate_images.py --obfuscate

此命令会：
- 跳过重组步骤（不会重新移动或重命名文件）
- 只对 assets/ominImage/ 目录中的图片和 JSON 文件进行 hash 混淆
- 修改 MD5 值但保持视觉效果不变
- 混淆完成后自动删除图片资源备份（assets_backup 目录和 image_obfuscate_mapping.json）

方式2：重组并混淆（首次使用）
如果文件还没有重组，需要先重组再混淆：
python3 scripts/obfuscate_images.py --obfuscate

此命令会：
- 先执行重组（移动文件到 assets/ominImage/ 并重命名）
- 然后执行混淆（修改 hash 值）
- 混淆完成后自动删除图片资源备份（assets_backup 目录和 image_obfuscate_mapping.json）

注意：
- 脚本会自动检测 assets/ominImage/ 目录是否存在
- 如果目录存在，只执行混淆；如果不存在，先重组再混淆

如果运行后发现某些常量引用错误（如类名已替换但常量名未替换），可以运行：
python3 scripts/obfuscate_images.py --fix-constants

此命令会：
- 重新读取 path_mapping.json
- 重新运行常量替换逻辑
- 修复所有未正确映射的常量引用
- 不会重组文件，只修复引用

【步骤 5】根据报错信息修复常量引用（如果编译时出现错误）

如果编译时出现 "Member not found" 错误，可以使用此功能自动修复：

方式1：直接传入报错信息
python3 scripts/obfuscate_images.py --fix-from-errors "报错信息..."

示例：
python3 scripts/obfuscate_images.py --fix-from-errors "lib/widgets/item_choose_dialog.dart:207:6: Error: Member not found: 'assetSvgCommonCircleSelected'."

方式2：从文件读取报错信息（推荐）
1. 将报错信息保存到文件，例如 errors.txt
2. 运行：
python3 scripts/obfuscate_images.py --fix-from-errors @errors.txt

示例：
# 将 Flutter 编译错误保存到 errors.txt
flutter analyze > errors.txt 2>&1
# 或者手动复制报错信息到 errors.txt

# 然后运行修复命令
python3 scripts/obfuscate_images.py --fix-from-errors @errors.txt

方式3：预览模式（不实际修改）
python3 scripts/obfuscate_images.py --fix-from-errors @errors.txt --dry-run

此功能会：
- 自动解析报错信息，提取文件路径、行号、常量名
- 从 ASSETS_DART_FILE 中查找对应的新常量名
- 支持模糊匹配（处理常量名变化，如添加 ASSET_BRAND 前缀）
- 自动替换项目中的常量引用（支持同一行和跨行格式）
- 优先匹配非 Dark 版本的常量（如果原常量不是 Dark）

常见问题：
- 如果发现 "Member not found" 错误，通常是常量名需要添加 ASSET_BRAND 前缀
- 运行 --fix-constants 可以自动修复这些问题（通过扫描所有文件）
- 运行 --fix-from-errors 可以根据具体报错信息精确修复（更高效）

【步骤 6】恢复文件（如果需要）
python3 scripts/obfuscate_images.py --restore

注意：重组后原文件已删除，恢复需要从 Git 等版本控制系统恢复

========================================
参数说明
========================================

--dry-run          预览模式，不实际修改文件
--restore          从备份恢复文件
--obfuscate        对图片和 JSON 进行 hash 混淆
                   如果 assets/ominImage/ 目录已存在：只执行混淆（不重组）
                   如果 assets/ominImage/ 目录不存在：先重组再混淆
--fix-constants    仅重新运行常量替换逻辑，修复常量引用（不重组文件）
                   适用于：类名已替换但常量名未替换的情况
                   适用于：常量名变化（如需要添加 ASSET_BRAND 前缀）的情况
                   需要先运行重组功能生成 path_mapping.json
                   通过扫描所有 Dart 文件来检测和修复错误（全量扫描）
--fix-from-errors  根据报错信息修复常量引用（高效模式）
                   适用于：编译时出现 "Member not found" 错误的情况
                   可以传入报错信息文本，或使用 @errors.txt 从文件读取
                   只修复报错信息中提到的具体错误（精确修复）
                   支持模糊匹配，自动查找对应的新常量名
                   示例：
                   python3 scripts/obfuscate_images.py --fix-from-errors "报错信息..."
                   python3 scripts/obfuscate_images.py --fix-from-errors @errors.txt
--pattern PATTERN  只处理包含指定字符串的文件名
# （已移除）--brightness/--contrast/--noise/--no-*：当前未接入实际混淆配置，避免误导先下线

========================================
工作流程
========================================

1. 重组阶段：
   assets/home/icon.png → assets/ominImage/{ASSET_BRAND}_icon.png
   assets/rive/animation.riv → assets/ominImage/{ASSET_BRAND}_animation.riv
   assets/web3/jc-dapp-min.js → assets/ominImage/{ASSET_BRAND}_jc-dapp-min.js

2. 更新配置：
   pubspec.yaml: 移除所有旧目录，只保留 assets/ominImage/

3. 生成新常量：
   运行 generate_assets.dart 生成 ImageResAsset 类

4. 修复常量引用：
   如果编译时出现 "Member not found" 错误，可以使用 --fix-from-errors 自动修复
   支持从报错信息中提取错误并自动匹配对应的新常量名

4. 替换引用：
   'assets/home/icon.png' → 'assets/ominImage/{ASSET_BRAND}_icon.png'
   HomeAsset.assetPngIcon → ImageResAsset.assetPngIcon

5. 混淆阶段（可选）：
   只对图片和 JSON 文件进行 hash 修改

========================================
注意事项
========================================

1. 执行前建议先提交代码到 Git，方便恢复
2. 重组后原文件会被删除，请确认后再执行
3. 映射关系保存在 scripts/image_path_mapping.json
4. 旧的 ASSETS_DART_FILE 会自动备份为 ASSETS_DART_BACKUP_FILE
5. 如果重组后需要恢复，请从 Git 恢复原文件
6. 图片混淆需要安装 Pillow 和 numpy
7. JSON 混淆不需要额外依赖

========================================
示例
========================================

# 预览重组操作
python3 scripts/obfuscate_images.py --dry-run

# 执行重组（不混淆）
python3 scripts/obfuscate_images.py

# 方式1：只混淆已重组的文件（推荐，如果 assets/ominImage/ 目录已存在）
python3 scripts/obfuscate_images.py --obfuscate

# 方式2：重组并混淆（首次使用，如果 assets/ominImage/ 目录不存在）
python3 scripts/obfuscate_images.py --obfuscate

# 注意：脚本会自动检测目录是否存在，决定是只混淆还是先重组再混淆

"""

import os
import sys
import hashlib
import argparse
import json
import re
import subprocess
import shutil
from pathlib import Path
from typing import List, Dict, Optional
import random
import secrets

def check_dependencies():
    """检查依赖是否安装"""
    try:
        from PIL import Image
        import numpy as np
        return True
    except ImportError:
        return False

def detect_flutter_commands():
    """
    检测 Flutter 和 Dart 命令
    优先使用 puro，如果没有则使用标准的 flutter 和 dart 命令
    返回: (FLUTTER_CMD, DART_CMD) 元组，每个命令是列表格式，用于 subprocess.run
    """
    if shutil.which("puro"):
        print("✅ 检测到 puro，使用 puro 管理 Flutter 环境")
        return (["puro", "flutter"], ["puro", "dart"])
    else:
        print("ℹ️  未检测到 puro，使用标准的 flutter 和 dart 命令")
        if not shutil.which("flutter"):
            print("⚠️  警告: 未找到 flutter 命令，请确保 Flutter 已安装并在 PATH 中")
        if not shutil.which("dart"):
            print("⚠️  警告: 未找到 dart 命令，请确保 Dart 已安装并在 PATH 中")
        return (["flutter"], ["dart"])

# 全局变量：Flutter 和 Dart 命令
FLUTTER_CMD, DART_CMD = detect_flutter_commands()

# ==================== 配置区域 ====================

# 项目根目录（脚本所在目录的父目录）
SCRIPT_DIR = Path(__file__).parent.absolute()
PROJECT_ROOT = SCRIPT_DIR.parent

# Flutter assets 根目录（与 pubspec 中 assets/ 下的相对路径一致；用于推导 ominImage 等路径）
ASSETS_ROOT_DIR = PROJECT_ROOT / "assets"

# 当前待扫描的资源根目录（资源已集中在 imageRes 时使用；一级目录名相对此路径提取）
ASSETS_DIR = PROJECT_ROOT / "assets/imageRes"

# 新的图片资源目录（重组后的统一落点）
# 统一使用 MSX 资源目录，与当前 pubspec 及资源常量路径保持一致。
IMAGE_RES_DIR = ASSETS_ROOT_DIR / "msxImage"

# 备份目录
BACKUP_DIR = PROJECT_ROOT / "assets_backup"

# 映射文件（记录处理过的文件）
MAPPING_FILE = PROJECT_ROOT / "scripts" / "image_obfuscate_mapping.json"

# 图片路径映射文件（记录重组后的路径关系）
IMAGE_PATH_MAPPING_FILE = PROJECT_ROOT / "scripts" / "image_path_mapping.json"

# 写入 pubspec 的路径片段：必须用 ASSETS_ROOT_DIR 推导（ominImage 与 imageRes 为兄弟目录，不能对 imageRes 做 relative_to）
IMAGE_RES_DIR_PUBSPEC = f"assets/{IMAGE_RES_DIR.relative_to(ASSETS_ROOT_DIR).as_posix()}/"
# 以前旧的资源命名前缀的品牌关键字（空字符串表示不剥离）
ASSET_OLD_BRAND = "msx"
# 资源文件名前缀使用 msx_，与 assets/msxImage 目录的品牌命名保持一致。
ASSET_BRAND = "msx"
# 文件名前缀（如果文件名不是以 ASSET_BRAND 开头，则添加此前缀）
ASSET_NAME_PREFIX = f"{ASSET_BRAND}_"

# 生成的 Dart 资源常量文件
ASSETS_DART_FILE = PROJECT_ROOT / "lib" / "generated" / "jc_assets.dart"
ASSETS_DART_BACKUP_FILE = ASSETS_DART_FILE.with_suffix(".dart.old")

# JSON 混淆：在文件末尾追加的空格数量范围 [闭区间]。范围越大，与上次运行字节串相同的概率越低。
JSON_OBFUSCATE_TRAILING_SPACES_MIN = 24
JSON_OBFUSCATE_TRAILING_SPACES_MAX = 256

# SVG 混淆：插入注释内随机十六进制串的字节数（每个字节展开为 2 个 hex 字符）。
# 使用 secrets 生成，与上次运行完全相同的概率可忽略（例如 32 字节 ≈ 256 bit）。
SVG_OBFUSCATE_COMMENT_RANDOM_BYTES = 32


def strip_old_brand_prefix(name: str) -> str:
    """
    重组命名前去掉旧品牌前缀。

    若 ASSET_OLD_BRAND 非空且文件名以「旧品牌 + 下划线」开头（忽略大小写），
    则去掉该前缀。例：msx_2fa_email_auth.svg -> 2fa_email_auth.svg
    """
    if not ASSET_OLD_BRAND:
        return name
    ob = ASSET_OLD_BRAND.strip()
    if not ob:
        return name
    prefix = f"{ob}_"
    lower = name.lower()
    if lower.startswith(prefix.lower()):
        return name[len(prefix):]
    return name


# 支持的图片格式（用于混淆）
SUPPORTED_IMAGE_FORMATS = {'.png', '.jpg', '.jpeg', '.webp', '.gif', '.bmp'}
SUPPORTED_SVG_FORMAT = {'.svg'}

# 支持的所有资源格式（用于重组，包括图片、动画、视频、脚本等）
# 与 generate_assets.dart 中的 _supportedExtensions 保持一致
SUPPORTED_ASSET_FORMATS = {
    '.png', '.jpg', '.jpeg', '.gif', '.webp', '.svg',  # 图片
    '.js', '.html', '.json',  # 脚本和配置
    '.riv',  # Rive 动画
    '.mp4',  # 视频
    '.bmp',  # 位图
}

# 混淆参数（可调整，确保视觉效果不变）
OBFUSCATE_CONFIG = {
    # 亮度调整范围（-0.01 到 0.01，几乎不可见）
    'brightness_range': (-0.006, 0.006),
    # 对比度调整范围（-0.01 到 0.01，几乎不可见）
    'contrast_range': (-0.006, 0.006),
    # 噪点强度（0-2，非常轻微）
    'noise_strength': 1,
    # 是否添加噪点
    'add_noise': True,
    # 是否调整亮度
    'adjust_brightness': False,
    # 是否调整对比度
    'adjust_contrast': False,
}

# ==================== 工具函数 ====================

def calculate_md5(file_path: Path) -> str:
    """计算文件的 MD5 值"""
    hash_md5 = hashlib.md5()
    with open(file_path, "rb") as f:
        for chunk in iter(lambda: f.read(4096), b""):
            hash_md5.update(chunk)
    return hash_md5.hexdigest()


def asset_relative_for_obfuscate(file_path: Path) -> Path:
    """
    混淆/备份用的相对路径：文件在 ominImage 下则相对 ominImage，否则相对 ASSETS_DIR（imageRes），
    再否则相对 ASSETS_ROOT_DIR。避免重组后仍用 ASSETS_DIR 导致 relative_to 失败。
    """
    fp = file_path
    try:
        fp = file_path.resolve()
    except OSError:
        fp = file_path
    for base in (IMAGE_RES_DIR, ASSETS_DIR, ASSETS_ROOT_DIR):
        try:
            b = base
            try:
                b = base.resolve()
            except OSError:
                pass
            return fp.relative_to(b)
        except ValueError:
            continue
    return fp.relative_to(PROJECT_ROOT)


def ensure_backup_dir():
    """确保备份目录存在"""
    BACKUP_DIR.mkdir(parents=True, exist_ok=True)


def backup_file(file_path: Path) -> Path:
    """备份文件到备份目录"""
    ensure_backup_dir()
    relative_path = asset_relative_for_obfuscate(file_path)
    backup_path = BACKUP_DIR / relative_path
    backup_path.parent.mkdir(parents=True, exist_ok=True)

    import shutil
    shutil.copy2(file_path, backup_path)
    return backup_path


def load_mapping() -> Dict:
    """加载映射文件"""
    if MAPPING_FILE.exists():
        with open(MAPPING_FILE, 'r', encoding='utf-8') as f:
            return json.load(f)
    return {}


def save_mapping(mapping: Dict):
    """保存映射文件"""
    MAPPING_FILE.parent.mkdir(parents=True, exist_ok=True)
    with open(MAPPING_FILE, 'w', encoding='utf-8') as f:
        json.dump(mapping, f, indent=2, ensure_ascii=False)


# ==================== 图片处理函数 ====================

def obfuscate_bitmap_image(image_path: Path, config: Dict) -> bool:
    """
    混淆位图图片（PNG, JPG, WEBP 等）
    通过微调亮度、对比度和添加轻微噪点来改变 MD5

    处理时机：
    - 在 obfuscate_images_after_reorganize() 函数中调用
    - 需要指定 --obfuscate 参数才会执行

    处理步骤：
    1. 调整亮度（非常轻微，-0.01 到 0.01）
    2. 调整对比度（非常轻微，-0.01 到 0.01）
    3. 添加轻微噪点（默认强度 1，肉眼几乎不可见）

    添加噪点位置：
    - 第 375-379 行（RGBA 模式）或对应位置（其他模式）
    - 使用 np.random.normal 生成正态分布噪点
    - 只对非透明像素（Alpha > 0）进行处理
    - 透明通道（Alpha）完全保持不变

    重要特性：
    - 保持视觉效果不变
    - 透明通道完全保持不变
    - 只修改非透明像素的 RGB 值
    """
    # 动态导入依赖
    try:
        from PIL import Image
        import numpy as np
    except ImportError:
        print("  ❌ 错误: 需要安装 Pillow 和 numpy")
        print("  请运行: pip3 install Pillow numpy")
        return False

    try:
        # 打开图片
        img = Image.open(image_path)
        original_mode = img.mode

        # 重要：P 模式（调色板）可能包含透明信息，需要先检查并转换为 RGBA
        if img.mode == 'P':
            # 检查是否有透明色
            if 'transparency' in img.info:
                # 转换为 RGBA 以保持透明信息
                img = img.convert('RGBA')
            else:
                # 没有透明信息，转换为 RGB
                img = img.convert('RGB')
            original_mode = img.mode

        # 转换为 numpy 数组进行处理（保持原始模式）
        if img.mode == 'RGBA':
            # 直接处理 RGBA，只修改 RGB 通道，Alpha 通道完全不变
            # 重要：只处理非透明像素，透明区域的 RGB 值保持不变
            img_array = np.array(img, dtype=np.float32)
            # 只处理 RGB 通道（前3个通道），Alpha 通道（第4个通道）保持不变
            rgb_array = img_array[:, :, :3]
            alpha_array = img_array[:, :, 3:4]

            # 创建掩码：只处理 Alpha > 0 的像素（非透明像素）
            # mask 需要扩展到与 RGB 数组相同的形状 (height, width, 3)
            mask_2d = (alpha_array[:, :, 0] > 0)  # 形状: (height, width)
            mask_3d = np.stack([mask_2d, mask_2d, mask_2d], axis=2)  # 形状: (height, width, 3)

            # 重要：在处理之前，先将透明区域的 RGB 值清零，避免显示背景色
            # 这样可以确保透明区域始终是黑色，不会显示任何颜色
            rgb_array = np.where(mask_3d, rgb_array, 0)

            # 1. 调整亮度（非常轻微）- 只对非透明像素
            if config.get('adjust_brightness', True):
                brightness_delta = random.uniform(
                    config['brightness_range'][0],
                    config['brightness_range'][1]
                )
                rgb_array = np.where(mask_3d, np.clip(rgb_array + (brightness_delta * 255), 0, 255), rgb_array)

            # 2. 调整对比度（非常轻微）- 只对非透明像素
            if config.get('adjust_contrast', True):
                contrast_factor = 1.0 + random.uniform(
                    config['contrast_range'][0],
                    config['contrast_range'][1]
                )
                # 只计算非透明像素的平均值
                if mask_2d.any():
                    mean = rgb_array[mask_3d].mean()
                    rgb_array = np.where(mask_3d, np.clip((rgb_array - mean) * contrast_factor + mean, 0, 255), rgb_array)

            # 3. 添加轻微噪点（肉眼几乎不可见）- 只对非透明像素
            if config.get('add_noise', True):
                noise_strength = config.get('noise_strength', 1)
                noise = np.random.normal(0, noise_strength, rgb_array.shape)
                rgb_array = np.where(mask_3d, np.clip(rgb_array + noise, 0, 255), rgb_array)

            # 重要：确保透明区域（Alpha = 0）的 RGB 值被清零，避免显示背景色
            # 将透明区域的 RGB 值设置为 0
            rgb_array = np.where(mask_3d, rgb_array, 0)

            # 合并回 RGBA（RGB 已处理，Alpha 保持不变，透明区域 RGB 为 0）
            img_array = np.concatenate([rgb_array, alpha_array], axis=2)
            img_obfuscated = Image.fromarray(img_array.astype(np.uint8), mode='RGBA')

        elif img.mode == 'LA':
            # LA 模式：只处理灰度通道，Alpha 通道保持不变
            # 重要：只处理非透明像素，透明区域的灰度值保持不变
            img_array = np.array(img, dtype=np.float32)
            gray_array = img_array[:, :, 0:1]  # 灰度通道
            alpha_array = img_array[:, :, 1:2]  # Alpha 通道

            # 创建掩码：只处理 Alpha > 0 的像素（非透明像素）
            # mask 需要与 gray_array 的形状匹配 (height, width, 1)
            mask_2d = (alpha_array[:, :, 0] > 0)  # 形状: (height, width)
            mask_3d = mask_2d[:, :, np.newaxis]  # 形状: (height, width, 1)

            # 重要：在处理之前，先将透明区域的灰度值清零，避免显示背景色
            # 这样可以确保透明区域始终是黑色，不会显示任何颜色
            gray_array = np.where(mask_3d, gray_array, 0)

            # 处理灰度通道 - 只对非透明像素
            if config.get('adjust_brightness', True):
                brightness_delta = random.uniform(
                    config['brightness_range'][0],
                    config['brightness_range'][1]
                )
                gray_array = np.where(mask_3d, np.clip(gray_array + (brightness_delta * 255), 0, 255), gray_array)

            if config.get('adjust_contrast', True):
                contrast_factor = 1.0 + random.uniform(
                    config['contrast_range'][0],
                    config['contrast_range'][1]
                )
                if mask_2d.any():
                    mean = gray_array[mask_3d].mean()
                    gray_array = np.where(mask_3d, np.clip((gray_array - mean) * contrast_factor + mean, 0, 255), gray_array)

            if config.get('add_noise', True):
                noise_strength = config.get('noise_strength', 1)
                noise = np.random.normal(0, noise_strength, gray_array.shape)
                gray_array = np.where(mask_3d, np.clip(gray_array + noise, 0, 255), gray_array)

            # 重要：确保透明区域（Alpha = 0）的灰度值被清零，避免显示背景色
            # 将透明区域的灰度值设置为 0
            gray_array = np.where(mask_3d, gray_array, 0)

            # 合并回 LA（灰度已处理，Alpha 保持不变，透明区域灰度为 0）
            img_array = np.concatenate([gray_array, alpha_array], axis=2)
            img_obfuscated = Image.fromarray(img_array.astype(np.uint8), mode='LA')

        else:
            # 其他模式：转换为 RGB 处理
            # 注意：P 模式已经在上面处理过了（转换为 RGBA 或 RGB），这里不应该再出现 P 模式
            if img.mode != 'RGB':
                img = img.convert('RGB')

            img_array = np.array(img, dtype=np.float32)

            # 1. 调整亮度（非常轻微）
            if config.get('adjust_brightness', True):
                brightness_delta = random.uniform(
                    config['brightness_range'][0],
                    config['brightness_range'][1]
                )
                img_array = np.clip(img_array + (brightness_delta * 255), 0, 255)

            # 2. 调整对比度（非常轻微）
            if config.get('adjust_contrast', True):
                contrast_factor = 1.0 + random.uniform(
                    config['contrast_range'][0],
                    config['contrast_range'][1]
                )
                mean = img_array.mean()
                img_array = np.clip((img_array - mean) * contrast_factor + mean, 0, 255)

            # 3. 添加轻微噪点（肉眼几乎不可见）
            if config.get('add_noise', True):
                noise_strength = config.get('noise_strength', 1)
                noise = np.random.normal(0, noise_strength, img_array.shape)
                img_array = np.clip(img_array + noise, 0, 255)

            # 转换回 PIL Image
            img_obfuscated = Image.fromarray(img_array.astype(np.uint8))

        # 保存图片（保持原始格式和质量，透明通道完全保持不变）
        if image_path.suffix.lower() in ['.jpg', '.jpeg']:
            # JPEG 不支持透明，转换为 RGB（但透明区域会被填充）
            if img_obfuscated.mode in ('RGBA', 'LA'):
                img_obfuscated = img_obfuscated.convert('RGB')
            img_obfuscated.save(image_path, 'JPEG', quality=95, optimize=False)
        elif image_path.suffix.lower() == '.webp':
            # WebP 支持透明，保持原始模式
            img_obfuscated.save(image_path, 'WEBP', quality=95, method=6)
        elif image_path.suffix.lower() == '.png':
            # PNG 保持原始模式（包括透明通道，Alpha 通道完全不变）
            # 确保保存时保持透明通道，不进行任何优化
            if img_obfuscated.mode in ('RGBA', 'LA'):
                # 对于有透明通道的图片，确保保存时保持透明
                img_obfuscated.save(image_path, 'PNG', optimize=False, compress_level=0)
            else:
                img_obfuscated.save(image_path, 'PNG', optimize=False)
        else:
            img_obfuscated.save(image_path, optimize=False)

        return True

    except Exception as e:
        print(f"  ❌ 处理失败: {e}")
        return False


def obfuscate_svg_image(svg_path: Path) -> bool:
    """
    混淆 SVG 图片
    通过添加不可见的注释或空白来改变 MD5
    """
    try:
        with open(svg_path, 'r', encoding='utf-8') as f:
            content = f.read()

        # 在 SVG 开始标签后添加不可见注释（长度由 SVG_OBFUSCATE_COMMENT_RANDOM_BYTES 配置）
        token = secrets.token_hex(SVG_OBFUSCATE_COMMENT_RANDOM_BYTES)
        random_comment = f"<!-- {token} -->"

        # 查找 <svg 标签的位置
        svg_tag_end = content.find('>', content.find('<svg'))
        if svg_tag_end != -1:
            # 在 </svg> 标签前插入注释
            new_content = content[:svg_tag_end + 1] + '\n  ' + random_comment + '\n' + content[svg_tag_end + 1:]
        else:
            # 如果找不到，在文件开头添加
            new_content = random_comment + '\n' + content

        # 保存文件
        with open(svg_path, 'w', encoding='utf-8') as f:
            f.write(new_content)

        return True

    except Exception as e:
        print(f"  ❌ 处理失败: {e}")
        return False


def obfuscate_json_file(json_path: Path) -> bool:
    """
    混淆 JSON 文件（安全方式：只在文件末尾添加空格）
    通过追加空格来改变 MD5，不修改 JSON 数据结构
    这种方式最安全，不会影响 JSON 解析后的对象内容，也不会影响遍历 Key 的业务逻辑
    """
    try:
        # 读取 JSON 文件（二进制模式，避免编码问题）
        with open(json_path, 'rb') as f:
            content = f.read()

        # 验证 JSON 格式（确保文件是有效的 JSON）
        try:
            json.loads(content.decode('utf-8'))
        except json.JSONDecodeError:
            # 如果 JSON 格式无效，跳过混淆
            print(f"  ⚠️  跳过无效的 JSON 文件: {json_path.name}")
            return False

        # 在文件末尾追加随机数量空格（改变 MD5 但不影响 JSON 解析；数量见 JSON_OBFUSCATE_* 配置）
        # 这种方式最安全，不会改变 JSON 对象的内容，也不会影响遍历 Key 的业务逻辑
        lo = JSON_OBFUSCATE_TRAILING_SPACES_MIN
        hi = JSON_OBFUSCATE_TRAILING_SPACES_MAX
        if lo > hi:
            lo, hi = hi, lo
        spaces_to_add = secrets.randbelow(hi - lo + 1) + lo
        with open(json_path, 'ab') as f:
            f.write(b' ' * spaces_to_add)

        return True

    except Exception as e:
        print(f"  ❌ 处理失败: {e}")
        return False


# ==================== 主处理函数 ====================

def copy_file_with_verification(original_path: Path, new_path: Path, md5_mapping: Dict, files_to_delete: List) -> bool:
    """复制文件并验证，返回 True 表示成功，False 表示失败"""
    # 检查源文件是否存在
    if not original_path.exists():
        return False

    # 如果目标文件已存在，跳过
    if new_path.exists():
        return False

    # 复制文件到新位置
    try:
        import shutil
        shutil.copy2(original_path, new_path)

        # 验证新文件是否存在且大小一致
        if new_path.exists() and new_path.stat().st_size == original_path.stat().st_size:
            # 计算 MD5 并记录（用于后续匹配）
            old_md5 = calculate_md5(original_path)
            new_md5 = calculate_md5(new_path)

            # 验证 MD5 是否一致
            if old_md5 == new_md5:
                new_relative_path = str(new_path.relative_to(PROJECT_ROOT))
                md5_mapping[old_md5] = new_relative_path
                files_to_delete.append(original_path)
                return True
            else:
                # 删除复制失败的文件
                try:
                    new_path.unlink()
                except:
                    pass
                return False
        else:
            # 删除复制失败的文件
            try:
                new_path.unlink()
            except:
                pass
            return False
    except Exception as e:
        return False


def process_image_file(file_path: Path, config: Dict, dry_run: bool = False) -> Dict:
    """
    处理单个图片文件
    返回处理结果信息
    """
    result = {
        'file': str(file_path.relative_to(PROJECT_ROOT)),
        'success': False,
        'md5_before': '',
        'md5_after': '',
        'changed': False,
    }

    # 计算原始 MD5
    result['md5_before'] = calculate_md5(file_path)

    if dry_run:
        print(f"  [DRY RUN] 将处理: {file_path.name}")
        return result

    # 备份文件（如果还没有备份）
    mapping = load_mapping()
    file_key = asset_relative_for_obfuscate(file_path).as_posix()

    if file_key not in mapping:
        backup_path = backup_file(file_path)
        mapping[file_key] = {
            'backup_path': str(backup_path.relative_to(PROJECT_ROOT)),
            'original_md5': result['md5_before'],
        }
        save_mapping(mapping)

    # 根据文件类型选择处理方法
    ext = file_path.suffix.lower()
    success = False

    if ext in SUPPORTED_IMAGE_FORMATS:
        success = obfuscate_bitmap_image(file_path, config)
    elif ext in SUPPORTED_SVG_FORMAT:
        success = obfuscate_svg_image(file_path)
    elif ext == '.json':
        success = obfuscate_json_file(file_path)
    else:
        print(f"  ⚠️  不支持的文件格式: {ext}")
        return result

    if success:
        # 计算新 MD5
        result['md5_after'] = calculate_md5(file_path)
        result['changed'] = result['md5_before'] != result['md5_after']
        result['success'] = True

        if result['changed']:
            print(f"  ✅ MD5 已改变: {result['md5_before'][:8]}... → {result['md5_after'][:8]}...")
        else:
            print(f"  ⚠️  MD5 未改变（可能需要调整参数）")

    return result


def scan_and_process_assets(config: Dict, dry_run: bool = False, pattern: Optional[str] = None):
    """
    扫描并处理 assets 目录下的所有图片
    """
    if not ASSETS_DIR.exists():
        print(f"❌ 错误: Assets 目录不存在: {ASSETS_DIR}")
        return

    print(f"📁 扫描目录: {ASSETS_DIR}")
    print(f"⚙️  配置: 亮度调整={config.get('adjust_brightness')}, "
          f"对比度调整={config.get('adjust_contrast')}, "
          f"添加噪点={config.get('add_noise')}")
    print()

    # 收集所有图片文件
    image_files = []
    all_extensions = SUPPORTED_IMAGE_FORMATS | SUPPORTED_SVG_FORMAT

    for root, dirs, files in os.walk(ASSETS_DIR):
        # 跳过备份目录
        if 'backup' in root.lower() or 'assets_backup' in root:
            continue

        for file in files:
            file_path = Path(root) / file
            ext = file_path.suffix.lower()

            if ext in all_extensions:
                if pattern is None or pattern.lower() in file_path.name.lower():
                    image_files.append(file_path)

    if not image_files:
        print("⚠️  未找到任何图片文件")
        return

    print(f"📊 找到 {len(image_files)} 个图片文件")
    print()

    # 处理统计
    stats = {
        'total': len(image_files),
        'success': 0,
        'failed': 0,
        'changed': 0,
        'unchanged': 0,
    }

    # 处理每个文件
    for i, file_path in enumerate(image_files, 1):
        relative_path = asset_relative_for_obfuscate(file_path)
        print(f"[{i}/{len(image_files)}] 处理: {relative_path}")

        result = process_image_file(file_path, config, dry_run)

        if result['success']:
            stats['success'] += 1
            if result['changed']:
                stats['changed'] += 1
            else:
                stats['unchanged'] += 1
        else:
            stats['failed'] += 1

        print()

    # 输出统计信息
    print("=" * 60)
    print("📊 处理完成统计:")
    print(f"  总文件数: {stats['total']}")
    print(f"  成功处理: {stats['success']}")
    print(f"  处理失败: {stats['failed']}")
    print(f"  MD5 已改变: {stats['changed']}")
    print(f"  MD5 未改变: {stats['unchanged']}")
    print("=" * 60)

    # 如果全部处理成功，删除备份
    # 条件：不是预览模式 + 有处理文件 + 没有失败 + 全部成功
    if (not dry_run and
            stats['total'] > 0 and
            stats['failed'] == 0 and
            stats['success'] == stats['total']):
        delete_backup_files()


def delete_backup_files():
    """删除备份文件和映射文件"""
    import shutil

    print()
    print("=" * 60)
    print("🗑️  全部处理成功，开始清理备份文件...")
    print()

    # 删除备份目录
    if BACKUP_DIR.exists():
        try:
            shutil.rmtree(BACKUP_DIR)
            print(f"✅ 已删除备份目录: {BACKUP_DIR}")
        except Exception as e:
            print(f"⚠️  删除备份目录失败: {e}")
    else:
        print(f"ℹ️  备份目录不存在，跳过: {BACKUP_DIR}")

    # 删除映射文件
    if MAPPING_FILE.exists():
        try:
            MAPPING_FILE.unlink()
            print(f"✅ 已删除映射文件: {MAPPING_FILE}")
        except Exception as e:
            print(f"⚠️  删除映射文件失败: {e}")
    else:
        print(f"ℹ️  映射文件不存在，跳过: {MAPPING_FILE}")

    print()
    print("=" * 60)


def restore_from_backup():
    """从备份恢复文件"""
    if not BACKUP_DIR.exists():
        print(f"❌ 错误: 备份目录不存在: {BACKUP_DIR}")
        return

    mapping = load_mapping()
    if not mapping:
        print("⚠️  未找到映射文件，无法恢复")
        return

    print("🔄 开始恢复文件...")
    print()

    restored = 0
    for file_key, file_info in mapping.items():
        rel = Path(file_key)
        # 新流程文件在 ominImage；旧映射可能相对 imageRes
        p_img = IMAGE_RES_DIR / rel
        p_src = ASSETS_DIR / rel
        if p_img.exists():
            original_path = p_img
        elif p_src.exists():
            original_path = p_src
        else:
            original_path = p_img
        backup_path = PROJECT_ROOT / file_info['backup_path']

        if backup_path.exists():
            import shutil
            shutil.copy2(backup_path, original_path)
            print(f"✅ 恢复: {file_key}")
            restored += 1
        else:
            print(f"⚠️  备份不存在: {backup_path}")

    print()
    print(f"✅ 恢复完成: {restored} 个文件")


# ==================== 图片重组功能 ====================

def read_pubspec_assets() -> List[str]:
    """读取 pubspec.yaml 中的 assets 配置"""
    pubspec_path = PROJECT_ROOT / "pubspec.yaml"
    if not pubspec_path.exists():
        print(f"❌ 错误: pubspec.yaml 不存在: {pubspec_path}")
        return []

    assets = []
    in_assets_section = False

    with open(pubspec_path, 'r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()
            if line == 'assets:':
                in_assets_section = True
                continue
            if in_assets_section:
                if line and not line.startswith('#'):
                    if line.startswith('- '):
                        asset_path = line[2:].strip()
                        if asset_path.startswith('assets/') and asset_path.endswith('/'):
                            assets.append(asset_path.rstrip('/'))
                    elif not line.startswith(' ') and not line.startswith('-'):
                        # 遇到新的顶级键，退出 assets 部分
                        break

    return assets


def scan_all_asset_files() -> List[Path]:
    """扫描所有资源文件（图片、动画、视频、脚本等）"""
    asset_files = []

    # 读取 pubspec.yaml 中的 assets 配置
    asset_dirs = read_pubspec_assets()

    if not asset_dirs:
        print("⚠️  未找到 assets 配置，扫描整个 assets 目录")
        asset_dirs = [str(ASSETS_DIR)]

    for asset_dir_str in asset_dirs:
        asset_dir = PROJECT_ROOT / asset_dir_str
        if not asset_dir.exists():
            print(f"⚠️  目录不存在: {asset_dir}")
            continue

        for root, dirs, files in os.walk(asset_dir):
            try:
                walk_root = Path(root).resolve()
            except OSError:
                continue
            if 'assets_backup' in walk_root.parts:
                continue
            try:
                if BACKUP_DIR.exists():
                    br = BACKUP_DIR.resolve()
                    if walk_root == br or br in walk_root.parents:
                        continue
            except OSError:
                pass
            try:
                out = IMAGE_RES_DIR.resolve()
                if walk_root == out or out in walk_root.parents:
                    continue
            except OSError:
                pass
            # 注意：不能再用 'imageRes' in root 跳过——当 pubspec 只配置 assets/imageRes
            # 且扫描根就是 imageRes 时，那样会跳过全部文件。

            for file in files:
                file_path = Path(root) / file

                # 验证文件是否存在（可能在扫描过程中被删除）
                if not file_path.exists():
                    continue

                ext = file_path.suffix.lower()

                if ext in SUPPORTED_ASSET_FORMATS:
                    asset_files.append(file_path)

    return asset_files


def scan_all_image_files() -> List[Path]:
    """扫描所有图片文件（仅用于混淆）"""
    image_files = []
    all_image_extensions = SUPPORTED_IMAGE_FORMATS | SUPPORTED_SVG_FORMAT

    # 从资源目录扫描（重组后的图片）
    if IMAGE_RES_DIR.exists():
        for file_path in IMAGE_RES_DIR.iterdir():
            if file_path.is_file():
                ext = file_path.suffix.lower()
                if ext in all_image_extensions:
                    image_files.append(file_path)

    return image_files


def scan_files_for_obfuscation() -> List[Path]:
    """扫描需要混淆的文件（图片和 JSON）"""
    files_to_obfuscate = []
    # 支持的混淆格式：图片 + JSON
    obfuscate_extensions = SUPPORTED_IMAGE_FORMATS | SUPPORTED_SVG_FORMAT | {'.json'}

    # 从资源目录扫描
    if IMAGE_RES_DIR.exists():
        for file_path in IMAGE_RES_DIR.iterdir():
            if file_path.is_file():
                ext = file_path.suffix.lower()
                if ext in obfuscate_extensions:
                    files_to_obfuscate.append(file_path)

    return files_to_obfuscate


def clean_empty_directories(root_dir: Path, dry_run: bool = False) -> int:
    """
    递归清理空文件夹
    从最深层开始，逐层向上删除空文件夹
    保留 root_dir 本身（即使为空）
    """
    if not root_dir.exists() or not root_dir.is_dir():
        return 0

    removed_count = 0

    # 使用 os.walk 从最深层开始遍历
    # 需要反向遍历，从最深层的目录开始删除
    dirs_to_check = []
    try:
        walk_root_res = root_dir.resolve()
        image_res_res = ASSETS_DIR.resolve()
    except OSError:
        walk_root_res = root_dir
        image_res_res = ASSETS_DIR

    for root, dirs, files in os.walk(root_dir):
        dir_path = Path(root)
        try:
            d = dir_path.resolve()
        except OSError:
            continue
        if 'assets_backup' in d.parts:
            continue
        try:
            out = IMAGE_RES_DIR.resolve()
            if d == out or out in d.parents:
                continue
        except OSError:
            pass
        # 仅当「从 assets 等更外层清理」且目录位于 imageRes 下时跳过 imageRes 整棵子树；
        # 若清理根就是 ASSETS_DIR（imageRes），必须允许进入，否则会删不到空目录。
        if (
            (d == image_res_res or image_res_res in d.parents)
            and not (walk_root_res == image_res_res or image_res_res in walk_root_res.parents)
        ):
            continue
        dirs_to_check.append(dir_path)

    # 反向排序，从最深层开始
    dirs_to_check.sort(key=lambda p: len(p.parts), reverse=True)

    for dir_path in dirs_to_check:
        # 跳过根目录
        if dir_path == root_dir:
            continue

        # 检查目录是否为空
        try:
            if dir_path.exists() and dir_path.is_dir():
                # 检查目录内容（排除系统文件）
                contents = list(dir_path.iterdir())
                # 过滤掉系统文件（.DS_Store, .gitkeep 等）
                system_files = {'.DS_Store', '.gitkeep', '.gitignore', 'Thumbs.db'}
                contents = [c for c in contents if c.name not in system_files and not c.name.startswith('.')]

                if len(contents) == 0:
                    # 目录为空（只有系统文件），先删除系统文件，再删除目录
                    if dry_run:
                        relative_path = str(dir_path.relative_to(root_dir))
                        print(f"  [DRY RUN] 将删除空文件夹: {relative_path}")
                        removed_count += 1
                    else:
                        try:
                            # 先删除系统文件
                            all_contents = list(dir_path.iterdir())
                            system_files_deleted = 0
                            for item in all_contents:
                                if item.name in system_files or item.name.startswith('.'):
                                    try:
                                        if item.is_file():
                                            item.unlink()
                                            system_files_deleted += 1
                                    except Exception:
                                        pass

                            # 再删除目录
                            dir_path.rmdir()
                            relative_path = str(dir_path.relative_to(root_dir))
                            if system_files_deleted > 0:
                                print(f"  ✅ 已删除空文件夹: {relative_path} (已删除 {system_files_deleted} 个系统文件)")
                            else:
                                print(f"  ✅ 已删除空文件夹: {relative_path}")
                            removed_count += 1
                        except OSError as e:
                            # 如果目录不为空，可能是删除系统文件后目录仍不为空
                            relative_path = str(dir_path.relative_to(root_dir))
                            # macOS: errno 66 = Directory not empty, Linux: errno 39 = Directory not empty
                            if e.errno in (39, 66):  # Directory not empty
                                # 再次检查是否还有文件
                                remaining = [c for c in dir_path.iterdir() if c.name not in ('.', '..')]
                                if remaining:
                                    print(f"  ⚠️  目录不为空，跳过: {relative_path} (还有 {len(remaining)} 个文件/目录)")
                                else:
                                    # 可能是隐藏文件，尝试强制删除
                                    try:
                                        import shutil
                                        shutil.rmtree(dir_path)
                                        print(f"  ✅ 已强制删除空文件夹: {relative_path}")
                                        removed_count += 1
                                    except:
                                        print(f"  ⚠️  无法删除目录: {relative_path} - {e}")
                            else:
                                print(f"  ⚠️  删除空文件夹失败: {relative_path} - {e}")
                        except Exception as e:
                            relative_path = str(dir_path.relative_to(root_dir))
                            print(f"  ⚠️  删除空文件夹失败: {relative_path} - {e}")
        except Exception as e:
            # 忽略权限错误等
            pass

    return removed_count


def reorganize_images(dry_run: bool = False):
    """重组资源文件：将所有资源文件（图片、动画、视频、脚本等）移动到 imageRes 目录"""
    print("=" * 60)
    print("🔄 开始资源文件重组...")
    print("=" * 60)
    print()

    # 扫描所有资源文件（包括图片、rive、video、js等）
    print("📁 扫描所有资源文件...")
    asset_files = scan_all_asset_files()

    if not asset_files:
        print("⚠️  未找到任何资源文件")
        return

    # 统计文件类型
    file_type_count = {}
    for file_path in asset_files:
        ext = file_path.suffix.lower()
        file_type_count[ext] = file_type_count.get(ext, 0) + 1

    print(f"📊 找到 {len(asset_files)} 个资源文件")
    print("   文件类型分布:")
    for ext, count in sorted(file_type_count.items()):
        print(f"     {ext}: {count} 个")
    print()

    # 创建 imageRes 目录
    IMAGE_RES_DIR.mkdir(parents=True, exist_ok=True)

    # 路径映射关系
    path_mapping = {}  # 原始路径 -> 新路径
    name_counter = {}  # 文件名 -> 计数（用于处理重名）
    files_to_delete = []  # 待删除的旧文件列表（所有操作成功后再删除）
    md5_mapping = {}  # MD5 -> 新路径（用于后续 MD5 匹配）

    # 文件组映射：用于处理 _dark 后缀文件的配对
    # key: 基础文件名（去掉 _dark 后缀），value: [普通文件路径, dark文件路径]
    file_groups = {}  # 基础文件名 -> {'normal': Path, 'dark': Path}

    print("📦 开始重组资源文件...")
    print()

    # 预处理：按基础文件名分组，识别 _dark 文件对
    print("🔍 识别文件组（普通文件和对应的 _dark 文件）...")
    for original_path in asset_files:
        filename = strip_old_brand_prefix(original_path.name)
        base_name = Path(filename).stem
        ext = Path(filename).suffix

        # 检查是否是 _dark 文件
        # 注意：需要检查 base_name 是否以 _dark 结尾，而不是检查整个文件名
        # 因为文件名可能是 xxx_dark.svg（正确）或 xxx.svg_dark.svg（错误格式）
        is_dark = base_name.lower().endswith('_dark')

        # 额外检查：如果文件名包含 .svg_dark.svg 这种错误格式，也需要识别并修复
        if not is_dark and filename.lower().endswith('_dark' + ext.lower()):
            # 文件名格式错误：xxx.svg_dark.svg
            # 需要修复：提取正确的基础名称
            # 例如：{ASSET_BRAND}_web3_setting_security.svg_dark.svg
            # 应该识别为：基础名称 = {ASSET_BRAND}_web3_setting_security，扩展名 = .svg
            # 去掉 _dark.svg 后缀（长度取决于扩展名）
            dark_suffix_len = len('_dark' + ext.lower())
            base_name_without_dark = filename[:-dark_suffix_len]  # 去掉 '_dark.svg'
            base_key = f"{base_name_without_dark}{ext}"  # 使用修复后的基础名称
            is_dark = True
        elif is_dark:
            # 正确的格式：xxx_dark.svg
            # 去掉 _dark 后缀，获取基础名称
            base_name_without_dark = base_name[:-5]  # 去掉 '_dark'
            base_key = f"{base_name_without_dark}{ext}"
        else:
            base_key = filename

        # 检查是否需要添加前缀
        if not filename.lower().startswith(ASSET_BRAND.lower()):
            prefixed_base_key = f"{ASSET_NAME_PREFIX}{base_key}"
        else:
            prefixed_base_key = base_key

        # 添加到文件组
        if prefixed_base_key not in file_groups:
            file_groups[prefixed_base_key] = {'normal': None, 'dark': None}

        if is_dark:
            file_groups[prefixed_base_key]['dark'] = original_path
        else:
            file_groups[prefixed_base_key]['normal'] = original_path

    # 统计文件组信息
    paired_groups = sum(1 for group in file_groups.values() if group['normal'] and group['dark'])
    print(f"  发现 {len(file_groups)} 个文件组，其中 {paired_groups} 个包含 _dark 配对")
    print()

    moved_count = 0
    skipped_count = 0
    failed_count = 0

    # 第一阶段：复制所有文件（按组处理，确保普通文件和 dark 文件使用相同的后缀）
    processed_files = set()  # 已处理的文件，避免重复处理
    file_index = 0

    for base_key, group in file_groups.items():
        # 获取基础名称（用于生成新文件名）
        # base_key 是完整的文件名（包含扩展名），需要分离出基础名称和扩展名
        base_key_path = Path(base_key)
        ext = base_key_path.suffix  # 获取扩展名
        base_key_stem = base_key_path.stem  # 获取不带扩展名的基础名称

        # 处理前缀
        if base_key_stem.startswith(ASSET_NAME_PREFIX):
            prefixed_base_name = base_key_stem
        else:
            if not base_key_stem.lower().startswith(ASSET_BRAND.lower()):
                prefixed_base_name = f"{ASSET_NAME_PREFIX}{base_key_stem}"
            else:
                prefixed_base_name = base_key_stem

        # 处理普通文件
        if group['normal']:
            original_path = group['normal']
            file_index += 1

            # 计算相对路径（用于映射）
            relative_path = str(original_path.relative_to(PROJECT_ROOT))

            # 获取文件名（先去掉旧品牌前缀，再走后缀命名逻辑）
            filename = strip_old_brand_prefix(original_path.name)

            # 提取一级目录名（相对于 assets 目录）
            # 例如：assets/home/icon.svg -> home
            #      assets/user_center/v2/icon.svg -> user_center
            relative_to_assets = original_path.relative_to(ASSETS_DIR)
            path_parts = relative_to_assets.parts
            first_level_dir = path_parts[0] if len(path_parts) > 1 else ""  # 一级目录名

            # 优化1: 如果一级目录名包含下划线，只取第一部分
            # 例如：a_b -> a
            if first_level_dir and '_' in first_level_dir:
                first_level_dir = first_level_dir.split('_')[0]

            # 生成新文件名：{ASSET_BRAND}_一级目录名_原文件名
            # 如果原文件名已经以 ASSET_BRAND 开头，去掉此前缀后再组合
            base_filename = filename
            if base_filename.lower().startswith(ASSET_NAME_PREFIX.lower()):
                # 去掉已有的前缀（例如 "omin_"）
                base_filename = base_filename[len(ASSET_NAME_PREFIX):]

            # 优化2: 检查文件名是否已经包含一级目录名（避免重复）
            # 例如：web3/web3_hide_asset.svg -> {ASSET_BRAND}_web3_hide_asset.svg（不要 {ASSET_BRAND}_web3_web3_hide_asset.svg）
            if first_level_dir and base_filename.lower().startswith(first_level_dir.lower() + '_'):
                # 文件名已经以一级目录名开头，去掉重复
                base_filename = base_filename[len(first_level_dir) + 1:]  # 去掉 "web3_"

            if first_level_dir:
                # 有一级目录：{ASSET_BRAND}_一级目录名_文件名
                new_base_name = f"{ASSET_NAME_PREFIX}{first_level_dir}_{base_filename}"
            else:
                # 没有一级目录（直接在 assets 下）：{ASSET_BRAND}_文件名
                new_base_name = f"{ASSET_NAME_PREFIX}{base_filename}"

            # 去掉扩展名，只保留基础名称
            new_base_name_without_ext = Path(new_base_name).stem
            ext = original_path.suffix

            # 处理重名（使用新文件名进行计数）
            if new_base_name in name_counter:
                name_counter[new_base_name] += 1
                counter = name_counter[new_base_name]
                # 添加后缀：基础名称_数字.扩展名
                new_filename = f"{new_base_name_without_ext}_{counter}{ext}"
            else:
                name_counter[new_base_name] = 0
                # 使用基础名称 + 扩展名
                new_filename = f"{new_base_name_without_ext}{ext}"

            # 新路径
            new_path = IMAGE_RES_DIR / new_filename
            new_relative_path = str(new_path.relative_to(PROJECT_ROOT))

            # 记录映射关系（先记录，如果目标文件存在会更新）
            path_mapping[relative_path] = new_relative_path
            processed_files.add(original_path)

            # 复制文件（见下面的复制逻辑）
            print(f"[{file_index}/{len(asset_files)}] {relative_path}")
            print(f"  → {new_relative_path}")

            if dry_run:
                print("  [DRY RUN] 将复制文件")
            else:
                # 检查源文件是否存在
                if not original_path.exists():
                    print(f"  ⚠️  源文件不存在，跳过")
                    skipped_count += 1
                elif new_path.exists():
                    # 目标文件已存在，需要重新生成文件名（避免映射错误）
                    print(f"  ⚠️  目标文件已存在，重新生成文件名...")
                    # 增加计数并重新生成文件名
                    if new_base_name in name_counter:
                        name_counter[new_base_name] += 1
                    else:
                        name_counter[new_base_name] = 1
                    counter = name_counter[new_base_name]
                    new_filename = f"{new_base_name_without_ext}_{counter}{ext}"
                    new_path = IMAGE_RES_DIR / new_filename
                    new_relative_path = str(new_path.relative_to(PROJECT_ROOT))
                    # 更新映射关系
                    path_mapping[relative_path] = new_relative_path
                    print(f"  → 新路径: {new_relative_path}")

                # 再次检查新路径是否存在（如果重新生成了文件名）
                if new_path.exists():
                    print(f"  ⚠️  重新生成的文件名仍存在，跳过")
                    skipped_count += 1
                else:
                    # 复制文件到新位置
                    try:
                        import shutil
                        shutil.copy2(original_path, new_path)

                        # 验证新文件是否存在且大小一致
                        if new_path.exists() and new_path.stat().st_size == original_path.stat().st_size:
                            # 计算 MD5 并记录（用于后续匹配）
                            old_md5 = calculate_md5(original_path)
                            new_md5 = calculate_md5(new_path)

                            # 验证 MD5 是否一致
                            if old_md5 == new_md5:
                                md5_mapping[old_md5] = new_relative_path
                                files_to_delete.append(original_path)
                                moved_count += 1
                                print(f"  ✅ 已复制到新位置（MD5 验证通过）")
                            else:
                                print(f"  ⚠️  MD5 不一致，保留原文件作为备份")
                                failed_count += 1
                                try:
                                    new_path.unlink()
                                except:
                                    pass
                        else:
                            print(f"  ⚠️  文件大小不一致，保留原文件作为备份")
                            failed_count += 1
                            try:
                                new_path.unlink()
                            except:
                                pass
                    except Exception as e:
                        print(f"  ❌ 复制失败: {e}")
                        failed_count += 1
            print()

        # 处理对应的 _dark 文件（如果有）
        if group['dark']:
            original_path = group['dark']
            file_index += 1

            # 计算相对路径（用于映射）
            relative_path = str(original_path.relative_to(PROJECT_ROOT))

            # 提取一级目录名（相对于 assets 目录）
            relative_to_assets = original_path.relative_to(ASSETS_DIR)
            path_parts = relative_to_assets.parts
            first_level_dir = path_parts[0] if len(path_parts) > 1 else ""  # 一级目录名

            # 优化一级目录名：如果包含下划线，只取第一部分
            if first_level_dir and '_' in first_level_dir:
                first_level_dir = first_level_dir.split('_')[0]

            # 获取基础文件名（去掉 _dark 后缀和扩展名）
            dark_filename = strip_old_brand_prefix(original_path.name)
            dark_base_name = Path(dark_filename).stem  # 去掉扩展名

            # 去掉 _dark 后缀
            if dark_base_name.lower().endswith('_dark'):
                dark_base_name = dark_base_name[:-5]  # 去掉 '_dark'

            # 如果原文件名已经以 ASSET_BRAND 开头，去掉此前缀
            if dark_base_name.lower().startswith(ASSET_NAME_PREFIX.lower()):
                dark_base_name = dark_base_name[len(ASSET_NAME_PREFIX):]

            # 检查文件名是否已经包含一级目录名（避免重复）
            if first_level_dir and dark_base_name.lower().startswith(first_level_dir.lower() + '_'):
                # 文件名已经以一级目录名开头，去掉重复
                dark_base_name = dark_base_name[len(first_level_dir) + 1:]  # 去掉 "web3_"

            # 获取扩展名
            dark_file_ext = original_path.suffix

            # 生成新文件名：{ASSET_BRAND}_一级目录名_文件名_dark.扩展名
            if first_level_dir:
                new_dark_base_name = f"{ASSET_NAME_PREFIX}{first_level_dir}_{dark_base_name}"
            else:
                new_dark_base_name = f"{ASSET_NAME_PREFIX}{dark_base_name}"

            # 使用与普通文件相同的后缀编号
            # 需要从普通文件获取计数信息
            normal_file_path = group['normal']
            if normal_file_path:
                # 获取普通文件的一级目录名和新文件名（用于匹配计数）
                normal_relative_to_assets = normal_file_path.relative_to(ASSETS_DIR)
                normal_path_parts = normal_relative_to_assets.parts
                normal_first_level_dir = normal_path_parts[0] if len(normal_path_parts) > 1 else ""

                # 优化1: 如果一级目录名包含下划线，只取第一部分
                if normal_first_level_dir and '_' in normal_first_level_dir:
                    normal_first_level_dir = normal_first_level_dir.split('_')[0]

                normal_filename = strip_old_brand_prefix(normal_file_path.name)
                normal_base_name = normal_filename
                if normal_base_name.lower().startswith(ASSET_NAME_PREFIX.lower()):
                    normal_base_name = normal_base_name[len(ASSET_NAME_PREFIX):]

                # 优化2: 检查文件名是否已经包含一级目录名（避免重复）
                if normal_first_level_dir and normal_base_name.lower().startswith(normal_first_level_dir.lower() + '_'):
                    normal_base_name = normal_base_name[len(normal_first_level_dir) + 1:]

                if normal_first_level_dir:
                    normal_new_base_name = f"{ASSET_NAME_PREFIX}{normal_first_level_dir}_{normal_base_name}"
                else:
                    normal_new_base_name = f"{ASSET_NAME_PREFIX}{normal_base_name}"

                # 使用普通文件的计数
                if normal_new_base_name in name_counter and name_counter[normal_new_base_name] > 0:
                    counter = name_counter[normal_new_base_name]
                    new_dark_filename = f"{new_dark_base_name}_{counter}_dark{dark_file_ext}"
                else:
                    new_dark_filename = f"{new_dark_base_name}_dark{dark_file_ext}"
            else:
                # 如果没有普通文件，使用 dark 文件自己的命名规则
                # 处理重名（使用新文件名进行计数）
                if new_dark_base_name in name_counter:
                    name_counter[new_dark_base_name] += 1
                    counter = name_counter[new_dark_base_name]
                    new_dark_filename = f"{new_dark_base_name}_{counter}_dark{dark_file_ext}"
                else:
                    name_counter[new_dark_base_name] = 0
                    new_dark_filename = f"{new_dark_base_name}_dark{dark_file_ext}"

            # 新路径
            new_path = IMAGE_RES_DIR / new_dark_filename
            new_relative_path = str(new_path.relative_to(PROJECT_ROOT))

            # 记录映射关系（先记录，如果目标文件存在会更新）
            path_mapping[relative_path] = new_relative_path
            processed_files.add(original_path)

            # 复制文件
            print(f"[{file_index}/{len(asset_files)}] {relative_path}")
            print(f"  → {new_relative_path} (配对 _dark 文件)")

            if dry_run:
                print("  [DRY RUN] 将复制文件")
            else:
                # 检查源文件是否存在
                if not original_path.exists():
                    print(f"  ⚠️  源文件不存在，跳过")
                    skipped_count += 1
                elif new_path.exists():
                    # 目标文件已存在，需要重新生成文件名（避免映射错误）
                    print(f"  ⚠️  目标文件已存在，重新生成文件名...")
                    # 增加计数并重新生成文件名
                    if new_dark_base_name in name_counter:
                        name_counter[new_dark_base_name] += 1
                    else:
                        name_counter[new_dark_base_name] = 1
                    counter = name_counter[new_dark_base_name]
                    new_dark_filename = f"{new_dark_base_name}_{counter}_dark{dark_file_ext}"
                    new_path = IMAGE_RES_DIR / new_dark_filename
                    new_relative_path = str(new_path.relative_to(PROJECT_ROOT))
                    # 更新映射关系
                    path_mapping[relative_path] = new_relative_path
                    print(f"  → 新路径: {new_relative_path}")

                # 再次检查新路径是否存在（如果重新生成了文件名）
                if new_path.exists():
                    print(f"  ⚠️  重新生成的文件名仍存在，跳过")
                    skipped_count += 1
                else:
                    # 复制文件到新位置
                    try:
                        import shutil
                        shutil.copy2(original_path, new_path)

                        # 验证新文件是否存在且大小一致
                        if new_path.exists() and new_path.stat().st_size == original_path.stat().st_size:
                            # 计算 MD5 并记录（用于后续匹配）
                            old_md5 = calculate_md5(original_path)
                            new_md5 = calculate_md5(new_path)

                            # 验证 MD5 是否一致
                            if old_md5 == new_md5:
                                md5_mapping[old_md5] = new_relative_path
                                files_to_delete.append(original_path)
                                moved_count += 1
                                print(f"  ✅ 已复制到新位置（MD5 验证通过）")
                            else:
                                print(f"  ⚠️  MD5 不一致，保留原文件作为备份")
                                failed_count += 1
                                try:
                                    new_path.unlink()
                                except:
                                    pass
                        else:
                            print(f"  ⚠️  文件大小不一致，保留原文件作为备份")
                            failed_count += 1
                            try:
                                new_path.unlink()
                            except:
                                pass
                    except Exception as e:
                        print(f"  ❌ 复制失败: {e}")
                        failed_count += 1
            print()

    # 处理没有配对的单独文件（既不是普通文件也不是 dark 文件，或者只有其中一个）
    for original_path in asset_files:
        if original_path in processed_files:
            continue

        file_index += 1

        # 计算相对路径（用于映射）
        relative_path = str(original_path.relative_to(PROJECT_ROOT))

        # 获取文件名（先去掉旧品牌前缀，再走后缀命名逻辑）
        filename = strip_old_brand_prefix(original_path.name)
        base_name = Path(filename).stem
        ext = Path(filename).suffix

        # 提取一级目录名（相对于 assets 目录）
        relative_to_assets = original_path.relative_to(ASSETS_DIR)
        path_parts = relative_to_assets.parts
        first_level_dir = path_parts[0] if len(path_parts) > 1 else ""  # 一级目录名

        # 优化1: 如果一级目录名包含下划线，只取第一部分
        if first_level_dir and '_' in first_level_dir:
            first_level_dir = first_level_dir.split('_')[0]

        # 如果原文件名已经以 ASSET_BRAND 开头，去掉此前缀
        base_filename = filename
        if base_filename.lower().startswith(ASSET_NAME_PREFIX.lower()):
            base_filename = base_filename[len(ASSET_NAME_PREFIX):]
            base_name = Path(base_filename).stem  # 更新 base_name

        # 优化2: 检查文件名是否已经包含一级目录名（避免重复）
        if first_level_dir and base_filename.lower().startswith(first_level_dir.lower() + '_'):
            # 文件名已经以一级目录名开头，去掉重复
            base_filename = base_filename[len(first_level_dir) + 1:]  # 去掉 "web3_"
            base_name = Path(base_filename).stem  # 更新 base_name

        # 生成新文件名：{ASSET_BRAND}_一级目录名_原文件名
        if first_level_dir:
            new_base_name = f"{ASSET_NAME_PREFIX}{first_level_dir}_{base_name}"
            new_full_name = f"{ASSET_NAME_PREFIX}{first_level_dir}_{base_filename}"
        else:
            new_base_name = f"{ASSET_NAME_PREFIX}{base_name}"
            new_full_name = f"{ASSET_NAME_PREFIX}{base_filename}"

        # 处理重名（使用新文件名进行计数）
        if new_full_name in name_counter:
            name_counter[new_full_name] += 1
            counter = name_counter[new_full_name]
            # 添加后缀：基础名称_数字.扩展名
            new_filename = f"{new_base_name}_{counter}{ext}"
        else:
            name_counter[new_full_name] = 0
            new_filename = f"{new_base_name}{ext}"

        # 新路径
        new_path = IMAGE_RES_DIR / new_filename
        new_relative_path = str(new_path.relative_to(PROJECT_ROOT))

        # 记录映射关系
        path_mapping[relative_path] = new_relative_path

        print(f"[{file_index}/{len(asset_files)}] {relative_path}")
        print(f"  → {new_relative_path}")

        if dry_run:
            print("  [DRY RUN] 将复制文件")
        else:
            success = copy_file_with_verification(original_path, new_path, md5_mapping, files_to_delete)
            if success:
                moved_count += 1
                print(f"  ✅ 已复制到新位置（MD5 验证通过）")
            else:
                # 检查失败原因
                if not original_path.exists():
                    print(f"  ⚠️  源文件不存在，跳过")
                elif new_path.exists():
                    print(f"  ⚠️  目标文件已存在，跳过")
                else:
                    print(f"  ⚠️  复制失败")
                skipped_count += 1
        print()

    # 第二阶段：检测并删除重复文件（MD5 相同的文件）
    deleted_duplicate_count = 0  # 初始化为0，用于后续统计
    if not dry_run:
        print("=" * 60)
        print("🔍 检测重复文件（MD5 相同的文件）...")
        print("=" * 60)
        print()

        # 扫描 imageRes 目录中的所有文件，计算 MD5
        md5_to_files = {}  # MD5 -> [文件路径列表]
        duplicate_files = []  # 重复文件列表（需要删除的）

        if IMAGE_RES_DIR.exists():
            for file_path in IMAGE_RES_DIR.iterdir():
                if file_path.is_file():
                    try:
                        file_md5 = calculate_md5(file_path)
                        if file_md5 not in md5_to_files:
                            md5_to_files[file_md5] = []
                        md5_to_files[file_md5].append(file_path)
                    except Exception as e:
                        print(f"  ⚠️  计算 MD5 失败: {file_path.name} - {e}")
                        continue

        # 找出重复文件（MD5 相同的文件，保留第一个，删除其他的）
        for file_md5, file_list in md5_to_files.items():
            if len(file_list) > 1:
                # 按文件名排序，保留第一个（文件名较小的）
                file_list.sort(key=lambda p: p.name)
                keep_file = file_list[0]
                duplicate_list = file_list[1:]

                print(f"🔍 发现 {len(file_list)} 个重复文件（MD5: {file_md5[:8]}...）:")
                print(f"   ✅ 保留: {keep_file.name}")
                for dup_file in duplicate_list:
                    print(f"   🗑️  标记删除: {dup_file.name}")
                    duplicate_files.append(dup_file)

                    # 更新 path_mapping：将重复文件的映射指向保留的文件
                    # 查找所有指向重复文件的映射，改为指向保留的文件
                    keep_relative = str(keep_file.relative_to(PROJECT_ROOT))
                    dup_relative = str(dup_file.relative_to(PROJECT_ROOT))

                    # 更新 path_mapping 中所有指向重复文件的值
                    for old_path, new_path in list(path_mapping.items()):
                        if new_path == dup_relative:
                            path_mapping[old_path] = keep_relative
                            print(f"      📝 更新映射: {old_path} → {keep_relative}")

                    # 更新 md5_mapping：将重复文件的 MD5 映射指向保留的文件
                    # 如果 MD5 映射中指向重复文件，改为指向保留的文件
                    for md5_hash, mapped_path in list(md5_mapping.items()):
                        if mapped_path == dup_relative:
                            md5_mapping[md5_hash] = keep_relative
                            print(f"      📝 更新 MD5 映射: {md5_hash[:8]}... → {keep_relative}")

        # 删除重复文件
        if duplicate_files:
            print()
            print(f"🗑️  开始删除 {len(duplicate_files)} 个重复文件...")
            deleted_duplicate_count = 0
            for dup_file in duplicate_files:
                try:
                    dup_file.unlink()
                    deleted_duplicate_count += 1
                    print(f"  ✅ 已删除重复文件: {dup_file.name}")
                except Exception as e:
                    print(f"  ⚠️  删除失败: {dup_file.name} - {e}")

            print()
            print(f"📊 重复文件删除统计:")
            print(f"  发现重复组: {len([f for f in md5_to_files.values() if len(f) > 1])} 组")
            print(f"  删除文件数: {deleted_duplicate_count} 个")
            print()
        else:
            print("  ✅ 未发现重复文件")
            print()

    # 第三阶段：所有文件复制成功后，删除旧文件
    if not dry_run and files_to_delete:
        print("=" * 60)
        print("🗑️  开始删除旧文件...")
        print("=" * 60)
        print()

        deleted_count = 0
        delete_failed_count = 0
        already_deleted_count = 0

        for old_file in files_to_delete:
            relative_path = str(old_file.relative_to(PROJECT_ROOT))

            # 检查文件是否存在
            if not old_file.exists():
                already_deleted_count += 1
                print(f"  ℹ️  文件已不存在（可能已删除）: {relative_path}")
                continue

            try:
                # 再次检查文件是否存在（可能在检查后、删除前被删除）
                if not old_file.exists():
                    already_deleted_count += 1
                    print(f"  ℹ️  文件已不存在（可能已删除）: {relative_path}")
                    continue

                old_file.unlink()
                deleted_count += 1
                print(f"  ✅ 已删除: {relative_path}")
            except FileNotFoundError:
                # 文件不存在，忽略
                already_deleted_count += 1
                print(f"  ℹ️  文件已不存在（可能已删除）: {relative_path}")
            except Exception as e:
                delete_failed_count += 1
                print(f"  ⚠️  删除失败: {relative_path} - {e}")

        print()
        print(f"📊 删除统计:")
        print(f"  成功删除: {deleted_count} 个")
        if already_deleted_count > 0:
            print(f"  已不存在: {already_deleted_count} 个")
        if delete_failed_count > 0:
            print(f"  删除失败: {delete_failed_count} 个")
        print()

        # 第三阶段：清理空文件夹
        print("=" * 60)
        print("🧹 清理空文件夹...")
        print("=" * 60)
        print()

        empty_dirs_removed = clean_empty_directories(PROJECT_ROOT / "assets", dry_run)
        if empty_dirs_removed:
            print(f"✅ 已清理 {empty_dirs_removed} 个空文件夹")
        else:
            print("ℹ️  未发现空文件夹")
        print()

    # 保存映射关系和 MD5 映射
    if not dry_run:
        IMAGE_PATH_MAPPING_FILE.parent.mkdir(parents=True, exist_ok=True)
        with open(IMAGE_PATH_MAPPING_FILE, 'w', encoding='utf-8') as f:
            json.dump(path_mapping, f, indent=2, ensure_ascii=False)
        print(f"✅ 映射关系已保存到: {IMAGE_PATH_MAPPING_FILE}")

        # 建立旧常量到新路径的映射（便于查找问题）
        print()
        print("📝 建立旧常量到新路径的映射关系...")
        old_assets_file = ASSETS_DART_FILE
        old_constant_to_new_path = {}  # "OldClass.oldConstant" -> "assets/ominImage/new_path.png"

        if old_assets_file.exists():
            # 解析旧的常量映射
            old_path_to_constant = parse_assets_file(old_assets_file)
            print(f"   找到 {len(old_path_to_constant)} 个旧常量")

            # 建立旧常量 -> 新路径的映射
            for old_path, new_path in path_mapping.items():
                old_constant = old_path_to_constant.get(old_path)
                if old_constant:
                    old_constant_to_new_path[old_constant] = new_path

            # 保存旧常量到新路径的映射
            constant_to_path_mapping_file = IMAGE_PATH_MAPPING_FILE.with_suffix('.constant_to_path.json')
            with open(constant_to_path_mapping_file, 'w', encoding='utf-8') as f:
                json.dump(old_constant_to_new_path, f, indent=2, ensure_ascii=False)
            print(f"✅ 旧常量到新路径映射已保存到: {constant_to_path_mapping_file}")
            print(f"   映射了 {len(old_constant_to_new_path)} 个常量")
        else:
            print(f"   ℹ️  未找到旧的 {ASSETS_DART_FILE.name}，跳过常量映射")

        # 保存 MD5 映射（用于后续匹配）
        md5_mapping_file = IMAGE_PATH_MAPPING_FILE.with_suffix('.md5.json')
        with open(md5_mapping_file, 'w', encoding='utf-8') as f:
            json.dump(md5_mapping, f, indent=2, ensure_ascii=False)
        print(f"✅ MD5 映射已保存到: {md5_mapping_file}")
        print()

    # 输出详细统计
    print("=" * 60)
    print("📊 重组完成统计:")
    print(f"  初始资源文件数: {len(asset_files)}")
    print(f"  已复制: {moved_count}")
    print(f"  跳过: {skipped_count}")
    if failed_count > 0:
        print(f"  失败: {failed_count}")
    if not dry_run and files_to_delete:
        print(f"  已删除旧文件: {len(files_to_delete)} 个")
    print(f"  映射关系: {len(path_mapping)} 条")
    print("=" * 60)
    print()

    # 验证移动后的资源数量
    if not dry_run:
        print("=" * 60)
        print("🔍 资源文件验证:")
        print("=" * 60)
        print()

        # 统计 imageRes 目录中的文件
        image_res_files = []
        if IMAGE_RES_DIR.exists():
            for file_path in IMAGE_RES_DIR.iterdir():
                if file_path.is_file():
                    ext = file_path.suffix.lower()
                    if ext in SUPPORTED_ASSET_FORMATS:
                        image_res_files.append(file_path)

        print(f"📁 imageRes 目录中的资源文件数: {len(image_res_files)}")
        print()

        # 对比分析
        print("📊 对比分析:")
        print(f"  初始资源文件: {len(asset_files)} 个")
        print(f"  移动后资源文件: {len(image_res_files)} 个")

        # 计算重复文件数量（使用之前删除的重复文件数量）
        # 注意：重复文件被删除是正常的，不应该算作遗漏
        # deleted_duplicate_count 在第二阶段已经计算并保存
        duplicate_count = deleted_duplicate_count if not dry_run else 0
        skipped_or_failed = skipped_count + failed_count

        # 计算实际应该有的文件数（考虑重复文件合并和跳过/失败的文件）
        # 预期文件数 = 初始文件数 - 重复文件数 - 跳过/失败的文件数
        expected_files = len(asset_files) - duplicate_count - skipped_or_failed

        print(f"  重复文件（已合并）: {duplicate_count} 个")
        if skipped_or_failed > 0:
            print(f"  跳过/失败的文件: {skipped_or_failed} 个")
        print(f"  预期最终文件数: {expected_files} 个")
        print()

        if len(image_res_files) == expected_files:
            print(f"  ✅ 文件数量一致（已考虑重复文件合并和跳过/失败的文件）")
        else:
            diff = len(image_res_files) - expected_files
            if diff > 0:
                print(f"  ⚠️  文件数量不一致，实际文件比预期多 {diff} 个")
            else:
                print(f"  ⚠️  文件数量不一致，实际文件比预期少 {abs(diff)} 个")

            # 找出遗漏的文件
            print()
            print("🔍 检查遗漏的文件...")

            # 建立新文件名的集合（去掉前缀和数字后缀）
            new_file_names = set()
            for new_file in image_res_files:
                name = new_file.stem
                # 去掉品牌前缀（例如 omin_）
                if name.lower().startswith(ASSET_NAME_PREFIX.lower()):
                    name = name[len(ASSET_NAME_PREFIX):]
                # 去掉数字后缀 _1, _2 等
                import re
                name = re.sub(r'_\d+$', '', name)
                new_file_names.add(name.lower() + new_file.suffix.lower())

            # 检查原始文件
            missing_files = []
            for original_path in asset_files:
                if not original_path.exists():
                    continue

                original_name = original_path.stem.lower() + original_path.suffix.lower()
                # 检查是否有对应的新文件
                found = False
                for new_name in new_file_names:
                    # 去掉前缀和数字后缀后比较
                    new_base = re.sub(r'_\d+$', '', new_name.replace(ASSET_NAME_PREFIX.lower(), ''))
                    if original_name == new_base:
                        found = True
                        break

                if not found:
                    missing_files.append(original_path)

            if missing_files:
                print(f"  ⚠️  发现 {len(missing_files)} 个可能遗漏的文件:")
                for missing_file in missing_files[:10]:  # 只显示前10个
                    relative_path = str(missing_file.relative_to(PROJECT_ROOT))
                    print(f"    - {relative_path}")
                if len(missing_files) > 10:
                    print(f"    ... 还有 {len(missing_files) - 10} 个文件")
            else:
                print(f"  ✅ 未发现遗漏的文件（差异可能是重名文件合并导致的）")

        print()

        # 按文件类型统计
        print("📊 按文件类型统计:")
        original_type_count = {}
        for file_path in asset_files:
            ext = file_path.suffix.lower()
            original_type_count[ext] = original_type_count.get(ext, 0) + 1

        new_type_count = {}
        for file_path in image_res_files:
            ext = file_path.suffix.lower()
            new_type_count[ext] = new_type_count.get(ext, 0) + 1

        all_types = set(original_type_count.keys()) | set(new_type_count.keys())
        for ext in sorted(all_types):
            original_count = original_type_count.get(ext, 0)
            new_count = new_type_count.get(ext, 0)
            status = "✅" if original_count == new_count else "⚠️"
            print(f"  {status} {ext or '(无扩展名)'}: 初始 {original_count} 个 → 移动后 {new_count} 个")

        print()
        print("=" * 60)
        print()

    # 输出映射关系预览
    print("📋 路径映射关系预览（前 10 条）:")
    for i, (old_path, new_path) in enumerate(list(path_mapping.items())[:10], 1):
        print(f"  {i}. {old_path}")
        print(f"     → {new_path}")

    if len(path_mapping) > 10:
        print(f"  ... 还有 {len(path_mapping) - 10} 条映射关系")

    print()
    print("💡 提示: 完整的映射关系已保存到映射文件中")
    print(f"   文件路径: {IMAGE_PATH_MAPPING_FILE}")
    print()

    if not dry_run:
        print("⚠️  注意: 原文件已删除，请确认映射关系后:")
        print("   1. 更新 pubspec.yaml")
        print("   2. 运行 generate_assets.dart 生成新常量")
        print("   3. 替换项目中的引用")
        print("   4. 对图片文件进行 hash 混淆（可选）")
        print()
        print("💡 提示: 如需恢复原文件，请从版本控制系统（Git）恢复")

    return path_mapping


def update_pubspec_yaml(dry_run: bool = False):
    """更新 pubspec.yaml，只保留 IMAGE_RES_DIR 对应的目录"""
    pubspec_path = PROJECT_ROOT / "pubspec.yaml"
    if not pubspec_path.exists():
        print(f"❌ 错误: pubspec.yaml 不存在: {pubspec_path}")
        return False

    print("=" * 60)
    print("📝 更新 pubspec.yaml...")
    print("=" * 60)
    print()

    with open(pubspec_path, 'r', encoding='utf-8') as f:
        lines = f.readlines()

    new_lines = []
    in_assets_section = False
    assets_written = False

    for line in lines:
        stripped = line.strip()

        # 检测 assets 部分开始
        if stripped == 'assets:':
            in_assets_section = True
            new_lines.append(line)
            continue

        # 在 assets 部分
        if in_assets_section:
            # 如果遇到新的顶级键（不以空格开头），退出 assets 部分
            if stripped and not stripped.startswith('#') and not line.startswith(' ') and not line.startswith('-'):
                in_assets_section = False
                # 如果还没写入新的 assets 配置，现在写入
                if not assets_written:
                    new_lines.append(f"    - {IMAGE_RES_DIR_PUBSPEC}\n")
                    assets_written = True
                new_lines.append(line)
                continue

            # 跳过旧的 assets 配置行
            if stripped.startswith('- ') and 'assets/' in stripped:
                continue

            # 保留注释和空行（在 assets 部分内）
            if stripped.startswith('#') or not stripped:
                new_lines.append(line)
                continue

            # 其他情况，退出 assets 部分
            in_assets_section = False
            if not assets_written:
                new_lines.append(f"    - {IMAGE_RES_DIR_PUBSPEC}\n")
                assets_written = True
            new_lines.append(line)
        else:
            new_lines.append(line)

    # 如果还在 assets 部分，添加新配置
    if in_assets_section and not assets_written:
        new_lines.append(f"    - {IMAGE_RES_DIR_PUBSPEC}\n")

    if dry_run:
        print("  [DRY RUN] 将更新 pubspec.yaml:")
        print("  - 移除所有旧的 assets 目录配置")
        print(f"  - 添加: {IMAGE_RES_DIR_PUBSPEC}")
        print()
    else:
        # 备份原文件
        backup_path = pubspec_path.with_suffix('.yaml.bak')
        import shutil
        shutil.copy2(pubspec_path, backup_path)
        print(f"✅ 已备份原文件到: {backup_path}")

        # 写入新内容
        with open(pubspec_path, 'w', encoding='utf-8') as f:
            f.writelines(new_lines)
        print(f"✅ 已更新 pubspec.yaml")
        print()

    return True


def parse_assets_file(assets_file: Path) -> Dict[str, str]:
    """解析 ASSETS_DART_FILE，返回路径 -> 常量名的映射"""
    if not assets_file.exists():
        return {}

    path_to_constant = {}  # 路径 -> "ClassName.constantName"
    current_class = None

    with open(assets_file, 'r', encoding='utf-8') as f:
        for line in f:
            line = line.strip()

            # 检测类定义
            if line.startswith('class ') and line.endswith(' {'):
                current_class = line.split()[1].split('(')[0]
                continue

            # 检测常量定义: static const String constantName = 'path';
            if current_class and 'static const String' in line and '=' in line:
                try:
                    # 提取常量名和路径
                    parts = line.split('=')
                    if len(parts) == 2:
                        constant_part = parts[0].strip()
                        path_part = parts[1].strip().rstrip(';')

                        # 提取常量名
                        constant_name = constant_part.split()[-1]

                        # 提取路径（去掉引号）
                        path = path_part.strip("'\"")

                        if path and constant_name:
                            full_constant = f"{current_class}.{constant_name}"
                            path_to_constant[path] = full_constant
                except:
                    pass

    return path_to_constant


def clean_old_asset_classes(assets_file: Path, dry_run: bool = False) -> bool:
    """
    清理旧的常量类，只保留基于 imageRes 目录的新类
    删除所有基于旧目录结构的类（如 ThirdPayAsset, HomeAsset 等）
    """
    if not assets_file.exists():
        return False

    try:
        with open(assets_file, 'r', encoding='utf-8') as f:
            content = f.read()

        original_content = content

        # 查找所有类定义
        import re
        # 匹配类定义：class ClassName {
        class_pattern = r'class\s+(\w+)\s*\{'
        classes = re.findall(class_pattern, content)

        # 识别新类（基于 imageRes 目录的类，通常是 ImageResAsset）
        # 和旧类（基于旧目录结构的类，如 ThirdPayAsset, HomeAsset 等）
        new_classes = []
        old_classes = []

        for class_name in classes:
            # 检查类中的常量路径，判断是新类还是旧类
            # 新类的路径都是 IMAGE_RES_DIR_PUBSPEC 开头
            class_start = content.find(f'class {class_name}')
            if class_start == -1:
                continue

            # 找到类的结束位置（下一个 class 或文件结束）
            next_class = content.find('\nclass ', class_start + 1)
            if next_class == -1:
                class_content = content[class_start:]
            else:
                class_content = content[class_start:next_class]

            # 检查类中的路径
            if IMAGE_RES_DIR_PUBSPEC in class_content:
                new_classes.append(class_name)
            else:
                old_classes.append(class_name)

        if not old_classes:
            if dry_run:
                print("   [DRY RUN] 未找到需要删除的旧类")
            else:
                print("   ℹ️  未找到需要删除的旧类")
            return False

        print(f"   找到 {len(new_classes)} 个新类: {', '.join(new_classes)}")
        print(f"   找到 {len(old_classes)} 个旧类: {', '.join(old_classes)}")

        if dry_run:
            print(f"   [DRY RUN] 将删除 {len(old_classes)} 个旧类")
            return True

        # 删除旧类（从后往前删除，避免索引问题）
        # 先收集所有需要删除的位置
        deletions = []  # [(start_pos, end_pos), ...]

        for old_class in old_classes:
            # 找到类定义的开始
            class_start_pattern = rf'class\s+{old_class}\s*\{{'
            match = re.search(class_start_pattern, content)
            if not match:
                continue

            start_pos = match.start()

            # 找到类的结束（匹配大括号）
            brace_count = 0
            end_pos = start_pos
            in_class = False

            for i in range(start_pos, len(content)):
                if content[i] == '{':
                    brace_count += 1
                    in_class = True
                elif content[i] == '}':
                    brace_count -= 1
                    if in_class and brace_count == 0:
                        end_pos = i + 1
                        break

            # 向前查找空行（删除前面的空行）
            line_start = content.rfind('\n', 0, start_pos)
            if line_start == -1:
                line_start = 0
            else:
                # 检查是否是空行
                if line_start > 0:
                    prev_line_end = content.rfind('\n', 0, line_start)
                    if prev_line_end == -1:
                        prev_line_end = 0
                    else:
                        prev_line_end += 1
                    if content[prev_line_end:line_start].strip():
                        line_start = start_pos
                    else:
                        line_start += 1
                else:
                    line_start += 1

            # 向后查找空行（删除后面的空行）
            line_end = content.find('\n', end_pos)
            if line_end == -1:
                line_end = len(content)
            else:
                # 检查下一行是否为空
                next_line_start = line_end + 1
                next_line_end = content.find('\n', next_line_start)
                if next_line_end == -1:
                    next_line_end = len(content)
                if content[next_line_start:next_line_end].strip():
                    line_end = end_pos
                else:
                    line_end += 1

            deletions.append((line_start, line_end))

        # 从后往前删除（避免索引变化）
        deletions.sort(reverse=True)
        for start_pos, end_pos in deletions:
            content = content[:start_pos] + content[end_pos:]

        # 保存清理后的内容
        with open(assets_file, 'w', encoding='utf-8') as f:
            f.write(content)

        return True

    except Exception as e:
        print(f"   ❌ 清理失败: {e}")
        return False


def detect_missing_constants_from_flutter_analyze() -> List[Dict[str, str]]:
    """
    通过运行 flutter analyze 获取编译错误，找出不存在的常量引用（高效方式）
    返回错误列表：[{'file': 'path/to/file.dart', 'line': '123', 'constant': 'constantName', 'class': 'ClassName', 'full_constant': 'ClassName.constantName'}]
    """
    print("=" * 60)
    print("🔍 运行 Flutter 分析获取编译错误...")
    print("=" * 60)
    print()

    errors = []

    try:
        # 运行 flutter analyze 获取错误
        flutter_cmd_str = ' '.join(FLUTTER_CMD)
        print(f"  ⏳ 正在运行: {flutter_cmd_str} analyze...")
        result = subprocess.run(
            FLUTTER_CMD + ['analyze'],
            cwd=PROJECT_ROOT,
            capture_output=True,
            text=True,
            timeout=120
        )

        # 解析输出，查找常量引用错误
        # 错误格式示例：
        # lib/file.dart:123:45: Error: Member not found: 'assetSvgIcon'.
        #   ImageresAsset.assetSvgIcon,
        #              ^^^^^^^^^^^^^^
        # 或者跨行格式：
        # lib/file.dart:207:6: Error: Member not found: 'assetSvgCommonCircleSelected'.
        #     .assetSvgCommonCircleSelected
        #      ^^^^^^^^^^^^^^^^^^^^^^^^^^^^
        import re

        # 匹配错误模式
        # 格式1: lib/file.dart:line:column: Error: Member not found: 'constantName'.
        # 格式2: error • The getter 'constantName' isn't defined for the type 'ClassName' • lib/file.dart:line:column • undefined_getter
        # 注意：常量名可能在单引号中，也可能没有

        # 格式1：传统格式
        error_pattern1 = re.compile(
            r'^(\S+\.dart):(\d+):\d+:\s+Error:\s+Member not found:\s+[\'"]?(\w+)[\'"]?\.?',
            re.MULTILINE
        )

        # 格式2：新格式 (error • The getter 'constantName' isn't defined...)
        # 使用更宽松的匹配，因为格式可能有变化
        error_pattern2 = re.compile(
            r"error.*?The getter\s+['\"](\w+)['\"]\s+isn't defined.*?type\s+['\"]?(\w+Asset)['\"]?.*?(\S+\.dart):(\d+):\d+",
            re.MULTILINE | re.IGNORECASE
        )

        # 匹配类名模式（从错误上下文提取）
        # 格式1:   ClassName.constantName,  (同一行)
        # 格式2:   .constantName  (跨行，类名在前一行)
        class_pattern_same_line = re.compile(
            r'^\s*(\w+Asset)\.(\w+),?\s*$',
            re.MULTILINE
        )
        class_pattern_multiline = re.compile(
            r'^\s*\.(\w+)\s*$',
            re.MULTILINE
        )

        # 合并 stdout 和 stderr
        full_output = result.stdout + '\n' + result.stderr
        output_lines = full_output.split('\n')

        # 调试：输出包含错误信息的行
        error_lines = [line for line in output_lines if 'error' in line.lower() and ("isn't defined" in line or "Member not found" in line)]
        if error_lines:
            print(f"  📋 发现 {len(error_lines)} 行包含错误信息（前20行）:")
            for idx, line in enumerate(error_lines[:20]):
                print(f"    [{idx}] {line}")
            print()

        i = 0
        while i < len(output_lines):
            line = output_lines[i]

            # 查找错误行（尝试两种格式）
            error_match = None
            file_path = None
            line_num = None
            const_name = None
            class_name = None

            # 格式1：传统格式
            error_match = error_pattern1.search(line)
            if error_match:
                file_path = error_match.group(1)
                line_num = error_match.group(2)
                const_name = error_match.group(3)

            # 格式2：新格式 (error • The getter 'constantName' isn't defined...)
            if not error_match:
                error_match = error_pattern2.search(line)
                if error_match:
                    const_name = error_match.group(1)
                    class_name = error_match.group(2)  # 直接从错误信息中提取类名
                    file_path = error_match.group(3)
                    line_num = error_match.group(4)

            if error_match and file_path and line_num and const_name:
                # 如果类名已经在格式2中提取到了，跳过查找
                if not class_name:
                    # 方法1: 查找同一行的类名（ClassName.constantName）
                    for j in range(max(0, i-2), min(len(output_lines), i+3)):
                        context_line = output_lines[j]
                        class_match = class_pattern_same_line.search(context_line)
                        if class_match and class_match.group(2) == const_name:
                            class_name = class_match.group(1)
                            break

                # 方法2: 查找跨行的类名（.constantName，类名在前一行）
                if not class_name:
                    for j in range(max(0, i-2), min(len(output_lines), i+3)):
                        context_line = output_lines[j]
                        multiline_match = class_pattern_multiline.search(context_line)
                        if multiline_match and multiline_match.group(1) == const_name:
                            # 查找前一行是否有类名
                            if j > 0:
                                prev_line = output_lines[j-1]
                                class_match = re.search(r'(\w+Asset)\s*$', prev_line)
                                if class_match:
                                    class_name = class_match.group(1)
                                    break

                # 方法3: 从文件内容中查找
                if not class_name:
                    try:
                        dart_file = PROJECT_ROOT / file_path
                        if dart_file.exists():
                            with open(dart_file, 'r', encoding='utf-8') as f:
                                file_content = f.read()

                            # 在指定行附近查找常量引用
                            lines = file_content.split('\n')
                            target_line_idx = int(line_num) - 1

                            # 在目标行前后查找（扩大范围以处理跨行）
                            for offset in range(-5, 3):
                                check_idx = target_line_idx + offset
                                if 0 <= check_idx < len(lines):
                                    check_line = lines[check_idx]

                                    # 尝试同一行匹配
                                    class_match = class_pattern_same_line.search(check_line)
                                    if class_match and class_match.group(2) == const_name:
                                        class_name = class_match.group(1)
                                        break

                                    # 尝试跨行匹配（当前行是 .constantName）
                                    if offset == 0 or offset == 1:
                                        multiline_match = class_pattern_multiline.search(check_line)
                                        if multiline_match and multiline_match.group(1) == const_name:
                                            # 查找前一行
                                            if check_idx > 0:
                                                prev_line = lines[check_idx - 1]
                                                class_match = re.search(r'(\w+Asset)\s*$', prev_line)
                                                if class_match:
                                                    class_name = class_match.group(1)
                                                    break
                    except Exception as e:
                        # 调试输出
                        if i < 10:  # 只输出前几个错误
                            print(f"  ⚠️  解析文件失败 {file_path}:{line_num} - {e}")

                # 如果还是没找到，使用默认类名（通常是 ImageresAsset）
                if not class_name:
                    class_name = "ImageresAsset"  # 默认类名

                errors.append({
                    'file': file_path,
                    'line': line_num,
                    'constant': const_name,
                    'class': class_name,
                    'full_constant': f"{class_name}.{const_name}"
                })

            i += 1

        # 检查返回码和输出
        if result.returncode != 0:
            print(f"  ℹ️  Flutter 分析返回码: {result.returncode} (非0表示有错误)")
            print(f"  ℹ️  stdout 长度: {len(result.stdout)} 字符")
            print(f"  ℹ️  stderr 长度: {len(result.stderr)} 字符")

            # 检查输出中是否包含 "Member not found"
            if 'Member not found' in full_output:
                print(f"  ✅ 输出中包含 'Member not found'，但解析到 {len(errors)} 个错误")
                if len(errors) == 0:
                    print(f"  ⚠️  警告：检测到错误但解析失败，将使用文件扫描模式")
                    print()
                    return detect_missing_constants_from_scan()
            print()

        if errors:
            print(f"  ✅ 从 Flutter 分析中提取到 {len(errors)} 个常量引用错误")
            print()
            print(f"  ⚠️  发现 {len(errors)} 个不存在的常量引用:")
            for error in errors[:20]:  # 只显示前20个
                print(f"    - {error['file']}:{error['line']} - {error['full_constant']}")
            if len(errors) > 20:
                print(f"    ... 还有 {len(errors) - 20} 个错误")
            print()
        else:
            # 如果没有找到错误，但返回码非0，尝试使用文件扫描模式
            if result.returncode != 0:
                print("  ⚠️  Flutter 分析有错误但未解析到常量错误，切换到文件扫描模式")
                print()
                return detect_missing_constants_from_scan()
            else:
                print("  ✅ 所有常量引用都存在")
                print()

    except subprocess.TimeoutExpired:
        print("  ⚠️  Flutter 分析超时，将使用文件扫描方式")
        print()
        return detect_missing_constants_from_scan()
    except Exception as e:
        print(f"  ⚠️  运行 Flutter 分析失败: {e}")
        print("  ℹ️  将使用文件扫描方式")
        print()
        return detect_missing_constants_from_scan()

    return errors


def detect_missing_constants_from_scan() -> List[Dict[str, str]]:
    """
    通过扫描 Dart 文件检测常量引用（备用方式，当 Flutter 分析失败时使用）
    返回错误列表：[{'file': 'path/to/file.dart', 'line': '123', 'constant': 'constantName', 'class': 'ClassName', 'full_constant': 'ClassName.constantName'}]
    """
    print("  🔄 切换到文件扫描模式...")
    print()

    errors = []

    try:
        # 读取 ASSETS_DART_FILE，建立所有可用常量的集合
        assets_file = ASSETS_DART_FILE
        if not assets_file.exists():
            print(f"  ⚠️  {ASSETS_DART_FILE.name} 不存在，跳过检测")
            return errors

        with open(assets_file, 'r', encoding='utf-8') as f:
            assets_content = f.read()

        # 提取所有常量名（格式: static const String constName = ...）
        import re
        available_constants = set()
        const_pattern = r'static\s+const\s+String\s+(\w+)\s*='
        for match in re.finditer(const_pattern, assets_content):
            available_constants.add(match.group(1))

        # 提取类名
        class_match = re.search(r'class\s+(\w+Asset)\s*{', assets_content)
        if not class_match:
            print("  ⚠️  未找到 Asset 类，跳过检测")
            return errors

        asset_class_name = class_match.group(1)
        print(f"  📖 已加载 {len(available_constants)} 个可用常量（类: {asset_class_name}）")

        # 扫描所有 Dart 文件（排除 generated 目录）
        lib_dir = PROJECT_ROOT / "lib"
        dart_files = []
        for dart_file in lib_dir.rglob("*.dart"):
            if "generated" not in str(dart_file):
                dart_files.append(dart_file)

        print(f"  📁 扫描 {len(dart_files)} 个 Dart 文件...")
        print()

        # 匹配所有 Asset 类名的常量引用（包括旧类名和新类名）
        # 格式1: ClassName.constantName (同一行)
        # 格式2: ClassName\n    .constantName (跨行)
        # 匹配任何以 Asset 结尾的类名
        asset_class_pattern = r'\b(\w+Asset)\s*\.\s*(\w+)\b'
        asset_class_pattern_multiline = r'\b(\w+Asset)\s*\n\s*\.\s*(\w+)\b'

        for dart_file in dart_files:
            try:
                with open(dart_file, 'r', encoding='utf-8') as f:
                    content = f.read()

                # 查找所有 Asset 类名的常量引用（同一行）
                matches = list(re.finditer(asset_class_pattern, content, re.MULTILINE))

                # 查找跨行常量引用
                multiline_matches = list(re.finditer(asset_class_pattern_multiline, content, re.MULTILINE))

                # 合并所有匹配
                all_matches = matches + multiline_matches

                for match in all_matches:
                    class_name = match.group(1)
                    const_name = match.group(2)

                    # 检查：如果类名不是新生成的类名，说明是旧类名，需要替换
                    # 或者类名是新类名但常量不存在，也需要修复
                    if class_name != asset_class_name or const_name not in available_constants:
                        # 计算行号（使用匹配开始位置）
                        line_num = content[:match.start()].count('\n') + 1
                        errors.append({
                            'file': str(dart_file.relative_to(PROJECT_ROOT)),
                            'line': str(line_num),
                            'constant': const_name,
                            'class': class_name,
                            'full_constant': f"{class_name}.{const_name}"
                        })

            except Exception as e:
                # 跳过无法读取的文件
                continue

        if errors:
            print(f"  ⚠️  发现 {len(errors)} 个不存在的常量引用")
        else:
            print("  ✅ 所有常量引用都存在")
        print()

    except Exception as e:
        print(f"  ⚠️  检测失败: {e}")
        print()

    return errors


def parse_error_messages(error_text: str) -> List[Dict[str, str]]:
    """
    解析报错信息，提取文件路径、行号、常量名
    报错格式：
    lib/path/to/file.dart:line:column: Error: Member not found: 'constantName'.
        .constantName
         ^^^^^^^^^^^

    返回: [{'file': 'lib/path/to/file.dart', 'line': 'line', 'constant': 'constantName', 'class': 'ClassName', 'full_constant': 'ClassName.constantName'}]
    """
    errors = []
    lines = error_text.split('\n')

    i = 0
    while i < len(lines):
        line = lines[i].strip()

        # 匹配错误行：lib/path/to/file.dart:line:column: Error: Member not found: 'constantName'.
        error_pattern = r'^(.+\.dart):(\d+):\d+:\s*Error:\s*Member\s+not\s+found:\s*[\'"](\w+)[\'"]\.?$'
        error_match = re.match(error_pattern, line)

        if error_match:
            file_path = error_match.group(1)
            line_num = error_match.group(2)
            const_name = error_match.group(3)

            # 查找类名：在错误行附近查找 ClassName.constantName 或 ClassName\n    .constantName
            class_name = None

            # 方法1: 查找同一行的类名（ClassName.constantName）
            if i > 0:
                prev_line = lines[i-1].strip()
                class_match = re.search(r'\b(\w+Asset)\s*\.\s*' + re.escape(const_name) + r'\b', prev_line)
                if class_match:
                    class_name = class_match.group(1)

            # 方法2: 查找跨行的类名（ClassName\n    .constantName）
            if not class_name and i + 1 < len(lines):
                next_line = lines[i+1].strip()
                if next_line.startswith('.' + const_name):
                    # 查找前一行或前几行的类名
                    for j in range(max(0, i-5), i):
                        check_line = lines[j].strip()
                        class_match = re.search(r'\b(\w+Asset)\s*$', check_line)
                        if class_match:
                            class_name = class_match.group(1)
                            break

            # 方法3: 从实际文件中查找
            if not class_name:
                try:
                    dart_file = PROJECT_ROOT / file_path
                    if dart_file.exists():
                        with open(dart_file, 'r', encoding='utf-8') as f:
                            file_content = f.read()

                        file_lines = file_content.split('\n')
                        target_line_idx = int(line_num) - 1

                        # 在目标行前后查找类名
                        for offset in range(-5, 3):
                            check_idx = target_line_idx + offset
                            if 0 <= check_idx < len(file_lines):
                                check_line = file_lines[check_idx]

                                # 尝试同一行匹配
                                class_match = re.search(r'\b(\w+Asset)\s*\.\s*' + re.escape(const_name) + r'\b', check_line)
                                if class_match:
                                    class_name = class_match.group(1)
                                    break

                                # 尝试跨行匹配（当前行是 .constantName，前一行是 ClassName）
                                if check_line.strip().startswith('.' + const_name):
                                    if check_idx > 0:
                                        prev_check_line = file_lines[check_idx - 1]
                                        class_match = re.search(r'\b(\w+Asset)\s*$', prev_check_line)
                                        if class_match:
                                            class_name = class_match.group(1)
                                            break
                except Exception as e:
                    pass

            # 如果还是找不到类名，使用默认值（通常是 ImageresAsset）
            if not class_name:
                # 尝试从 ASSETS_DART_FILE 中获取类名
                assets_file = ASSETS_DART_FILE
                if assets_file.exists():
                    try:
                        with open(assets_file, 'r', encoding='utf-8') as f:
                            assets_content = f.read()
                        class_match = re.search(r'class\s+(\w+Asset)\s*{', assets_content)
                        if class_match:
                            class_name = class_match.group(1)
                    except:
                        pass

                if not class_name:
                    class_name = 'ImageresAsset'  # 默认值

            errors.append({
                'file': file_path,
                'line': line_num,
                'constant': const_name,
                'class': class_name,
                'full_constant': f"{class_name}.{const_name}"
            })

        i += 1

    return errors


def fix_constants_from_errors(error_text: str, dry_run: bool = False) -> bool:
    """
    根据报错信息修复常量引用
    """
    print("=" * 60)
    print("🔧 根据报错信息修复常量引用...")
    print("=" * 60)
    print()

    # 解析报错信息
    print("📖 解析报错信息...")
    errors = parse_error_messages(error_text)

    if not errors:
        print("⚠️  未找到有效的报错信息")
        return False

    print(f"   找到 {len(errors)} 个错误")
    print()

    # 读取映射文件
    mapping_file = PROJECT_ROOT / 'scripts' / 'image_path_mapping.json'
    constant_mapping_file = PROJECT_ROOT / 'scripts' / 'image_path_mapping.constant_mapping.json'

    if not mapping_file.exists():
        print("❌ 错误: 找不到 path_mapping.json 文件")
        print("   请先运行重组功能: python3 scripts/obfuscate_images.py")
        return False

    # 读取常量映射
    constant_mapping = {}
    if constant_mapping_file.exists():
        with open(constant_mapping_file, 'r', encoding='utf-8') as f:
            constant_mapping = json.load(f)
        print(f"✅ 已加载常量映射: {len(constant_mapping)} 条")
    else:
        print(f"⚠️  未找到常量映射文件，将尝试从 {ASSETS_DART_FILE.name} 中查找")

    # 读取 ASSETS_DART_FILE，建立常量名到路径的映射
    assets_file = ASSETS_DART_FILE
    if not assets_file.exists():
        print(f"❌ 错误: {ASSETS_DART_FILE.name} 不存在")
        return False

    with open(assets_file, 'r', encoding='utf-8') as f:
        assets_content = f.read()

    # 提取所有常量名和路径
    import re
    constant_to_path = {}  # constantName -> path
    class_name = None

    class_match = re.search(r'class\s+(\w+Asset)\s*{', assets_content)
    if class_match:
        class_name = class_match.group(1)

    const_pattern = r'static\s+const\s+String\s+(\w+)\s*=\s*[\'"]([^\'"]+)[\'"]'
    for match in re.finditer(const_pattern, assets_content):
        const_name = match.group(1)
        const_path = match.group(2)
        constant_to_path[const_name] = const_path

    print(f"✅ 已加载 {len(constant_to_path)} 个可用常量（类: {class_name}）")
    print()

    # 修复每个错误
    fixed_count = 0
    failed_count = 0

    for error in errors:
        file_path = error['file']
        const_name = error['constant']
        old_class = error['class']
        full_constant = error['full_constant']

        dart_file = PROJECT_ROOT / file_path
        if not dart_file.exists():
            print(f"⚠️  文件不存在: {file_path}")
            failed_count += 1
            continue

        try:
            with open(dart_file, 'r', encoding='utf-8') as f:
                content = f.read()

            original_content = content

            # 方法1: 从常量映射中查找
            new_constant = None
            if full_constant in constant_mapping:
                new_constant = constant_mapping[full_constant]
                print(f"✅ 找到映射: {full_constant} → {new_constant}")
            else:
                # 方法2: 通过常量名模糊匹配（查找相似名称的常量）
                # 尝试直接匹配
                if const_name in constant_to_path:
                    new_constant = f"{class_name}.{const_name}"
                    print(f"✅ 直接匹配: {const_name} → {new_constant}")
                else:
                    # 尝试模糊匹配（去掉前缀、后缀等）
                    # 例如：assetSvgCommonCircleSelected -> assetSvg{ASSET_BRAND}IconsCommonCircleSelected
                    # 策略：
                    # 1. 去掉可能的旧前缀（如 IconsAsset 的常量可能没有 ASSET_BRAND 前缀）
                    # 2. 查找包含相同后缀的常量
                    # 3. 计算相似度
                    best_match = None
                    best_score = 0

                    # 提取常量名的关键部分（去掉可能的旧前缀）
                    # 例如：assetSvgCommonCircleSelected -> CommonCircleSelected
                    # 例如：assetSvg{ASSET_BRAND}AuthDocument -> AuthDocument (去掉 ASSET_BRAND 前缀)
                    const_key_parts = []
                    if const_name.startswith('asset'):
                        # 去掉 asset 前缀，提取类型和名称
                        # assetSvgCommonCircleSelected -> SvgCommonCircleSelected
                        remaining = const_name[5:]  # 去掉 'asset'
                        # 提取类型（Svg, Png, Jpg等）
                        type_match = re.match(r'^([A-Z][a-z]+)', remaining)
                        if type_match:
                            const_type = type_match.group(1)
                            const_name_part = remaining[len(const_type):]

                            # 如果常量名已经包含 ASSET_BRAND 前缀，去掉它
                            # 例如：{ASSET_BRAND}AuthDocument -> AuthDocument
                            if const_name_part.lower().startswith(ASSET_BRAND.lower()):
                                const_name_part = const_name_part[len(ASSET_BRAND):]

                            const_key_parts.append(const_name_part.lower())

                    # 如果提取失败，使用整个常量名的小写（也去掉可能的 ASSET_BRAND 前缀）
                    if not const_key_parts:
                        key_part = const_name.lower()
                        if key_part.startswith('asset'):
                            key_part = key_part[5:]
                            # 去掉类型前缀
                            type_match = re.match(r'^[a-z]+', key_part)
                            if type_match:
                                key_part = key_part[len(type_match.group(0)):]
                        # 去掉 ASSET_BRAND 前缀
                        if key_part.startswith(ASSET_BRAND.lower()):
                            key_part = key_part[len(ASSET_BRAND):]
                        const_key_parts.append(key_part)

                    for available_const in constant_to_path.keys():
                        # 策略1: 完全包含匹配（原常量名完全包含在新常量名中，或反之）
                        if const_name.lower() in available_const.lower():
                            score = len(const_name) * 3  # 完全包含，高分
                            # 如果原常量名不包含 dark，优先选择非 dark 版本
                            if 'dark' not in const_name.lower() and 'dark' not in available_const.lower():
                                score += 100  # 非 dark 版本额外加分
                            elif 'dark' in const_name.lower() and 'dark' in available_const.lower():
                                score += 100  # 如果原常量是 dark，优先选择 dark 版本
                            if score > best_score:
                                best_score = score
                                best_match = available_const
                        elif available_const.lower() in const_name.lower():
                            score = len(available_const) * 3
                            # 如果原常量名不包含 dark，优先选择非 dark 版本
                            if 'dark' not in const_name.lower() and 'dark' not in available_const.lower():
                                score += 100
                            elif 'dark' in const_name.lower() and 'dark' in available_const.lower():
                                score += 100
                            if score > best_score:
                                best_score = score
                                best_match = available_const
                        else:
                            # 策略2: 后缀匹配（检查常量名的后半部分是否匹配）
                            # 例如：assetSvgCommonCircleSelected 和 assetSvg{ASSET_BRAND}IconsCommonCircleSelected
                            # 应该匹配，因为它们都以 CommonCircleSelected 结尾
                            for key_part in const_key_parts:
                                if available_const.lower().endswith(key_part):
                                    # 后缀完全匹配，高分
                                    score = len(key_part) * 2
                                    # 如果原常量名不包含 dark，优先选择非 dark 版本
                                    if 'dark' not in const_name.lower() and 'dark' not in available_const.lower():
                                        score += 100
                                    elif 'dark' in const_name.lower() and 'dark' in available_const.lower():
                                        score += 100
                                    if score > best_score:
                                        best_score = score
                                        best_match = available_const
                                elif key_part.endswith(available_const.lower()[-len(key_part):] if len(available_const) > len(key_part) else ''):
                                    # 部分后缀匹配
                                    score = len(key_part)
                                    # 如果原常量名不包含 dark，优先选择非 dark 版本
                                    if 'dark' not in const_name.lower() and 'dark' not in available_const.lower():
                                        score += 100
                                    elif 'dark' in const_name.lower() and 'dark' in available_const.lower():
                                        score += 100
                                    if score > best_score:
                                        best_score = score
                                        best_match = available_const

                            # 策略3: 如果后缀匹配失败，尝试查找包含关键部分的常量
                            # 例如：assetSvg{ASSET_BRAND}AuthDocument -> assetSvg{ASSET_BRAND}IdentityAuthDocument
                            if not best_match:
                                for key_part in const_key_parts:
                                    if key_part in available_const.lower():
                                        # 计算共同字符数（更精确的相似度）
                                        common_chars = len(set(const_name.lower()) & set(available_const.lower()))
                                        # 如果关键部分在常量名中，额外加分
                                        score = common_chars + len(key_part)
                                        # 如果原常量名不包含 dark，优先选择非 dark 版本
                                        if 'dark' not in const_name.lower() and 'dark' not in available_const.lower():
                                            score += 100
                                        elif 'dark' in const_name.lower() and 'dark' in available_const.lower():
                                            score += 100
                                        if score > best_score:
                                            best_score = score
                                            best_match = available_const

                    if best_match:
                        new_constant = f"{class_name}.{best_match}"
                        print(f"✅ 模糊匹配: {const_name} → {best_match}")
                    else:
                        print(f"⚠️  未找到匹配: {const_name}")
                        print(f"   提示: 请检查 {ASSETS_DART_FILE.name} 中是否有类似的常量名")
                        failed_count += 1
                        continue

            if new_constant:
                # 替换常量引用
                # 支持同一行和跨行两种格式
                new_class, new_const = new_constant.split('.', 1)

                patterns = [
                    # 格式1: ClassName.constantName (同一行)
                    (rf'\b{re.escape(old_class)}\s*\.\s*{re.escape(const_name)}\b', new_constant),
                    # 格式2: ClassName\n    .constantName (跨行，带缩进)
                    (rf'\b{re.escape(old_class)}\s*\n\s+\.\s*{re.escape(const_name)}\b', f"{new_class}\n    .{new_const}"),
                    # 格式3: ClassName\n.constantName (跨行，无缩进)
                    (rf'\b{re.escape(old_class)}\s*\n\.\s*{re.escape(const_name)}\b', f"{new_class}\n.{new_const}"),
                ]

                replaced = False
                for pattern, replacement in patterns:
                    new_content = re.sub(pattern, replacement, content, flags=re.MULTILINE | re.DOTALL)
                    if new_content != content:
                        content = new_content
                        replaced = True
                        break

                if replaced:
                    if not dry_run:
                        with open(dart_file, 'w', encoding='utf-8') as f:
                            f.write(content)
                        print(f"  ✅ 已修复: {file_path}:{error['line']}")
                    else:
                        print(f"  [DRY RUN] 将修复: {file_path}:{error['line']}")
                    fixed_count += 1
                else:
                    print(f"  ⚠️  未找到匹配的常量引用: {file_path}:{error['line']}")
                    print(f"   尝试查找: {old_class}.{const_name}")
                    failed_count += 1

        except Exception as e:
            print(f"  ❌ 修复失败: {file_path} - {e}")
            failed_count += 1

        print()

    print("=" * 60)
    print(f"📊 修复完成: 成功 {fixed_count} 个，失败 {failed_count} 个")
    print("=" * 60)
    print()

    return fixed_count > 0


def replace_project_references(path_mapping: Dict[str, str], dry_run: bool = False, target_errors: Optional[List[Dict[str, str]]] = None):
    """替换项目中的图片引用（包括字符串路径和常量引用）"""
    print("=" * 60)
    print("🔄 替换项目中的图片引用...")
    print("=" * 60)
    print()

    # 先检测不存在的常量引用（如果可能）
    missing_constants = []
    if not dry_run:
        try:
            missing_constants = detect_missing_constants()
        except:
            pass  # 如果检测失败，继续使用智能匹配

    # 加载映射关系
    if not path_mapping:
        if IMAGE_PATH_MAPPING_FILE.exists():
            with open(IMAGE_PATH_MAPPING_FILE, 'r', encoding='utf-8') as f:
                path_mapping = json.load(f)
        else:
            print("❌ 错误: 未找到映射文件，请先运行图片重组")
            return

    # 迁移表使用新名称，旧仓库里仍可能引用替换前的资源路径。
    path_mapping = dict(path_mapping)
    for source, target in list(path_mapping.items()):
        if source.startswith("assets/imageRes/coinvex_msx_"):
            previous = source.replace("/coinvex_msx_", "/coinvex_jupay_", 1)
            path_mapping.setdefault(previous, target)

    # 备份旧的 ASSETS_DART_FILE
    old_assets_file = ASSETS_DART_FILE
    old_assets_backup = ASSETS_DART_BACKUP_FILE

    if old_assets_file.exists():
        import shutil
        shutil.copy2(old_assets_file, old_assets_backup)
        print(f"✅ 已备份旧的 {ASSETS_DART_FILE.name} 到: {old_assets_backup}")
        print()

    # 解析旧的常量映射
    print(f"📖 解析旧的 {ASSETS_DART_FILE.name}...")
    old_path_to_constant = parse_assets_file(old_assets_file)
    print(f"   找到 {len(old_path_to_constant)} 个旧常量")

    # 运行 generate_assets.dart 生成新的常量
    # 注意：在调用此函数之前，应该已经更新了 pubspec.yaml
    print()
    print("🔄 运行 generate_assets.dart 生成新常量...")
    print(f"   （这一步会基于新的 {IMAGE_RES_DIR_PUBSPEC} 目录生成新的常量类）")
    print()
    try:
        result = subprocess.run(
            DART_CMD + ['scripts/generate_assets.dart'],
            cwd=PROJECT_ROOT,
            capture_output=True,
            text=True,
            timeout=60
        )
        if result.returncode == 0:
            print("✅ 新常量已生成")
            if result.stdout and result.stdout.strip():
                # 只显示关键输出，避免太多信息
                output_lines = result.stdout.strip().split('\n')
                for line in output_lines[-3:]:  # 只显示最后3行
                    if line.strip():
                        print(f"   {line}")
        else:
            print(f"⚠️  生成常量时出现警告或错误:")
            if result.stderr and result.stderr.strip():
                print(f"   错误信息: {result.stderr.strip()}")
            if result.stdout and result.stdout.strip():
                print(f"   输出信息: {result.stdout.strip()}")
            print()
            print("   ⚠️  警告: generate_assets.dart 执行失败，但将继续尝试替换引用")
            dart_cmd_str = ' '.join(DART_CMD)
            print(f"   如果后续替换失败，请手动运行: {dart_cmd_str} scripts/generate_assets.dart")
    except Exception as e:
        print(f"❌ 运行 generate_assets.dart 失败: {e}")
        dart_cmd_str = ' '.join(DART_CMD)
        print(f"   请手动运行: {dart_cmd_str} scripts/generate_assets.dart")
        print()
        print("   ⚠️  警告: generate_assets.dart 执行失败，但将继续尝试替换引用")
        print(f"   如果后续替换失败，请先手动运行: {dart_cmd_str} scripts/generate_assets.dart")
        # 不直接 return，继续执行，让用户知道问题

    # 解析新的常量映射
    print()
    print(f"📖 解析新的 {ASSETS_DART_FILE.name}...")
    new_path_to_constant = parse_assets_file(old_assets_file)
    print(f"   找到 {len(new_path_to_constant)} 个新常量")

    # 注意：先不清理旧的常量类，等所有引用替换完成后再清理
    print()
    print("ℹ️  保留旧的常量类，等所有引用替换完成后再清理")

    # 建立旧常量 -> 新常量的映射
    # 方法1：通过路径映射直接匹配（最准确）
    constant_mapping = {}  # "OldClass.oldConstant" -> "NewClass.newConstant"
    unmapped_old = []  # 未找到映射的旧常量
    unmapped_new = []  # 未找到映射的新常量
    matched_by_path = 0

    # 加载 MD5 映射（如果存在）
    md5_mapping_file = IMAGE_PATH_MAPPING_FILE.with_suffix('.md5.json')
    md5_to_new_path = {}
    if md5_mapping_file.exists():
        try:
            with open(md5_mapping_file, 'r', encoding='utf-8') as f:
                md5_to_new_path = json.load(f)
            print(f"   ✅ 已加载 MD5 映射: {len(md5_to_new_path)} 条")
        except Exception as e:
            print(f"   ⚠️  加载 MD5 映射失败: {e}")

    for old_path, new_path in path_mapping.items():
        old_constant = old_path_to_constant.get(old_path)
        new_constant = new_path_to_constant.get(new_path)

        # 如果新路径对应的文件不存在，使用 MD5 匹配
        if old_constant and not new_constant:
            new_file = PROJECT_ROOT / new_path
            if not new_file.exists():
                # 文件不存在，尝试通过 MD5 匹配
                old_file = PROJECT_ROOT / old_path
                if old_file.exists():
                    old_md5 = calculate_md5(old_file)
                    # 在 MD5 映射中查找
                    if old_md5 in md5_to_new_path:
                        actual_new_path = md5_to_new_path[old_md5]
                        actual_new_constant = new_path_to_constant.get(actual_new_path)
                        if actual_new_constant:
                            constant_mapping[old_constant] = actual_new_constant
                            matched_by_path += 1
                            print(f"   ✅ MD5 匹配: {old_path} → {actual_new_path} (原映射 {new_path} 不存在)")
                        else:
                            unmapped_old.append((old_path, old_constant))
                    else:
                        # MD5 映射中也没有，尝试在 imageRes 目录中通过 MD5 查找
                        image_res_dir = IMAGE_RES_DIR
                        if image_res_dir.exists():
                            found_match = False
                            for candidate_file in image_res_dir.iterdir():
                                if candidate_file.is_file() and candidate_file.suffix == old_file.suffix:
                                    candidate_md5 = calculate_md5(candidate_file)
                                    if old_md5 == candidate_md5:
                                        candidate_relative = str(candidate_file.relative_to(PROJECT_ROOT))
                                        candidate_constant = new_path_to_constant.get(candidate_relative)
                                        if candidate_constant:
                                            constant_mapping[old_constant] = candidate_constant
                                            matched_by_path += 1
                                            print(f"   ✅ MD5 匹配（实时计算）: {old_path} → {candidate_relative}")
                                            found_match = True
                                            break

                            if not found_match:
                                unmapped_old.append((old_path, old_constant))
                        else:
                            unmapped_old.append((old_path, old_constant))
                else:
                    # 旧文件也不存在，无法匹配
                    unmapped_old.append((old_path, old_constant))
            else:
                unmapped_old.append((old_path, old_constant))
        elif old_constant and new_constant:
            constant_mapping[old_constant] = new_constant
            matched_by_path += 1
        elif not old_constant and new_constant:
            unmapped_new.append((new_path, new_constant))

    print(f"   通过路径映射匹配: {matched_by_path} 个")

    # 方法2：如果路径映射失败，尝试通过文件名匹配
    if unmapped_old:
        print(f"   ⚠️  发现 {len(unmapped_old)} 个未映射的旧常量，尝试通过文件名匹配...")

        # 建立文件名 -> 新常量的映射（按文件名分组）
        filename_to_new_constants = {}
        for new_path, new_constant in new_path_to_constant.items():
            filename = Path(new_path).name
            if filename not in filename_to_new_constants:
                filename_to_new_constants[filename] = []
            filename_to_new_constants[filename].append((new_path, new_constant))

        # 建立文件名 -> 旧常量的映射
        filename_to_old_constants = {}
        for old_path, old_constant in unmapped_old:
            filename = Path(old_path).name
            if filename not in filename_to_old_constants:
                filename_to_old_constants[filename] = []
            filename_to_old_constants[filename].append((old_path, old_constant))

        # 尝试匹配
        matched_by_filename = 0
        for filename in filename_to_old_constants:
            if filename in filename_to_new_constants:
                old_list = filename_to_old_constants[filename]
                new_list = filename_to_new_constants[filename]

                # 如果数量相同，按顺序匹配
                if len(old_list) == len(new_list) == 1:
                    # 只有一个匹配，直接使用
                    _, old_constant = old_list[0]
                    _, new_constant = new_list[0]
                    constant_mapping[old_constant] = new_constant
                    matched_by_filename += 1
                elif len(old_list) == len(new_list):
                    # 数量相同，尝试通过 MD5 精确匹配
                    for old_path, old_constant in old_list:
                        old_file = PROJECT_ROOT / old_path
                        if old_file.exists():
                            old_md5 = calculate_md5(old_file)
                            # 在 path_mapping 中找到对应的新路径
                            if old_path in path_mapping:
                                new_path = path_mapping[old_path]
                                new_file = PROJECT_ROOT / new_path
                                if new_file.exists():
                                    new_md5 = calculate_md5(new_file)
                                    if old_md5 == new_md5:
                                        # MD5 匹配，找到对应的新常量
                                        for new_path_candidate, new_constant in new_list:
                                            if new_path_candidate == new_path:
                                                constant_mapping[old_constant] = new_constant
                                                matched_by_filename += 1
                                                break
                else:
                    # 数量不同，输出警告
                    print(f"     ⚠️  {filename}: 旧文件 {len(old_list)} 个，新文件 {len(new_list)} 个，无法自动匹配")

        if matched_by_filename > 0:
            print(f"   通过文件名匹配: {matched_by_filename} 个")

    # 统计最终结果
    total_mapped = len(constant_mapping)
    total_old = len(old_path_to_constant)
    total_new = len(new_path_to_constant)

    print(f"   总计建立 {total_mapped} 个常量映射关系")
    if total_mapped < total_old:
        print(f"   ⚠️  警告: 有 {total_old - total_mapped} 个旧常量未找到映射")
        print(f"      旧常量总数: {total_old}, 新常量总数: {total_new}")

    print()

    # 扫描所有 Dart 文件
    dart_files = []
    lib_dir = PROJECT_ROOT / "lib"

    for root, dirs, files in os.walk(lib_dir):
        # 跳过 generated 目录（避免修改生成的常量文件）
        if 'generated' in root:
            continue
        for file in files:
            if file.endswith('.dart'):
                dart_files.append(Path(root) / file)

    print(f"📁 找到 {len(dart_files)} 个 Dart 文件")
    print()

    replaced_count = 0
    file_changes = {}  # 文件路径 -> 修改列表

    for dart_file in dart_files:
        try:
            with open(dart_file, 'r', encoding='utf-8') as f:
                content = f.read()

            original_content = content
            changes = []

            # 1. 替换字符串路径引用
            # 1.1 替换映射文件中的路径
            for old_path, new_path in path_mapping.items():
                # 替换带引号的路径
                patterns = [
                    (f"'{old_path}'", f"'{new_path}'"),
                    (f'"{old_path}"', f'"{new_path}"'),
                    (f"`{old_path}`", f"`{new_path}`"),
                ]

                for old_pattern, new_pattern in patterns:
                    if old_pattern in content:
                        content = content.replace(old_pattern, new_pattern)
                        changes.append(f"  路径: {old_pattern} → {new_pattern}")

            # 1.2 替换直接引用的路径（即使不在映射文件中，但在 imageRes 中存在）
            # 查找所有 assets/ 开头的字符串路径
            import re
            asset_path_pattern = r"(['\"`])(assets/[^'\"]+\.(?:png|jpg|jpeg|gif|webp|svg|json|js|html|riv|mp4))\1"
            matches = list(re.finditer(asset_path_pattern, content))
            for match in reversed(matches):  # 从后往前替换，避免索引问题
                old_path = match.group(2)
                quote = match.group(1)

                # 检查是否在映射文件中
                if old_path in path_mapping:
                    continue  # 已经在上面处理过了

                # 检查文件是否在 imageRes 中（可能文件名有变化）
                old_file = PROJECT_ROOT / old_path
                if old_file.exists():
                    # 文件还在旧位置，跳过
                    continue

                # 尝试在 imageRes 中查找对应的文件
                # 方法1: 通过文件名查找
                filename = Path(old_path).name
                image_res_file = IMAGE_RES_DIR / filename
                if image_res_file.exists():
                    new_path = str(image_res_file.relative_to(PROJECT_ROOT))
                    old_pattern = match.group(0)
                    new_pattern = f"{quote}{new_path}{quote}"
                    content = content[:match.start()] + new_pattern + content[match.end():]
                    changes.append(f"  路径（直接引用）: {old_path} → {new_path}")
                    continue

                # 方法2: 通过去掉目录前缀，查找 ASSET_NAME_PREFIX 前缀的文件
                base_name = Path(old_path).stem
                ext = Path(old_path).suffix
                # 如果文件名不是以 ASSET_BRAND 开头，添加前缀
                if not base_name.lower().startswith(ASSET_BRAND.lower()):
                    prefixed_name = f"{ASSET_NAME_PREFIX}{base_name}{ext}"
                else:
                    prefixed_name = f"{base_name}{ext}"

                image_res_file = IMAGE_RES_DIR / prefixed_name
                if image_res_file.exists():
                    new_path = str(image_res_file.relative_to(PROJECT_ROOT))
                    old_pattern = match.group(0)
                    new_pattern = f"{quote}{new_path}{quote}"
                    content = content[:match.start()] + new_pattern + content[match.end():]
                    changes.append(f"  路径（直接引用）: {old_path} → {new_path}")

            # 2. 替换常量引用
            # 2.1 替换映射中的常量
            for old_constant, new_constant in constant_mapping.items():
                if old_constant in content:
                    # 使用正则表达式确保完整匹配（避免部分匹配）
                    # 匹配 ClassName.constantName 的模式
                    pattern = re.escape(old_constant)
                    # 支持跨行匹配（类名和常量名可能在不同行）
                    new_content = re.sub(r'\b' + pattern + r'\b', new_constant, content, flags=re.MULTILINE)
                    if new_content != content:
                        content = new_content
                        changes.append(f"  常量: {old_constant} → {new_constant}")

            # 2.1.1 智能匹配：主动查找所有未映射的常量引用（无条件执行）
            # 建立路径到新常量的反向映射
            path_to_new_constant = {}
            for new_path, new_const in new_path_to_constant.items():
                path_to_new_constant[new_path] = new_const

            # 从备份文件中建立常量名到路径的映射（用于快速查找）
            const_name_to_paths = {}  # 常量名 -> [路径列表]

            # 方法1: 从备份文件中解析（如果备份文件存在）
            if old_assets_backup.exists():
                try:
                    with open(old_assets_backup, 'r', encoding='utf-8') as f:
                        backup_content = f.read()

                    # 解析备份文件中的所有常量定义
                    # 格式: static const String constName = 'assets/path';
                    const_pattern = r'static\s+const\s+String\s+(\w+)\s*=\s*[\'"](assets/[^\'"]+)[\'"]'
                    for const_match in re.finditer(const_pattern, backup_content):
                        const_name = const_match.group(1)
                        const_path = const_match.group(2)
                        if const_name not in const_name_to_paths:
                            const_name_to_paths[const_name] = []
                        const_name_to_paths[const_name].append(const_path)
                except Exception as e:
                    pass

            # 方法2: 从 old_path_to_constant 中建立反向映射（补充备份文件可能缺失的旧常量名）
            # 如果备份文件是在重组后生成的，可能只包含新的常量名，所以需要从 old_path_to_constant 补充
            for old_path, old_constant in old_path_to_constant.items():
                if old_constant:
                    # 提取常量名（去掉类名前缀）
                    const_name = old_constant.split('.')[1] if '.' in old_constant else old_constant
                    if const_name not in const_name_to_paths:
                        const_name_to_paths[const_name] = []
                    if old_path not in const_name_to_paths[const_name]:
                        const_name_to_paths[const_name].append(old_path)

            # 查找所有可能的旧常量引用（支持跨行）
            # 匹配 ClassName.constantName 或 ClassName\n    .constantName
            # 注意：类名可能已经被替换为 ImageresAsset，所以需要匹配任何 Asset 类名
            old_constant_pattern = r'\b(\w+Asset)\s*\.\s*(\w+)\b'
            matches = list(re.finditer(old_constant_pattern, content, re.MULTILINE | re.DOTALL))

            for match in reversed(matches):  # 从后往前替换
                current_class_name = match.group(1)  # 当前类名（可能已经是 ImageresAsset）
                old_const_name = match.group(2)
                current_full_constant = f"{current_class_name}.{old_const_name}"

                # 如果已经在映射中，跳过
                if current_full_constant in constant_mapping:
                    continue

                # 尝试通过常量名找到对应的路径
                if old_const_name in const_name_to_paths:
                    # 找到所有可能的路径
                    possible_paths = const_name_to_paths[old_const_name]

                    found_match = False
                    for old_path in possible_paths:
                        # 在 path_mapping 中查找新路径
                        if old_path in path_mapping:
                            new_path = path_mapping[old_path]
                            # 在新常量中查找
                            if new_path in path_to_new_constant:
                                new_constant = path_to_new_constant[new_path]
                                new_class_name = new_constant.split('.')[0]
                                new_const_name = new_constant.split('.')[1]

                                # 如果常量名已经正确，只需要替换类名
                                if new_const_name == old_const_name:
                                    # 只替换类名
                                    pattern = re.escape(current_class_name) + r'\s*\.\s*' + re.escape(old_const_name)
                                    replacement = f"{new_class_name}.{new_const_name}"
                                else:
                                    # 需要同时替换类名和常量名
                                    pattern = re.escape(current_class_name) + r'\s*\.\s*' + re.escape(old_const_name)
                                    replacement = f"{new_class_name}.{new_const_name}"

                                # 替换（支持跨行，使用 DOTALL 以匹配换行符）
                                new_content = re.sub(pattern, replacement, content, flags=re.MULTILINE | re.DOTALL)
                                if new_content != content:
                                    content = new_content
                                    changes.append(f"  常量（智能匹配）: {current_full_constant} → {new_constant}")
                                    found_match = True
                                    break  # 找到一个匹配就停止

                    if found_match:
                        continue  # 如果替换成功，继续下一个匹配

            # 2.1.2 基于检测到的不存在常量进行修复
            # 如果传入了 target_errors，只处理这些错误（高效模式）
            if target_errors is not None:
                missing_constants = target_errors
                print("=" * 60)
                print(f"🔧 高效模式：修复 {len(missing_constants)} 个已知错误...")
                print("=" * 60)
                print()
            elif missing_constants:
                print("=" * 60)
                print("🔧 基于检测结果修复不存在的常量引用...")
                print("=" * 60)
                print()

            # 执行修复逻辑（如果有待修复的错误）
            if missing_constants:

                # 加载 MD5 映射（用于通过文件内容匹配）
                md5_mapping_file = IMAGE_PATH_MAPPING_FILE.with_suffix('.md5.json')
                md5_to_new_path = {}
                if md5_mapping_file.exists():
                    try:
                        with open(md5_mapping_file, 'r', encoding='utf-8') as f:
                            md5_to_new_path = json.load(f)
                        print(f"   ✅ 已加载 MD5 映射: {len(md5_to_new_path)} 条（用于文件内容匹配）")
                    except Exception as e:
                        print(f"   ⚠️  加载 MD5 映射失败: {e}")

                # 加载备份文件，建立旧常量名到路径的映射（用于MD5匹配）
                old_assets_backup = ASSETS_DART_BACKUP_FILE
                old_const_name_to_path = {}  # 旧常量名 -> 路径
                if old_assets_backup.exists():
                    try:
                        with open(old_assets_backup, 'r', encoding='utf-8') as f:
                            backup_content = f.read()
                        # 解析备份文件中的所有常量定义
                        const_pattern = r'static\s+const\s+String\s+(\w+)\s*=\s*[\'"](assets/[^\'"]+)[\'"]'
                        for const_match in re.finditer(const_pattern, backup_content):
                            const_name = const_match.group(1)
                            const_path = const_match.group(2)
                            old_const_name_to_path[const_name] = const_path
                        print(f"   ✅ 已加载备份文件中的常量映射: {len(old_const_name_to_path)} 条")
                    except Exception as e:
                        print(f"   ⚠️  加载备份文件失败: {e}")

                # 按文件分组错误
                errors_by_file = {}
                for error in missing_constants:
                    file_path = error['file']
                    if file_path not in errors_by_file:
                        errors_by_file[file_path] = []
                    errors_by_file[file_path].append(error)

                # 读取 ASSETS_DART_FILE，建立常量名到完整常量的映射
                assets_file = ASSETS_DART_FILE
                const_name_to_full_constant = {}  # const_name -> full_constant
                # 同时建立路径到常量名的映射（用于MD5匹配）
                new_path_to_const_name = {}  # 新路径 -> 常量名
                if assets_file.exists():
                    try:
                        with open(assets_file, 'r', encoding='utf-8') as f:
                            assets_content = f.read()

                        # 提取类名
                        class_match = re.search(r'class\s+(\w+Asset)\s*{', assets_content)
                        if class_match:
                            asset_class_name = class_match.group(1)

                            # 提取所有常量定义
                            const_pattern = r'static\s+const\s+String\s+(\w+)\s*=\s*[\'"](assets/[^\'"]+)[\'"]'
                            for const_match in re.finditer(const_pattern, assets_content):
                                const_name = const_match.group(1)
                                const_path = const_match.group(2)
                                const_name_to_full_constant[const_name] = f"{asset_class_name}.{const_name}"
                                new_path_to_const_name[const_path] = const_name
                    except:
                        pass

                # 处理每个有错误的文件
                for file_path, file_errors in errors_by_file.items():
                    dart_file = PROJECT_ROOT / file_path
                    if not dart_file.exists():
                        continue

                    try:
                        with open(dart_file, 'r', encoding='utf-8') as f:
                            file_content = f.read()

                        original_file_content = file_content
                        file_changes_list = []

                        for error in file_errors:
                            missing_const_name = error['constant']
                            current_class = error['class']
                            full_constant = error['full_constant']

                            # 尝试查找正确的常量名（可能添加了 ASSET_BRAND 前缀）
                            # 方法1: 直接查找（如果常量名已经正确）
                            if missing_const_name in const_name_to_full_constant:
                                new_full_constant = const_name_to_full_constant[missing_const_name]
                                pattern = re.escape(current_class) + r'\s*\.\s*' + re.escape(missing_const_name)
                                file_content = re.sub(pattern, new_full_constant, file_content, flags=re.MULTILINE | re.DOTALL)
                                file_changes_list.append(f"  {full_constant} → {new_full_constant}")
                                continue

                            # 方法0: 通过MD5匹配（如果旧常量名在备份文件中存在）
                            # 例如: assetSvgArrowRight22 -> 在备份文件中找到对应的路径 -> 通过MD5找到新路径 -> 找到新常量
                            if missing_const_name in old_const_name_to_path:
                                old_path = old_const_name_to_path[missing_const_name]
                                old_file = PROJECT_ROOT / old_path
                                if old_file.exists():
                                    old_md5 = calculate_md5(old_file)
                                    # 在 MD5 映射中查找
                                    if old_md5 in md5_to_new_path:
                                        actual_new_path = md5_to_new_path[old_md5]
                                        actual_const_name = new_path_to_const_name.get(actual_new_path)
                                        if actual_const_name:
                                            asset_class_name = list(const_name_to_full_constant.values())[0].split('.')[0] if const_name_to_full_constant else "ImageresAsset"
                                            new_full_constant = f"{asset_class_name}.{actual_const_name}"
                                            # 支持跨行匹配
                                            pattern = re.escape(current_class) + r'\s*(?:\n\s*)?\.\s*' + re.escape(missing_const_name)
                                            file_content = re.sub(pattern, new_full_constant, file_content, flags=re.MULTILINE | re.DOTALL)
                                            file_changes_list.append(f"  {full_constant} → {new_full_constant} (MD5匹配)")
                                            continue

                            # 方法2: 尝试查找带 ASSET_BRAND 前缀的常量
                            # 如果常量名是 assetSvgXxx，尝试查找 assetSvg{ASSET_BRAND}Xxx
                            brand_lower = ASSET_BRAND.lower()
                            if not missing_const_name.lower().startswith(brand_lower) and brand_lower not in missing_const_name.lower():
                                # 尝试在常量名中插入 ASSET_BRAND
                                # 例如: assetSvgCommonCircle -> assetSvg{ASSET_BRAND}CommonCircle
                                if missing_const_name.startswith('asset'):
                                    if missing_const_name.startswith('asset'):
                                        # assetSvgXxx -> assetSvg{ASSET_BRAND}Xxx
                                        prefix = missing_const_name[:5]  # asset
                                        suffix = missing_const_name[5:]  # SvgXxx
                                        if suffix and not suffix.lower().startswith(brand_lower):
                                            branded_const_name = f"{prefix}{ASSET_BRAND}{suffix}"
                                            if branded_const_name in const_name_to_full_constant:
                                                new_full_constant = const_name_to_full_constant[branded_const_name]
                                                # 支持跨行匹配
                                                pattern = re.escape(current_class) + r'\s*(?:\n\s*)?\.\s*' + re.escape(missing_const_name)
                                                file_content = re.sub(pattern, new_full_constant, file_content, flags=re.MULTILINE | re.DOTALL)
                                                file_changes_list.append(f"  {full_constant} → {new_full_constant}")
                                                continue

                            # 方法3: 模糊匹配（查找包含常量名关键部分的常量）
                            # 例如: assetSvgCommonCircleSelected -> 查找包含 CommonCircleSelected 的常量
                            # 或者: assetSvg{ASSET_BRAND}ArrowRight22 -> 查找包含 ArrowRight2 的常量（处理数字后缀差异）
                            const_key = missing_const_name.replace('asset', '').replace('Svg', '').replace('Png', '').replace('Webp', '').replace('Jpg', '').replace(ASSET_BRAND, '').replace(ASSET_BRAND.lower(), '')

                            # 尝试多种匹配策略
                            found_replacement = False

                            # 策略1: 数字后缀匹配（优先匹配数字最接近的，特殊处理重复数字）
                            # 例如: ArrowRight22 -> 优先匹配 ArrowRight2（重复数字修正），而不是 ArrowRight1
                            import re as re_module

                            # 提取原始数字后缀（如果有）
                            original_number_match = re_module.search(r'(\d+)$', const_key)
                            original_number = int(original_number_match.group(1)) if original_number_match else None

                            const_key_no_numbers = re_module.sub(r'\d+$', '', const_key)  # 去掉末尾的数字

                            # 收集所有可能的匹配
                            candidate_matches = []
                            for const_name, full_const in const_name_to_full_constant.items():
                                const_name_key = const_name.replace('asset', '').replace('Svg', '').replace('Png', '').replace('Webp', '').replace('Jpg', '').replace(ASSET_BRAND, '').replace(ASSET_BRAND.lower(), '')
                                const_name_key_no_numbers = re_module.sub(r'\d+$', '', const_name_key)

                                # 如果去掉数字后缀后匹配，且原始常量名不同
                                if const_key_no_numbers == const_name_key_no_numbers and const_name != missing_const_name:
                                    # 提取新常量的数字后缀
                                    new_number_match = re_module.search(r'(\d+)$', const_name_key)
                                    new_number = int(new_number_match.group(1)) if new_number_match else None

                                    # 计算数字差异（越小越好）
                                    if original_number is not None and new_number is not None:
                                        # 特殊处理：如果原始数字是重复数字（如 22），而新数字是单个数字（如 2）
                                        # 检查原始数字是否由重复的单个数字组成（如 22 = 2*2, 33 = 3*3）
                                        original_str = str(original_number)
                                        if len(original_str) > 1 and original_str == original_str[0] * len(original_str):
                                            # 原始数字是重复数字（如 22, 33, 44）
                                            single_digit = int(original_str[0])
                                            if new_number == single_digit:
                                                # 匹配到单个数字，优先选择（差异设为 -1，表示特殊匹配）
                                                number_diff = -1
                                            else:
                                                number_diff = abs(original_number - new_number)
                                        else:
                                            number_diff = abs(original_number - new_number)
                                    elif original_number is None and new_number is None:
                                        number_diff = 0  # 都没有数字，完全匹配
                                    else:
                                        number_diff = 999  # 一个有数字一个没有，差异很大

                                    candidate_matches.append((number_diff, const_name, full_const))

                            # 按数字差异排序，选择最接近的匹配
                            # 特殊匹配（差异为 -1）优先，然后是差异最小的
                            if candidate_matches:
                                candidate_matches.sort(key=lambda x: (x[0] if x[0] >= 0 else -1, x[0] if x[0] >= 0 else 0))  # 特殊匹配优先，然后按差异排序
                                best_match = candidate_matches[0]
                                new_full_constant = best_match[2]
                                # 支持跨行匹配
                                pattern = re.escape(current_class) + r'\s*(?:\n\s*)?\.\s*' + re.escape(missing_const_name)
                                file_content = re.sub(pattern, new_full_constant, file_content, flags=re.MULTILINE | re.DOTALL)
                                match_desc = "重复数字修正" if best_match[0] == -1 else f"数字后缀匹配，差异: {best_match[0]}"
                                file_changes_list.append(f"  {full_constant} → {new_full_constant} ({match_desc})")
                                found_replacement = True

                            # 策略2: 包含匹配（如果策略1失败）
                            if not found_replacement:
                                for const_name, full_const in const_name_to_full_constant.items():
                                    if const_key in const_name and const_name != missing_const_name:
                                        new_full_constant = full_const
                                        pattern = re.escape(current_class) + r'\s*\.\s*' + re.escape(missing_const_name)
                                        file_content = re.sub(pattern, new_full_constant, file_content, flags=re.MULTILINE | re.DOTALL)
                                        file_changes_list.append(f"  {full_constant} → {new_full_constant} (模糊匹配)")
                                        break

                        # 如果文件有修改，保存
                        if file_content != original_file_content:
                            if not dry_run:
                                with open(dart_file, 'w', encoding='utf-8') as f:
                                    f.write(file_content)

                            print(f"  ✅ 已修复: {file_path}")
                            for change in file_changes_list:
                                print(change)
                            print()

                    except Exception as e:
                        print(f"  ⚠️  处理文件失败: {file_path} - {e}")
                        print()

            # 2.2 替换未映射的旧常量类（兜底逻辑：直接替换类名）
            # 注意：这个逻辑会在所有情况下执行，无论是否有 missing_constants
            # 获取所有旧常量类名（从备份文件中读取，因为旧文件可能已被清理）
            old_class_names = set()

            # 方法1: 从 old_path_to_constant 中收集
            for old_path, old_const in old_path_to_constant.items():
                if old_const:
                    class_name = old_const.split('.')[0]
                    old_class_names.add(class_name)

            # 方法2: 从备份文件中读取所有旧类名
            if old_assets_backup.exists():
                try:
                    with open(old_assets_backup, 'r', encoding='utf-8') as f:
                        backup_content = f.read()
                    # 提取所有类名
                    class_pattern = r'class\s+(\w+Asset)\s*\{'
                    backup_classes = re.findall(class_pattern, backup_content)
                    old_class_names.update(backup_classes)
                except Exception as e:
                    pass

            # 方法3: 常见的旧类名（硬编码兜底）
            common_old_classes = {
                'IconsAsset', 'IdentityVerificationAsset', 'SecurityCenterAsset',
                'HomeAsset', 'Web3Web3SwapImagesAsset', 'Web3Web3SwitchWalletImagesAsset',
                'Web3Web3SwitchExchangeImagesAsset', 'Web3Web3SwitchWalletDarkImagesAsset',
                'Web3Web3SwitchExchangeDarkImagesAsset', 'Web3Web3SwitchWalletCnImagesAsset',
                'Web3Web3SwitchWalletCnDarkImagesAsset', 'ThirdPayAsset', 'VideoAsset',
                'FuturesAsset', 'KLineAsset', 'KLineDrawAsset', 'IndicatorChartAsset',
                'ConfigAsset', 'JucardAsset', 'RedPacketAsset', 'C2cAsset', 'Web3Asset',
                'UserCenterAsset', 'UserCenterV2Asset'
            }
            old_class_names.update(common_old_classes)

            # 获取新类名（通常是 ImageresAsset）
            new_class_name = None
            for new_path, new_const in new_path_to_constant.items():
                if new_const:
                    new_class_name = new_const.split('.')[0]
                    break

            # 如果还是找不到，使用默认值
            if not new_class_name:
                # 尝试从新文件中读取
                if old_assets_file.exists():
                    try:
                        with open(old_assets_file, 'r', encoding='utf-8') as f:
                            new_content = f.read()
                        class_match = re.search(r'class\s+(\w+Asset)\s*\{', new_content)
                        if class_match:
                            new_class_name = class_match.group(1)
                    except:
                        pass

            if not new_class_name:
                new_class_name = 'ImageresAsset'  # 默认值

            if new_class_name:
                # 替换所有旧类名的引用（即使没有找到映射）
                for old_class in old_class_names:
                    if old_class == new_class_name:
                        continue

                    # 使用正则表达式匹配类名（更准确）
                    # 匹配：ClassName. 或 ClassName (后面跟点、空格、换行等)
                    # 支持跨行匹配（类名和点号可能在不同行）
                    patterns = [
                        # 匹配跨行的 ClassName\n    .（类名后跟换行、空格、点号）- 优先匹配跨行
                        (r'\b' + re.escape(old_class) + r'\s*\n\s*\.', new_class_name + '\n    .'),
                        # 匹配同一行的 ClassName.
                        (r'\b' + re.escape(old_class) + r'\.', new_class_name + '.'),
                        # 匹配 ClassName 后跟空格和点（同一行或跨行）
                        (r'\b' + re.escape(old_class) + r'\s+\.', new_class_name + '.'),
                        # 匹配单独的 ClassName（后面不跟点）- 最后匹配，避免误替换
                        (r'\b' + re.escape(old_class) + r'\b(?!\s*\.)', new_class_name),
                    ]

                    for pattern, replacement in patterns:
                        # 使用多行模式和点号匹配换行符
                        new_content = re.sub(pattern, replacement, content, flags=re.MULTILINE | re.DOTALL)
                        if new_content != content:
                            content = new_content
                            changes.append(f"  常量类（兜底）: {old_class} → {new_class_name}")
                            # 不 break，继续尝试其他模式，因为一个文件可能包含多个旧类名

            # 检查是否有修改
            if content != original_content:
                if not dry_run:
                    with open(dart_file, 'w', encoding='utf-8') as f:
                        f.write(content)

                relative_path = str(dart_file.relative_to(PROJECT_ROOT))
                file_changes[relative_path] = changes
                replaced_count += 1
                print(f"✅ {relative_path}")
                for change in changes[:5]:  # 只显示前5个修改
                    print(change)
                if len(changes) > 5:
                    print(f"  ... 还有 {len(changes) - 5} 处修改")
                print()

        except Exception as e:
            print(f"❌ 处理文件失败 {dart_file}: {e}")

    # 输出统计
    print("=" * 60)
    print("📊 替换完成统计:")
    print(f"  扫描文件数: {len(dart_files)}")
    print(f"  修改文件数: {replaced_count}")
    print(f"  总替换次数: {sum(len(changes) for changes in file_changes.values())}")
    print(f"  常量映射数: {len(constant_mapping)}")
    print("=" * 60)
    print()

    # 输出常量映射预览和验证
    if constant_mapping:
        print("📋 常量映射关系预览（前 10 条）:")
        for i, (old_const, new_const) in enumerate(list(constant_mapping.items())[:10], 1):
            print(f"  {i}. {old_const} → {new_const}")
        if len(constant_mapping) > 10:
            print(f"  ... 还有 {len(constant_mapping) - 10} 条映射关系")
        print()

        # 验证映射的完整性
        print("🔍 验证映射关系...")
        verification_issues = []

        # 检查是否有重复的新常量（多个旧常量映射到同一个新常量）
        new_constants_used = {}
        new_constants_all_mappings = {}  # 记录所有映射到同一个新常量的旧常量

        for old_const, new_const in constant_mapping.items():
            if new_const in new_constants_used:
                # 已经有映射，记录所有映射关系
                if new_const not in new_constants_all_mappings:
                    new_constants_all_mappings[new_const] = [new_constants_used[new_const]]
                new_constants_all_mappings[new_const].append(old_const)
            else:
                new_constants_used[new_const] = old_const

        # 输出详细的冲突信息（但区分正常情况和异常情况）
        for new_const, old_consts in new_constants_all_mappings.items():
            # 查找这些旧常量对应的旧路径和新路径
            old_paths_info = []
            new_paths_set = set()  # 收集所有对应的新路径

            for old_const in old_consts:
                # 在 old_path_to_constant 中查找对应的路径
                found_path = None
                for old_path, const in old_path_to_constant.items():
                    if const == old_const:
                        found_path = old_path
                        # 查找对应的新路径
                        if old_path in path_mapping:
                            new_path = path_mapping[old_path]
                            new_paths_set.add(new_path)
                        old_paths_info.append(f"{old_const} ({old_path})")
                        break
                if not found_path:
                    old_paths_info.append(old_const)

            # 判断是否为正常情况（重复文件）
            # 如果所有旧路径都映射到同一个新路径，说明是重复文件，这是正常的
            is_duplicate_file = len(new_paths_set) == 1 and len(old_consts) > 1

            if is_duplicate_file:
                # 这是正常的重复文件情况，只输出信息，不报错
                verification_issues.append(
                    f"  ℹ️  {new_const} 被 {len(old_consts)} 个旧常量映射（重复文件，已合并）:\n"
                    f"      " + "\n      ".join(old_paths_info[:3]) +
                    (f"\n      ... 还有 {len(old_paths_info) - 3} 个" if len(old_paths_info) > 3 else "") +
                    f"\n      → 新路径: {list(new_paths_set)[0]}"
                )
            else:
                # 异常情况：多个旧路径映射到不同的新路径，但指向同一个常量
                verification_issues.append(
                    f"  ⚠️  警告: {new_const} 被 {len(old_consts)} 个旧常量映射:\n"
                    f"      " + "\n      ".join(old_paths_info) + "\n"
                                                                  f"      可能原因: 映射文件中的路径与实际文件不一致，或重组时重名处理有问题"
                )

        # 检查是否有循环引用或异常映射
        for old_const, new_const in constant_mapping.items():
            if old_const == new_const:
                verification_issues.append(f"  警告: {old_const} 映射到自己（可能不需要替换）")

        if verification_issues:
            print("  ⚠️  发现以下问题:")
            for issue in verification_issues[:5]:
                print(issue)
            if len(verification_issues) > 5:
                print(f"  ... 还有 {len(verification_issues) - 5} 个问题")
        else:
            print("  ✅ 映射关系验证通过")
        print()

    # 保存常量映射文件（旧常量 -> 新常量）
    if not dry_run and constant_mapping:
        constant_mapping_file = IMAGE_PATH_MAPPING_FILE.with_suffix('.constant_mapping.json')
        constant_mapping_file.parent.mkdir(parents=True, exist_ok=True)
        with open(constant_mapping_file, 'w', encoding='utf-8') as f:
            json.dump(constant_mapping, f, indent=2, ensure_ascii=False)
        print(f"✅ 旧常量到新常量映射已保存到: {constant_mapping_file}")
        print(f"   映射了 {len(constant_mapping)} 个常量")
        print()

    # 所有引用替换完成后，清理旧的常量类
    if not dry_run:
        print()
        print("=" * 60)
        print("🧹 清理旧的常量类（所有引用已替换完成）...")
        print("=" * 60)
        print()

        cleaned = clean_old_asset_classes(old_assets_file, dry_run)
        if cleaned:
            print(f"   ✅ 已清理旧的常量类")
            # 重新解析清理后的文件
            new_path_to_constant = parse_assets_file(old_assets_file)
            print(f"   清理后找到 {len(new_path_to_constant)} 个新常量")
        else:
            print(f"   ℹ️  无需清理或清理失败")
        print()

    if dry_run:
        print("💡 [DRY RUN] 以上为预览，实际未修改文件")
    else:
        print("✅ 所有引用已替换完成，旧的常量类已清理")
        print()
        print(f"💡 提示: 旧的 {ASSETS_DART_FILE.name} 已备份，如需恢复请查看备份文件")


def obfuscate_images_after_reorganize(dry_run: bool = False):
    """
    重组后对资源文件进行 hash 混淆（处理图片和 JSON 文件）

    处理时机：
    - 在重组完成后执行，需要显式指定 --obfuscate 参数
    - 扫描 imageRes 目录中的图片和 JSON 文件
    - 对每个文件进行 hash 混淆

    处理内容：
    - 图片文件：微调亮度、对比度，添加轻微噪点（obfuscate_bitmap_image 函数）
    - JSON 文件：在文件末尾追加空格（obfuscate_json_file 函数，最安全的方式）

    添加噪点位置：
    - 函数：obfuscate_bitmap_image()
    - 位置：第 375-379 行（RGBA 模式）
    - 方式：使用 np.random.normal 生成正态分布噪点，只对非透明像素处理
    - 强度：默认 1（0-2 范围，非常轻微，肉眼几乎不可见）

    执行条件：
    - 必须指定 --obfuscate 参数
    - 如果不指定，只会重组文件，不会修改 hash 值
    """
    """重组后对资源文件进行 hash 混淆（处理图片和 JSON 文件）"""
    print("=" * 60)
    print("🔄 开始资源文件 hash 混淆...")
    print("=" * 60)
    print()

    # 检查依赖（图片处理需要，JSON 不需要）
    need_image_deps = False

    # 扫描需要混淆的文件（图片和 JSON）
    print("📁 扫描资源目录（ominImage）中的文件...")
    files_to_obfuscate = scan_files_for_obfuscation()

    if not files_to_obfuscate:
        print("⚠️  未找到任何需要混淆的文件")
        return

    # 统计文件类型
    file_type_count = {}
    for file_path in files_to_obfuscate:
        ext = file_path.suffix.lower()
        file_type_count[ext] = file_type_count.get(ext, 0) + 1
        if ext in SUPPORTED_IMAGE_FORMATS | SUPPORTED_SVG_FORMAT:
            need_image_deps = True

    print(f"📊 找到 {len(files_to_obfuscate)} 个文件需要混淆")
    print("   文件类型分布:")
    for ext, count in sorted(file_type_count.items()):
        print(f"     {ext}: {count} 个")
    print()

    # 检查图片处理依赖（如果需要处理图片）
    if need_image_deps and not check_dependencies():
        print("❌ 错误: 需要安装 Pillow 和 numpy（用于处理图片）")
        print("请运行: pip3 install Pillow numpy")
        print("或者: pip3 install -r scripts/requirements.txt")
        return

    # 配置混淆参数（使用默认配置，用于图片）
    config = OBFUSCATE_CONFIG.copy()

    # 处理统计
    stats = {
        'total': len(files_to_obfuscate),
        'success': 0,
        'failed': 0,
        'changed': 0,
        'unchanged': 0,
    }

    # 处理每个文件
    for i, file_path in enumerate(files_to_obfuscate, 1):
        relative_path = file_path.relative_to(IMAGE_RES_DIR)
        print(f"[{i}/{len(files_to_obfuscate)}] 处理: {relative_path}")

        result = process_image_file(file_path, config, dry_run)

        if result['success']:
            stats['success'] += 1
            if result['changed']:
                stats['changed'] += 1
            else:
                stats['unchanged'] += 1
        else:
            stats['failed'] += 1

        print()

    # 输出统计信息
    print("=" * 60)
    print("📊 混淆完成统计:")
    print(f"  总文件数: {stats['total']}")
    print(f"  成功处理: {stats['success']}")
    print(f"  处理失败: {stats['failed']}")
    print(f"  MD5 已改变: {stats['changed']}")
    print(f"  MD5 未改变: {stats['unchanged']}")
    print("=" * 60)
    print()

    # 混淆完成后，删除备份的图片资源
    if not dry_run and stats['success'] > 0:
        print("=" * 60)
        print("🗑️  清理备份文件...")
        print("=" * 60)
        print()

        # 删除 assets_backup 目录（图片资源备份）
        if BACKUP_DIR.exists():
            try:
                import shutil
                shutil.rmtree(BACKUP_DIR)
                print(f"✅ 已删除图片资源备份目录: {BACKUP_DIR}")
            except Exception as e:
                print(f"⚠️  删除备份目录失败: {e}")
        else:
            print(f"ℹ️  备份目录不存在，跳过: {BACKUP_DIR}")

        # 删除映射文件（image_obfuscate_mapping.json）
        if MAPPING_FILE.exists():
            try:
                MAPPING_FILE.unlink()
                print(f"✅ 已删除混淆映射文件: {MAPPING_FILE}")
            except Exception as e:
                print(f"⚠️  删除映射文件失败: {e}")
        else:
            print(f"ℹ️  映射文件不存在，跳过: {MAPPING_FILE}")

        print()


# ==================== 主函数 ====================

def main():
    parser = argparse.ArgumentParser(
        description='Flutter 图片资源混淆脚本 - 改变 MD5 但保持视觉效果'
    )
    parser.add_argument(
        '--dry-run',
        action='store_true',
        help='仅预览，不实际修改文件'
    )
    parser.add_argument(
        '--restore',
        action='store_true',
        help='从备份恢复文件'
    )
    parser.add_argument(
        '--pattern',
        type=str,
        help='只处理包含指定字符串的文件名'
    )
    # NOTE: 以下参数当前未接入到实际的混淆 config（处理仍以 OBFUSCATE_CONFIG 为准），
    # 为避免误导先注释掉。若后续需要支持 CLI 覆盖，再把它们接回 config 即可。
    #
    # parser.add_argument('--brightness', type=float, default=0.01, help='亮度调整范围（默认: 0.01）')
    # parser.add_argument('--contrast', type=float, default=0.01, help='对比度调整范围（默认: 0.01）')
    # parser.add_argument('--noise', type=int, default=1, help='噪点强度（默认: 1）')
    # parser.add_argument('--no-brightness', action='store_true', help='不调整亮度')
    # parser.add_argument('--no-contrast', action='store_true', help='不调整对比度')
    # parser.add_argument('--no-noise', action='store_true', help='不添加噪点')

    # 添加新参数：是否混淆图片
    parser.add_argument(
        '--obfuscate',
        action='store_true',
        help='重组后对图片进行 hash 混淆'
    )

    # 添加新参数：仅修复常量引用
    parser.add_argument(
        '--fix-constants',
        action='store_true',
        help='仅重新运行常量替换逻辑，修复常量引用（不重组文件）'
    )

    # 添加新参数：根据报错信息修复常量引用
    parser.add_argument(
        '--fix-from-errors',
        type=str,
        help='根据报错信息修复常量引用。可以传入报错信息文本，或使用 --fix-from-errors @errors.txt 从文件读取'
    )

    args = parser.parse_args()

    # 检查 generate_assets.dart 是否存在（在开始处理之前）
    generate_assets_script = PROJECT_ROOT / 'scripts' / 'generate_assets.dart'
    if not generate_assets_script.exists():
        print(f"❌ 错误: generate_assets.dart 不存在: {generate_assets_script}")
        print("   请确保 scripts/generate_assets.dart 文件存在")
        print("   脚本无法继续执行，退出")
        sys.exit(1)

    # 如果是要恢复，不需要依赖
    if args.restore:
        restore_from_backup()
        return

    # 如果是根据报错信息修复常量引用
    if args.fix_from_errors:
        print("=" * 60)
        print("🔧 根据报错信息修复常量引用...")
        print("=" * 60)
        print()

        # 读取报错信息
        error_text = args.fix_from_errors

        # 如果以 @ 开头，表示从文件读取
        if error_text.startswith('@'):
            error_file = Path(error_text[1:])
            if not error_file.is_absolute():
                error_file = SCRIPT_DIR / error_file

            if not error_file.exists():
                print(f"❌ 错误: 报错信息文件不存在: {error_file}")
                return

            with open(error_file, 'r', encoding='utf-8') as f:
                error_text = f.read()
            print(f"✅ 已从文件读取报错信息: {error_file}")
            print()

        # 修复常量引用
        fix_constants_from_errors(error_text, dry_run=args.dry_run)
        return

    # 如果只是修复常量引用（优化：通过 Flutter 分析获取错误）
    if args.fix_constants:
        print("=" * 60)
        print("🔧 仅修复常量引用（高效模式）...")
        print("=" * 60)
        print()

        # 读取 path_mapping
        mapping_file = PROJECT_ROOT / 'scripts' / 'image_path_mapping.json'
        if not mapping_file.exists():
            print("❌ 错误: 找不到 path_mapping.json 文件")
            print("   请先运行重组功能: python3 scripts/obfuscate_images.py")
            return

        with open(mapping_file, 'r', encoding='utf-8') as f:
            path_mapping = json.load(f)

        # 直接使用文件扫描模式（更可靠）
        print("🔍 使用文件扫描模式检测常量引用错误...")
        print("   （这种方式更可靠，不依赖 Flutter 分析）")
        print()

        missing_constants = detect_missing_constants_from_scan()

        if not missing_constants:
            print("✅ 未发现需要修复的常量引用")
            return

        print(f"📝 将修复 {len(missing_constants)} 个常量引用...")
        print()

        # 重新运行替换逻辑（只处理有错误的文件）
        replace_project_references(path_mapping, dry_run=args.dry_run, target_errors=missing_constants)
        return

    # 如果不加任何参数，执行完整流程：重组 -> 修复 -> 混淆
    if not args.obfuscate and not args.fix_constants:
        print("=" * 80)
        print("🚀 开始执行完整流程：资源重组 -> 自动修复 -> Hash混淆")
        print("=" * 80)
        print()

        # 步骤1: 重组文件
        print("📦 步骤 1/4: 重组资源文件...")
        print()
        reorganize_images(dry_run=args.dry_run)

        # 读取 path_mapping
        mapping_file = PROJECT_ROOT / 'scripts' / 'image_path_mapping.json'
        if not mapping_file.exists():
            print("❌ 错误: 重组后未找到 path_mapping.json 文件")
            return

        with open(mapping_file, 'r', encoding='utf-8') as f:
            path_mapping = json.load(f)

        # 步骤2: 更新 pubspec.yaml
        print()
        print("=" * 80)
        print("📝 步骤 2/4: 更新 pubspec.yaml...")
        print("=" * 80)
        print()
        update_pubspec_yaml(dry_run=args.dry_run)

        # 步骤3: 替换项目中的资源引用
        print()
        print("=" * 80)
        print("🔄 步骤 3/4: 替换项目中的资源引用...")
        print("=" * 80)
        print()
        print("   这一步会：")
        print("   1. 运行 generate_assets.dart 生成新的常量类")
        print("   2. 替换项目中所有旧的资源路径引用（字符串路径）")
        print("   3. 替换项目中所有旧的常量引用（常量名）")
        print()

        # 执行全量替换（替换所有引用，不依赖错误检测）
        replace_project_references(path_mapping, dry_run=args.dry_run, target_errors=None)

        # 步骤4: 图片hash处理
        print()
        print("=" * 80)
        print("🔄 步骤 4/4: 图片Hash混淆处理...")
        print("=" * 80)
        print()
        obfuscate_images_after_reorganize(dry_run=args.dry_run)

        # 完成提示
        print()
        print("=" * 80)
        print("🎉 所有任务已完成！")
        print("=" * 80)
        print()
        print("✅ 已完成的操作：")
        print(f"   1. ✅ 资源文件重组（已移动到 {IMAGE_RES_DIR_PUBSPEC}）")
        print("   2. ✅ 常量引用自动修复（已更新所有 Dart 文件）")
        print("   3. ✅ 图片Hash混淆（已修改图片和JSON文件的MD5）")
        print()
        print("📝 提示：")
        print(f"   - 所有资源文件已移动到: {IMAGE_RES_DIR_PUBSPEC}")
        print("   - 路径映射已保存到: scripts/image_path_mapping.json")
        print("   - 旧常量到新路径映射已保存到: scripts/image_path_mapping.constant_to_path.json")
        print("   - 旧常量到新常量映射已保存到: scripts/image_path_mapping.constant_mapping.json")
        print("   - 旧的资源文件已删除")
        print("   - 备份文件已清理")
        print()
        print("💡 如需单独执行某个步骤，可以使用以下命令：")
        print("   - 仅重组: python3 scripts/obfuscate_images.py --obfuscate")
        print("   - 仅修复: python3 scripts/obfuscate_images.py --fix-constants")
        print("   - 仅混淆: python3 scripts/obfuscate_images.py --obfuscate (如果已重组)")
        print("   - 根据报错修复: python3 scripts/obfuscate_images.py --fix-from-errors \"报错信息\"")
        print()
        print("📋 如果编译时出现常量引用错误，请运行：")
        print("   python3 scripts/obfuscate_images.py --fix-from-errors \"报错信息\"")
        print("   或者将报错信息保存到文件 errors.txt，然后运行：")
        print("   python3 scripts/obfuscate_images.py --fix-from-errors @errors.txt")
        print("=" * 80)
        return

    # 检查依赖（处理图片时需要）
    if not check_dependencies():
        print("❌ 错误: 需要安装 Pillow 和 numpy")
        print("请运行: pip3 install Pillow numpy")
        print("或者: pip3 install -r scripts/requirements.txt")
        sys.exit(1)

    # 如果指定了 --obfuscate，执行重组和混淆（或仅混淆）
    if args.obfuscate:
        # 如果 imageRes 目录已存在，则只执行混淆
        if IMAGE_RES_DIR.exists() and IMAGE_RES_DIR.is_dir():
            # 检查是否有文件需要混淆
            files_to_obfuscate = list(scan_files_for_obfuscation())
            if files_to_obfuscate:
                print("=" * 60)
                print("🔒 只执行混淆（跳过重组）...")
                print("=" * 60)
                print()
                print(f"📁 找到 {len(files_to_obfuscate)} 个文件需要混淆")
                print()
                obfuscate_images_after_reorganize(dry_run=args.dry_run)
                return
            else:
                print(f"⚠️  警告: {IMAGE_RES_DIR_PUBSPEC} 目录存在，但没有找到需要混淆的文件")
                print("   可能文件已经被混淆过，或者目录为空")
                return

    # 执行图片重组功能
    path_mapping = reorganize_images(dry_run=args.dry_run)

    # 如果用户确认，继续执行后续步骤
    if not args.dry_run and path_mapping:
        print()
        # 直接执行，不询问确认
        print("✅ 继续更新 pubspec.yaml 和替换项目引用...")
        try:
            # 更新 pubspec.yaml
            update_pubspec_yaml(dry_run=False)

            # 替换项目引用
            replace_project_references(path_mapping, dry_run=False)

            print()
            print("=" * 60)
            print("✅ 重组和替换完成！")
            print("=" * 60)
            print()

            # 询问是否混淆图片
            if args.obfuscate:
                obfuscate_images_after_reorganize(dry_run=False)
            else:
                print("💡 提示: 如需对图片进行 hash 混淆，运行:")
                print("   python3 scripts/obfuscate_images.py --obfuscate")
                print()

            print("📋 后续步骤:")
            dart_cmd_str = ' '.join(DART_CMD)
            flutter_cmd_str = ' '.join(FLUTTER_CMD)
            print(f"  1. 运行: {dart_cmd_str} scripts/generate_assets.dart")
            print(f"  2. 检查生成的 {ASSETS_DART_FILE.name}")
            print(f"  3. 运行: {flutter_cmd_str} pub get")
            print("  4. 测试项目是否正常运行")
        except KeyboardInterrupt:
            print("\n已取消")


if __name__ == '__main__':
    main()

