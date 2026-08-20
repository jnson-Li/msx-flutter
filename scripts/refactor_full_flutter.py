"""
脚本名称: refactor_full_flutter.py
版本:  (Documentation & Comments Edition)
功能: Flutter 项目自动化重构工具 (重命名/移动/类名修改/引用修复)

使用说明:
  1. 环境要求: Python 3.x
  2. 放置位置: 建议放在 Flutter 项目根目录的 scripts/ 文件夹下。
  3. 运行方式: 终端执行 `python3 scripts/refactor_full_flutter.py`
  4. 后续操作: 运行结束后，必须执行 `flutter clean` 和 `flutter pub get`。

核心逻辑流:
  Phase 0: 扫描 @JsonSerializable 等注解文件，进行保护。
  Phase 1: 物理重命名 (文件 & 文件夹)，将旧前缀改为新前缀。
           ① 预扫描同目录下的文件名碰撞
           ② 按 FILE_COLLISION_STRATEGY / FILE_DISAMBIGUATOR_KEYWORDS 消歧
           ③ 再执行 os.rename（避免两个源文件覆盖为同一目标）
  Phase 2: 语法急救，修复因正则替换可能导致的类名断裂。
  Phase 3: 引用修复 (Import Fix)，基于智能索引修复 import 路径。
  Phase 4: 类名同步，将 class OldName 改为 class NewName，并处理全局引用。
           碰撞时按 COLLISION_STRATEGY / CLASS_DISAMBIGUATOR_KEYWORDS 消歧。
  Phase 6: 修复 .g.dart 等生成文件的 part 引用。
  Phase 7: 生成 JSON 报告。

碰撞消歧速查（详见 CONFIG 内注释）:
  文件: FILE_COLLISION_STRATEGY + FILE_DISAMBIGUATOR_KEYWORDS
  类名: COLLISION_STRATEGY + CLASS_DISAMBIGUATOR_KEYWORDS
  跳过记录: CHANGE_LOGS["skipped_collisions"]
"""

import os
import re
import sys
import json
import time
from collections import defaultdict
from typing import Optional
import difflib

# ================= 配置区域 (请根据项目实际情况修改) =================

SCRIPT_DIR = os.path.dirname(os.path.abspath(__file__))
PROJECT_ROOT = os.path.dirname(SCRIPT_DIR) # 假设脚本在 scripts/ 下，父级就是项目根目录
LIB_DIR = os.path.join(PROJECT_ROOT, "lib")

# 📝 变更日志容器 (用于生成报告)
CHANGE_LOGS = {
    "timestamp": "",
    "project_name": "",
    "directories_renamed": {},
    "files_renamed": {},
    "classes_renamed": {},
    "skipped_collisions": []
}

CONFIG = {
    # ------------------ 命名规则配置 ------------------

    # 1. 旧前缀数组 (Snake Case): 用于文件/文件夹名。
    #    按最长匹配优先；若 base 以「{prefix}_」或等于 prefix 开头，则剥掉该段（可循环剥多层）。
    #    例: msx_app -> app -> msx_app；cex_msx_app -> msx_app
    #
    #    ⚠️ 多层剥前缀可能导致「不同源文件 -> 同一新文件名」碰撞，例如:
    #       cex_copy_trade_enum        -> msx_copy_trade_enum
    #       cex_msx_copy_trade_enum -> 剥 cex + msx -> 也是 msx_copy_trade_enum
    #    此类情况由 Phase 1 的 FILE_COLLISION_STRATEGY 处理，见 2b / 2c。
    "OLD_PREFIXES": ["cex", "cv", "msx"],

    # 2. 新前缀 (Snake Case): 用于文件和文件夹。
    "NEW_PREFIX": "msx",

    # ------------------ 文件/目录碰撞消歧 ------------------
    #
    # 【何时触发】同一目录内，两个及以上文件/文件夹经剥前缀后得到相同的新 basename。
    #
    # 【策略说明】FILE_COLLISION_STRATEGY:
    #   suffix_old_prefix  默认。消歧时在 msx_ 与剩余名之间插入「多剥掉的那层前缀」；
    #                      插入内容优先读 FILE_DISAMBIGUATOR_KEYWORDS，未配置则用原 prefix。
    #   custom_keyword     仅当 FILE_DISAMBIGUATOR_KEYWORDS 里显式配置了对应 prefix 才消歧；
    #                      未配置则跳过该文件的重命名，并写入 skipped_collisions。
    #   skip               遇碰撞全部跳过，不执行重命名。
    #
    # 【消歧关键字】FILE_DISAMBIGUATOR_KEYWORDS:
    #   key   = OLD_PREFIXES 中的某一项（snake_case，如 "msx"）
    #   value = 插入新文件名中间段的自定义关键字（snake_case）
    #
    # 【完整示例】
    #   源文件 A: cex_copy_trade_enum.dart
    #   源文件 B: cex_msx_copy_trade_enum.dart
    #   默认结果:
    #     A -> msx_copy_trade_enum.dart          （剥层数少，优先占「短名」）
    #     B -> msx_msx_copy_trade_enum.dart  （插入多剥掉的 msx）
    #   若配置 {"msx": "legacy_msx"}:
    #     B -> msx_legacy_msx_copy_trade_enum.dart
    #
    "FILE_COLLISION_STRATEGY": "suffix_old_prefix",

    # 文件/目录碰撞消歧关键字；留空 {} 表示插入段使用原 OLD_PREFIXES 值。
    "FILE_DISAMBIGUATOR_KEYWORDS": {
        "msx": "mxc",
        "cv": "xcm",
        "cex": "mcx",
    },

    # 3. 旧类名前缀数组 (PascalCase): 按最长匹配优先，从类名开头剥掉后再加 NEW_CLASS_PREFIX。
    #    例: CVMSXApp -> 剥 CV -> MSXApp -> 剥 MSX -> App -> XCMApp
    #
    #    ⚠️ 若多个旧前缀剥掉后剩余部分相同，会映射到同一新类名，例如:
    #       MSXType -> XCMType
    #       CVType      -> XCMType   （碰撞！）
    #    处理方式（三选一）:
    #       ① CLASS_PREFIX_REMAP  为每个旧前缀指定不同的新前缀（主动避免碰撞）
    #       ② COLLISION_STRATEGY    碰撞后自动/按关键字消歧
    #       ③ PROTECTED_CLASSES     保护特定类名不改
    "OLD_CLASS_PREFIXES": ["MSX", "CV"],

    # 4. 新类名前缀 (Pascal Case): 用于类名。
    "NEW_CLASS_PREFIX": "XCM",

    # 4b. (可选) 旧类前缀 -> 新类前缀 的独立映射；存在时优先于 NEW_CLASS_PREFIX。
    #     与「碰撞消歧」不同：这是在【未碰撞】时就把两套前缀映射到不同目标，属于预防性配置。
    #     例: {"MSX": "XCM", "CV": "XcmCv"}
    #         MSXType -> XCMType
    #         CVType      -> XcmCvType   （根本不会撞名）
    "CLASS_PREFIX_REMAP":{
        "MSX": "XCM", "CV": "MCM"
    },
    #         MSXType -> XCMType
    #         CVType      -> XcmCvType  ,

    # ------------------ 类名碰撞消歧 ------------------
    #
    # 【策略说明】COLLISION_STRATEGY（语义同 FILE_COLLISION_STRATEGY，作用于类名）:
    #   suffix_old_prefix  默认。在 NEW_CLASS_PREFIX 与剩余类名之间插入消歧段；
    #                      优先读 CLASS_DISAMBIGUATOR_KEYWORDS，未配置则用原 OLD_CLASS_PREFIXES 值。
    #   custom_keyword     仅已配置的关键字才消歧，否则跳过。
    #   skip               遇碰撞跳过。
    #
    # 【消歧关键字】CLASS_DISAMBIGUATOR_KEYWORDS:
    #   key   = OLD_CLASS_PREFIXES 中的某一项（PascalCase，如 "CV"）
    #   value = 插入新类名中间段的自定义关键字（PascalCase）
    #
    # 【完整示例】
    #   MSXType / CVType 均 -> XCMType 时:
    #     MSXType -> XCMType              （长前缀优先占短名）
    #     CVType      -> XCMCVType            （默认，插入 CV）
    #   若配置 {"CV": "Cv"}:
    #     CVType -> XCMCvType                 （自定义插入段大小写）
    #
    "COLLISION_STRATEGY": "suffix_old_prefix",

    # 类名碰撞消歧关键字；留空 {} 表示插入段使用原 OLD_CLASS_PREFIXES 值。
    "CLASS_DISAMBIGUATOR_KEYWORDS": {
        "MSX": "MXC",
        "CV": "Xcm",
    },

    # 5. 项目包名别名:
    #    代码里仍有 import package:msx/... 时，当作本项目 import 修复。
    "PACKAGE_ALIASES": ["msx", "jubit_app", "mxcm"],

    # ------------------ 忽略与保护配置 ------------------

    # ✅ 引用忽略 (Ignored References):
    #    如果代码中的 import 或 part 语句以这些字符串结尾，脚本会直接跳过这行，不修改。
    #    适用场景: 某些使用了特殊的代码生成器或动态引用的文件。
    "IGNORED_REFERENCES": [
        "dapp_inject.dart",
        "dapp_navigate.dart"
    ],

    # ⚠️ 绝对忽略名单 (Strict Ignore):
    #    这些通常是第三方库源码、构建产物、Git目录等。
    #    脚本对它们：看不见、不索引、不修改、不读取。完全隔离。
    "NO_IMPORT_FIX_LIST": [
        "slider_button",
        "flutter_cupertino_datetime_picker",
        "wallet_core",
        ".git", "build", ".dart_tool", "generated", "pigeon",
        "assets", "fonts", "images", "web3"
    ],

    # ⚠️ 普通忽略名单 (Partial Ignore / Read-Only):
    #    这些通常是项目内的敏感文件 (如 main.dart, firebase配置)。
    #    脚本对它们：
    #    1. 不修改文件名 (main.dart 还是 main.dart)。
    #    2. 不修改类定义 (class MyApp 不会变)。
    #    3. ✅ 但是！会修复它们内部的 import 引用 (防止它们引用了改名后的文件报错)。
    #    4. ✅ 也会替换它们内部对旧类名的引用。
    "IGNORE_RENAMES": [
        "web_socket", "webview",
        "firebase",
        ".g.dart", ".freezed.dart", "firebase_options.dart",
        "generated_plugin_registrant.dart", "jc_assets.dart",
        "logger.dart", "messages_all.dart", "messages_en.dart", "messages_zh.dart",
        "main.dart"
    ],

    # 🚫 路径名忽略:
    #    在生成新文件名时，如果遇到这些单词，直接跳过不处理。
    "IGNORE_PATH_NAMES": {
        ".", "..", "lib", "package:", "dart:", "flutter",
        "generated", "pigeon", "i18n", "l10n", "assets", "fonts", "images",
        "main.dart", "logger.dart", "firebase"
    },

    # 🛡️ 受保护的类名 (Protected Classes):
    #    脚本在全局类名替换时，如果遇到这些词，绝对不会修改它们。
    #    适用场景: 系统关键字、第三方库的类名、容易产生歧义的通用词 (如 Wallet)。
    "PROTECTED_CLASSES": {
        # --- 用户自定义保护 ---
        "Wallet", "SaveResult", "PositionType",
        "ios", "Ios", "iOS",
        "ImageSource", "Listener",

        # --- Flutter/Dart 系统级保护 (不建议删除) ---
        "State", "StatelessWidget", "StatefulWidget", "Widget", "Object",
        "String", "int", "double", "bool", "void", "dynamic", "List", "Map", "Set",
        "Future", "Stream", "Completer", "BuildContext", "Context", "Text",
        "Color", "Theme", "Image", "ChangeNotifier", "AppLifecycleState",
        "MaterialApp", "Scaffold", "Container", "Row", "Column", "Stack", "Key",
        "GlobalKey", "EdgeInsets", "TextStyle", "SingleChildRenderObjectWidget",
        "on", "part", "of", "import", "export", "library", "factory", "required",
        "static", "const", "final", "late", "var", "get", "set"
    }
}

# ================= 工具函数区域 =================

def get_project_name():
    """读取 pubspec.yaml 获取当前项目名"""
    pubspec = os.path.join(PROJECT_ROOT, "pubspec.yaml")
    if not os.path.exists(pubspec): return None
    with open(pubspec, 'r', encoding='utf-8') as f:
        for line in f:
            if line.strip().startswith("name:"):
                return line.split(":")[1].strip()
    return None

PROJECT_NAME = get_project_name()

def is_strict_ignored(path):
    """判断是否在绝对忽略名单中"""
    normalized = path.replace("\\", "/")
    lib_prefix = LIB_DIR.replace("\\", "/") + "/"
    is_lib_assets = normalized.startswith(lib_prefix) and "/assets/" in normalized[len(lib_prefix):]
    for item in CONFIG["NO_IMPORT_FIX_LIST"]:
        filename = os.path.basename(normalized)
        if filename == item:
            return True
        if item in ("assets", "fonts", "images") and is_lib_assets:
            continue
        if f"/{item}/" in normalized:
            return True
        if normalized.endswith(f"/{item}"):
            return True
    return False

def is_rename_ignored(path):
    """判断是否在普通忽略名单中 (只读模式)"""
    if is_strict_ignored(path): return True
    normalized = path.replace("\\", "/")
    for item in CONFIG["IGNORE_RENAMES"]:
        filename = os.path.basename(normalized)
        if filename == item: return True
        if f"/{item}/" in normalized: return True
        if normalized.endswith(f"/{item}"): return True
        if item.endswith("*") and filename.startswith(item[:-1]): return True
    return False

def has_annotation(file_path):
    """检查文件是否有代码生成注解，如果有则自动保护"""
    try:
        with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
            content = f.read()
            if "@JsonSerializable" in content or "@Freezed" in content:
                return True
    except:
        pass
    return False

PROTECTED_FILES = set()

# Phase 1 预计算的 basename 消歧结果。
# key   = 重构前的完整相对路径（如 lib/cex_copy_trade/cex_msx_copy_trade_enum.dart）
# value = 消歧后的新 basename（如 xcm_msx_copy_trade_enum.dart）
# 供 get_new_name_segment / compute_final_project_rel_path 统一读取，保证磁盘重命名与报告一致。
PATH_BASENAME_OVERRIDES = {}


def _sorted_snake_prefixes():
    """文件/目录旧前缀：最长优先，避免 cv 误匹配 msx。"""
    return sorted(CONFIG["OLD_PREFIXES"], key=len, reverse=True)


def _sorted_class_prefixes():
    """类名旧前缀：最长优先，避免 CV 误匹配 MSX 的中间段。"""
    return sorted(CONFIG.get("OLD_CLASS_PREFIXES", []), key=len, reverse=True)


def strip_old_snake_prefixes(base: str) -> str:
    """
    从 snake_case 名称开头循环剥掉 OLD_PREFIXES。
    匹配规则：base == prefix，或 base 以 prefix_ 开头。
    """
    if not base:
        return base
    changed = True
    while changed:
        changed = False
        for old_prefix in _sorted_snake_prefixes():
            if base == old_prefix:
                base = ""
                changed = True
                break
            prefix_with_sep = f"{old_prefix}_"
            if base.startswith(prefix_with_sep):
                base = base[len(prefix_with_sep):]
                changed = True
                break
    return base


def apply_new_snake_prefix(base: str) -> str:
    """剥旧前缀后加上 NEW_PREFIX。"""
    new_prefix = CONFIG["NEW_PREFIX"]
    stripped = strip_old_snake_prefixes(base)
    if stripped != base:
        if not stripped:
            return new_prefix
        return f"{new_prefix}_{stripped}"
    return f"{new_prefix}_{base}"


def strip_old_class_prefixes(name: str) -> str:
    """从 PascalCase 类名开头循环剥掉 OLD_CLASS_PREFIXES。"""
    if not name:
        return name
    changed = True
    while changed:
        changed = False
        for old_prefix in _sorted_class_prefixes():
            if name.startswith(old_prefix):
                name = name[len(old_prefix):]
                changed = True
                break
    return name


def _matched_class_prefix(cur: str):
    """返回 (剥掉的旧前缀, 剩余部分)；无匹配则 (None, cur)。"""
    for old_prefix in _sorted_class_prefixes():
        if cur.startswith(old_prefix):
            return old_prefix, cur[len(old_prefix):]
    return None, cur


def _target_class_prefix(stripped_prefix: Optional[str]) -> str:
    """根据配置决定写入类名的新前缀。"""
    remap = CONFIG.get("CLASS_PREFIX_REMAP") or {}
    if stripped_prefix and stripped_prefix in remap:
        return remap[stripped_prefix]
    return CONFIG["NEW_CLASS_PREFIX"]


def compute_new_class_name(cur: str, disambiguate_with: Optional[str] = None) -> str:
    """
    计算新类名：先剥 OLD_CLASS_PREFIXES，再拼目标前缀。

    正常路径:  CVCopyTradeType -> 剥 CV -> CopyTradeType -> XCM + CopyTradeType = XCMCopyTradeType
    消歧路径:  CVType 与 MSXType 均 -> XCMType 时，对 CVType 传入 disambiguate_with="CV"
              -> XCM + CV + Type = XCMCVType（或 CLASS_DISAMBIGUATOR_KEYWORDS 映射后的值）

    disambiguate_with: 碰撞消歧时插入 NEW_CLASS_PREFIX 与剩余类名之间的 PascalCase 片段。
    若无旧前缀可剥，则在原类名前直接加 NEW_CLASS_PREFIX（兜底逻辑）。
    """
    new_class_prefix = CONFIG["NEW_CLASS_PREFIX"]
    if cur.startswith(new_class_prefix):
        return cur

    stripped_prefix, remainder = _matched_class_prefix(cur)
    if stripped_prefix is not None:
        target_prefix = _target_class_prefix(stripped_prefix)
        if disambiguate_with:
            if not remainder:
                return f"{target_prefix}{disambiguate_with}"
            return f"{target_prefix}{disambiguate_with}{remainder}"
        if not remainder:
            return target_prefix
        return f"{target_prefix}{remainder}"

    capitalized_cur = cur[0].upper() + cur[1:] if len(cur) > 0 else cur
    return f"{new_class_prefix}{capitalized_cur}"


def _lookup_disambiguator_keywords(raw_prefixes, config_key: str, strategy: str):
    """
    将剥掉的旧前缀列表映射为消歧关键字列表（文件/类名通用）。

    参数:
      raw_prefixes  碰撞项「多剥掉」的前缀层，如 ['msx'] 或 ['CV']
      config_key    'FILE_DISAMBIGUATOR_KEYWORDS' 或 'CLASS_DISAMBIGUATOR_KEYWORDS'
      strategy      FILE_COLLISION_STRATEGY 或 COLLISION_STRATEGY 的当前值

    返回:
      list  映射后的关键字片段，用于拼接到新名称中间
      None  custom_keyword 策略下没有任何 prefix 命中配置时（调用方应跳过消歧）

    策略差异:
      suffix_old_prefix -> keyword_map.get(prefix, prefix)，未配置则沿用原 prefix
      custom_keyword    -> 仅保留 keyword_map 中存在的 prefix；全未命中则返回 None
    """
    keyword_map = CONFIG.get(config_key) or {}
    if not raw_prefixes:
        return []

    if strategy == "custom_keyword":
        mapped = []
        for prefix in raw_prefixes:
            if prefix not in keyword_map:
                continue
            mapped.append(keyword_map[prefix])
        return mapped or None

    mapped = []
    for prefix in raw_prefixes:
        mapped.append(keyword_map.get(prefix, prefix))
    return mapped


def _lookup_class_disambiguator(stripped_prefix: Optional[str], strategy: str) -> Optional[str]:
    """类名碰撞消歧：单个旧前缀 -> 单个关键字。"""
    if not stripped_prefix:
        return None
    result = _lookup_disambiguator_keywords([stripped_prefix], "CLASS_DISAMBIGUATOR_KEYWORDS", strategy)
    if result is None:
        return None
    return result[0] if result else None


def build_class_rename_map(class_names):
    """
    预计算全局类名映射 {旧类名: 新类名}，Phase 4 统一应用。

    流程:
      1. 按旧前缀长度降序排列（MSX 先于 CV），让「长前缀类」优先占短目标名
      2. 逐个计算默认新类名；若目标名未被占用则直接采纳
      3. 若碰撞则按 COLLISION_STRATEGY + CLASS_DISAMBIGUATOR_KEYWORDS 生成备选名
      4. 仍无法消歧的写入 CHANGE_LOGS['skipped_collisions']
    """
    strategy = CONFIG.get("COLLISION_STRATEGY", "suffix_old_prefix")
    new_class_prefix = CONFIG["NEW_CLASS_PREFIX"]

    # 长前缀优先，让 MSXType 先占住 XCMType
    ordered = sorted(
        class_names,
        key=lambda name: max(
            (len(p) for p in _sorted_class_prefixes() if name.startswith(p)),
            default=0,
        ),
        reverse=True,
    )

    rename_map = {}
    taken_targets = set(class_names)

    for cur in ordered:
        if cur in CONFIG["PROTECTED_CLASSES"]:
            continue
        if cur.startswith(new_class_prefix):
            continue

        stripped_prefix, _ = _matched_class_prefix(cur)
        new_name = compute_new_class_name(cur)

        if new_name == cur:
            continue

        if new_name not in taken_targets or new_name == cur:
            rename_map[cur] = new_name
            taken_targets.add(new_name)
            continue

        if strategy == "skip":
            print(f"   ⚠️ 跳过冲突: {cur} -> {new_name}")
            CHANGE_LOGS["skipped_collisions"].append(f"{cur} -> {new_name}")
            continue

        if strategy in ("suffix_old_prefix", "custom_keyword") and stripped_prefix:
            disambig_kw = _lookup_class_disambiguator(stripped_prefix, strategy)
            if disambig_kw is None:
                print(f"   ⚠️ 跳过冲突（未配置消歧关键字）: {cur} -> {new_name}")
                CHANGE_LOGS["skipped_collisions"].append(f"{cur} -> {new_name} (no disambiguator keyword)")
                continue
            alt_name = compute_new_class_name(cur, disambiguate_with=disambig_kw)
            if alt_name not in taken_targets:
                print(f"   🔀 类名碰撞消歧: {cur} -> {alt_name} (原目标 {new_name} 已被占用)")
                rename_map[cur] = alt_name
                taken_targets.add(alt_name)
                continue

        print(f"   ⚠️ 跳过冲突: {cur} -> {new_name}")
        CHANGE_LOGS["skipped_collisions"].append(f"{cur} -> {new_name}")

    return rename_map


def peel_snake_prefix_steps(base: str):
    """
    逐步剥掉 OLD_PREFIXES，返回 (剥掉的前缀列表, 剩余部分)。
    例: cex_msx_copy_trade_enum -> (['cex', 'msx'], 'copy_trade_enum')
    """
    steps = []
    current = base
    while current:
        peeled = False
        for old_prefix in _sorted_snake_prefixes():
            if current == old_prefix:
                steps.append(old_prefix)
                current = ""
                peeled = True
                break
            prefix_with_sep = f"{old_prefix}_"
            if current.startswith(prefix_with_sep):
                steps.append(old_prefix)
                current = current[len(prefix_with_sep):]
                peeled = True
                break
        if not peeled:
            break
    return steps, current


def _compose_snake_name(remainder: str, insert_prefixes=None) -> str:
    """
    拼合 snake_case 新名称。

    无消歧:  remainder=copy_trade_enum -> xcm_copy_trade_enum
    有消歧:  insert=['msx'], remainder=copy_trade_enum -> xcm_msx_copy_trade_enum
    """
    new_prefix = CONFIG["NEW_PREFIX"]
    if insert_prefixes:
        middle = "_".join(insert_prefixes)
        if remainder:
            return f"{new_prefix}_{middle}_{remainder}"
        return f"{new_prefix}_{middle}"
    if not remainder:
        return new_prefix
    return f"{new_prefix}_{remainder}"


def propose_snake_segment_rename(base: str):
    """
    计算 snake_case 段落的默认新名称及剥前缀元数据。
    返回 (new_base, peel_steps, remainder, changed)。
    """
    new_prefix = CONFIG["NEW_PREFIX"]
    if not base:
        return base, [], base, False
    if base == new_prefix or base.startswith(f"{new_prefix}_"):
        return base, [], base, False

    steps, remainder = peel_snake_prefix_steps(base)
    if steps:
        new_base = _compose_snake_name(remainder)
        return new_base, steps, remainder, new_base != base

    new_base = f"{new_prefix}_{base}"
    return new_base, [], base, True


def resolve_snake_segment_collisions(entries):
    """
    同一目录下多个文件/文件夹 basename 碰撞消歧。

    输入 entries 每项: (old_name, 默认new_base, peel_steps, remainder)
      peel_steps  依次剥掉的前缀，如 ['cex','msx']
      remainder   剥完后的剩余段，如 'copy_trade_enum'

    消歧规则（suffix_old_prefix / custom_keyword）:
      - 按 peel_steps 层数升序排序，层数最少者「赢得」短目标名 target_base
      - 其余项在 target_base 基础上，插入多剥掉的前缀（可经 FILE_DISAMBIGUATOR_KEYWORDS 替换）
      - 例: cex_copy_trade_enum(1层) 赢 xcm_copy_trade_enum；
            cex_msx_copy_trade_enum(2层) -> xcm_msx_copy_trade_enum

    返回: {old_name: resolved_new_base}
    """
    strategy = CONFIG.get("FILE_COLLISION_STRATEGY", CONFIG.get("COLLISION_STRATEGY", "suffix_old_prefix"))
    groups = defaultdict(list)
    for old_name, new_base, peel_steps, remainder in entries:
        groups[new_base].append((old_name, new_base, peel_steps, remainder))

    resolved = {}
    for target_base, group in groups.items():
        if len(group) == 1:
            old_name, new_base, _, _ = group[0]
            resolved[old_name] = new_base
            continue

        if strategy == "skip":
            for old_name, new_base, _, _ in group:
                print(f"   ⚠️ 跳过文件/目录名冲突: {old_name} -> {new_base}")
                CHANGE_LOGS["skipped_collisions"].append(f"{old_name} -> {new_base}")
            continue

        # 剥层数最少者优先占 target_base；其余项取「多出来的」前缀层做消歧插入
        group.sort(key=lambda item: (len(item[2]), item[0]))
        winner = group[0]
        winner_peel_count = len(winner[2])
        resolved[winner[0]] = target_base

        for old_name, new_base, peel_steps, remainder in group[1:]:
            # 比 winner 多剥的前缀 -> 插入段；层数相同则插入全部 peel_steps
            if len(peel_steps) > winner_peel_count:
                raw_insert = peel_steps[winner_peel_count:]
            else:
                raw_insert = peel_steps

            # 经 FILE_DISAMBIGUATOR_KEYWORDS 映射为自定义关键字（或 custom_keyword 策略过滤）
            insert = _lookup_disambiguator_keywords(raw_insert, "FILE_DISAMBIGUATOR_KEYWORDS", strategy)
            if insert is None:
                print(f"   ⚠️ 跳过文件/目录名冲突（未配置消歧关键字）: {old_name} -> {new_base}")
                CHANGE_LOGS["skipped_collisions"].append(f"{old_name} -> {new_base} (no disambiguator keyword)")
                continue

            alt_base = _compose_snake_name(remainder, insert_prefixes=insert)
            print(f"   🔀 文件名碰撞消歧: {old_name} -> {alt_base} (原目标 {new_base})")
            resolved[old_name] = alt_base

    return resolved


def _should_skip_segment_rename(name, is_file=False, full_path=None):
    if not name or name == "." or name == "..":
        return True
    if name == "main.dart":
        return True
    if is_rename_ignored(full_path if full_path else name):
        return True
    if name in CONFIG["IGNORE_PATH_NAMES"]:
        return True
    if is_file and full_path and full_path in PROTECTED_FILES:
        return True
    return False


def build_path_basename_overrides():
    """
    Phase 1 重命名前的预扫描：按「父目录」分组检测 basename 碰撞并消歧。

    步骤:
      1. 遍历 lib/ 收集所有待改文件/目录的 (默认新名, peel_steps, remainder)
      2. 同一 parent_rel 下调用 resolve_snake_segment_collisions 消歧
      3. 写入 PATH_BASENAME_OVERRIDES，后续 os.rename 与 report 共用此表

    必须在 scan_protected_files 之后、execute_physical_renames 实际 rename 之前调用。
    """
    PATH_BASENAME_OVERRIDES.clear()
    pending = {"files": defaultdict(list), "dirs": defaultdict(list)}

    for root, dirs, files in os.walk(LIB_DIR):
        parent_rel = os.path.relpath(root, PROJECT_ROOT).replace("\\", "/")

        for file in files:
            if not file.endswith(".dart"):
                continue
            full_path = os.path.join(root, file)
            if _should_skip_segment_rename(file, is_file=True, full_path=full_path):
                continue

            base, ext = os.path.splitext(file)
            new_base, steps, remainder, changed = propose_snake_segment_rename(base)
            if not changed:
                continue

            rel_path = os.path.relpath(full_path, PROJECT_ROOT).replace("\\", "/")
            pending["files"][parent_rel].append((file, new_base, steps, remainder, ext, rel_path))

        for dir_name in dirs:
            full_path = os.path.join(root, dir_name)
            if _should_skip_segment_rename(dir_name, full_path=full_path):
                continue

            new_base, steps, remainder, changed = propose_snake_segment_rename(dir_name)
            if not changed:
                continue

            rel_path = os.path.relpath(full_path, PROJECT_ROOT).replace("\\", "/")
            pending["dirs"][parent_rel].append((dir_name, new_base, steps, remainder, "", rel_path))

    for bucket in pending.values():
        for parent_rel, entries in bucket.items():
            resolve_input = [(e[0], e[1], e[2], e[3]) for e in entries]
            resolved = resolve_snake_segment_collisions(resolve_input)
            for old_name, new_base, _, _, ext, rel_path in entries:
                if old_name in resolved:
                    PATH_BASENAME_OVERRIDES[rel_path] = f"{resolved[old_name]}{ext}"


def get_new_name_segment(name, is_file=False, full_path=None, rel_path=None):
    """
    根据前缀配置（及 PATH_BASENAME_OVERRIDES 消歧结果）生成新的文件名/文件夹名。

    查找顺序:
      1. PATH_BASENAME_OVERRIDES 命中 -> 直接使用预计算的消歧 basename
      2. 忽略名单 / 受保护文件 -> 原样返回
      3. propose_snake_segment_rename 默认规则
    """
    if rel_path is None and full_path:
        rel_path = os.path.relpath(full_path, PROJECT_ROOT).replace("\\", "/")

    if rel_path and rel_path in PATH_BASENAME_OVERRIDES:
        return PATH_BASENAME_OVERRIDES[rel_path]

    if _should_skip_segment_rename(name, is_file=is_file, full_path=full_path):
        return name

    base, ext = os.path.splitext(name)
    new_base, _, _, changed = propose_snake_segment_rename(base)
    if not changed:
        return name
    return f"{new_base}{ext}"


def compute_final_project_rel_path(rel_path: str) -> str:
    """
    按命名规则计算重构后的完整相对路径（相对项目根）。
    用于 refactor_report.json，避免只记录 Phase 1 中间态路径。
    """
    rel_path = rel_path.replace("\\", "/")
    abs_path = os.path.join(PROJECT_ROOT, rel_path)
    if is_strict_ignored(abs_path):
        return rel_path

    parts = rel_path.split("/")
    new_parts = []
    for i, seg in enumerate(parts):
        if seg in CONFIG["IGNORE_PATH_NAMES"]:
            new_parts.append(seg)
            continue

        is_file = i == len(parts) - 1 and "." in seg
        if is_file and (is_rename_ignored(abs_path) or abs_path in PROTECTED_FILES):
            new_parts.append(seg)
            continue

        partial_old = "/".join(parts[: i + 1])
        new_parts.append(get_new_name_segment(
            seg,
            is_file=is_file,
            full_path=abs_path if is_file else None,
            rel_path=partial_old,
        ))

    return "/".join(new_parts)


def finalize_change_logs_paths():
    """将 files/directories 映射的 new 路径修正为全路径段变换后的最终路径。"""
    for key in ("files_renamed", "directories_renamed"):
        mapping = CHANGE_LOGS.get(key, {})
        CHANGE_LOGS[key] = {
            old_rel: compute_final_project_rel_path(old_rel)
            for old_rel in mapping
        }


def repair_report_paths(report_path=None):
    """修正已有 refactor_report.json 中路径映射的中间态问题。"""
    if report_path is None:
        report_path = os.path.join(SCRIPT_DIR, "refactor_report.json")
    if not os.path.isfile(report_path):
        print(f"❌ 报告不存在: {report_path}")
        return False

    with open(report_path, "r", encoding="utf-8") as f:
        report = json.load(f)

    for key in ("files_renamed", "directories_renamed"):
        mapping = report.get(key, {})
        report[key] = {
            old_rel: compute_final_project_rel_path(old_rel)
            for old_rel in mapping
        }

    report["timestamp"] = time.strftime("%Y-%m-%d %H:%M:%S", time.localtime())
    with open(report_path, "w", encoding="utf-8") as f:
        json.dump(report, f, indent=2, ensure_ascii=False)

    print(f"✅ 已修正报告路径映射: {report_path}")
    return True

def calculate_similarity(path1, path2):
    """计算两个路径的相似度，用于在多个同名文件中找最匹配的那个"""
    base = difflib.SequenceMatcher(None, path1, path2).ratio()
    t1 = set(re.split(r'[\\/_]', path1))
    t2 = set(re.split(r'[\\/_]', path2))
    common = t1.intersection(t2)
    return base + (len(common) * 0.25)


def is_internal_package_path(import_path: str) -> bool:
    if not import_path.startswith("package:"):
        return False
    if import_path.startswith(f"package:{PROJECT_NAME}/"):
        return True
    for alias in CONFIG["PACKAGE_ALIASES"]:
        if import_path.startswith(f"package:{alias}/"):
            return True
    return False


def package_path_to_lib_rel(import_path: str):
    prefixes = [f"package:{PROJECT_NAME}/"] + [f"package:{alias}/" for alias in CONFIG["PACKAGE_ALIASES"]]
    for prefix in prefixes:
        if import_path.startswith(prefix):
            return import_path[len(prefix):]
    return None


def lib_rel_file_exists(rel_path: str) -> bool:
    return os.path.isfile(os.path.join(LIB_DIR, rel_path))


def resolve_transformed_lib_rel(segments):
    """将 import 路径段转为 lib 内相对路径，并校验目标文件存在。"""
    if not segments:
        return None
    project_rel = compute_final_project_rel_path("lib/" + "/".join(segments))
    if not project_rel.startswith("lib/"):
        return None
    lib_rel = project_rel[4:]
    if lib_rel_file_exists(lib_rel):
        return lib_rel
    return None


def transform_import_path(import_path: str, importing_file_path=None) -> str:
    """将 import/export/part 路径按命名规则转换为磁盘上实际存在的路径。"""
    if import_path.startswith("dart:"):
        return import_path

    if import_path.startswith("package:"):
        if not is_internal_package_path(import_path):
            return import_path
        rel = package_path_to_lib_rel(import_path)
        if rel is None:
            return import_path
        new_rel = resolve_transformed_lib_rel(rel.split("/"))
        if new_rel:
            return f"package:{PROJECT_NAME}/{new_rel}"
        return import_path

    if importing_file_path:
        abs_import = os.path.normpath(os.path.join(os.path.dirname(importing_file_path), import_path))
        try:
            rel = os.path.relpath(abs_import, LIB_DIR).replace("\\", "/")
        except ValueError:
            return import_path
        if rel.startswith(".."):
            return import_path
        new_rel = resolve_transformed_lib_rel(rel.split("/"))
        if new_rel:
            target_abs = os.path.join(LIB_DIR, new_rel)
            return os.path.relpath(target_abs, os.path.dirname(importing_file_path)).replace("\\", "/")

    return import_path


def legacy_snake_stems(core_base: str, max_depth: int = 4):
    """生成旧文件名 alias，用于 file_map 反查多层旧前缀。"""
    stems = {core_base}
    frontier = {core_base}
    for _ in range(max_depth):
        next_frontier = set()
        for stem in frontier:
            for old_prefix in _sorted_snake_prefixes():
                candidate = f"{old_prefix}_{stem}" if stem else old_prefix
                if candidate not in stems:
                    stems.add(candidate)
                    next_frontier.add(candidate)
        frontier = next_frontier
        if not frontier:
            break
    return stems

# ================= 核心逻辑: Phase 0 扫描保护 =================
def scan_protected_files():
    print("🛡️ [Phase 0] 扫描注解文件 (@JsonSerializable)...")
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            path = os.path.join(root, file)
            if is_rename_ignored(path): continue

            if has_annotation(path):
                PROTECTED_FILES.add(path)
    print(f"✅ 已保护 {len(PROTECTED_FILES)} 个 Model 文件不被重命名。")

# ================= 核心逻辑: Phase 1 物理重命名 =================
def execute_physical_renames():
    print("🔨 [Phase 1] 强制物理重命名...")

    # 先全量预扫描碰撞并写入 PATH_BASENAME_OVERRIDES，再执行 rename。
    # 避免 os.rename 时两个源文件映射到同一目标导致后写覆盖先写（内容丢失）。
    build_path_basename_overrides()

    # 1. 重命名文件
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            full_path = os.path.join(root, file)
            if is_rename_ignored(full_path): continue

            new_filename = get_new_name_segment(file, is_file=True, full_path=full_path)
            if new_filename != file:
                try:
                    new_full_path = os.path.join(root, new_filename)
                    # 目标已存在且不是自身 -> 跳过，防止覆盖其他文件
                    if os.path.exists(new_full_path) and os.path.abspath(new_full_path) != os.path.abspath(full_path):
                        print(f"   ⚠️ 跳过重命名（目标已存在）: {file} -> {new_filename}")
                        CHANGE_LOGS["skipped_collisions"].append(f"{file} -> {new_filename} (target exists)")
                        continue
                    os.rename(full_path, new_full_path)

                    old_rel = os.path.relpath(full_path, PROJECT_ROOT).replace("\\", "/")
                    new_rel = compute_final_project_rel_path(old_rel)
                    CHANGE_LOGS["files_renamed"][old_rel] = new_rel
                except OSError as e:
                    print(f"   ⚠️ 重命名失败: {file} -> {new_filename} ({e})")

    # 2. 重命名目录 (自底向上，防止路径断裂)
    for root, dirs, files in os.walk(LIB_DIR, topdown=False):
        for dir_name in dirs:
            full_path = os.path.join(root, dir_name)
            if is_rename_ignored(full_path): continue

            new_dirname = get_new_name_segment(dir_name, full_path=full_path)
            if new_dirname != dir_name:
                try:
                    new_full_path = os.path.join(root, new_dirname)
                    if os.path.exists(new_full_path) and os.path.abspath(new_full_path) != os.path.abspath(full_path):
                        print(f"   ⚠️ 跳过重命名（目标已存在）: {dir_name} -> {new_dirname}")
                        CHANGE_LOGS["skipped_collisions"].append(f"{dir_name} -> {new_dirname} (target exists)")
                        continue
                    os.rename(full_path, new_full_path)

                    old_rel = os.path.relpath(full_path, PROJECT_ROOT).replace("\\", "/")
                    new_rel = compute_final_project_rel_path(old_rel)
                    CHANGE_LOGS["directories_renamed"][old_rel] = new_rel
                except OSError as e:
                    print(f"   ⚠️ 重命名失败: {dir_name} -> {new_dirname} ({e})")
    finalize_change_logs_paths()
    print("✅ 物理结构整理完成。")

# ================= 核心逻辑: Phase 2 语法修复 =================
def fix_broken_syntax():
    print("\n🚑 [Phase 2] 修复类名空格断裂...")
    # 修复因正则替换可能导致的 class Name 变成了 class New Name 的情况
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            path = os.path.join(root, file)
            if is_rename_ignored(path): continue
            if path in PROTECTED_FILES: continue

            try:
                with open(path, 'r', encoding='utf-8') as f: content = f.read()
                pattern = r'\b(class|enum|mixin|extension)\s+(MSX[a-zA-Z0-9_]+)\s+([A-Z][a-zA-Z0-9_]+)\b'
                new_content = content
                matches = re.finditer(pattern, content)
                has_fix = False
                for m in matches:
                    kw = m.group(1); p1 = m.group(2); p2 = m.group(3)
                    if p2 in ["extends", "implements", "with", "on"]: continue
                    full = f"{p1}{p2}"
                    new_content = new_content.replace(m.group(0), f"{kw} {full}")
                    new_content = new_content.replace(f"{p1} {p2}", full)
                    has_fix = True
                if has_fix:
                    with open(path, 'w', encoding='utf-8') as f: f.write(new_content)
            except Exception: pass
    print("✅ 语法修复完成。")

# ================= 核心逻辑: Phase 3 引用修复 =================
def fix_imports_reality_check():
    print("\n📊 [Phase 3] 修复引用 (智能索引 + 引用忽略)...")
    file_map = defaultdict(list)
    part_map = {}

    new_prefix = CONFIG["NEW_PREFIX"]

    # 1. 建立智能索引 (扫描所有非绝对忽略的文件)
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            path = os.path.join(root, file)

            # Key 1: 真实文件名
            rel = os.path.relpath(path, LIB_DIR).replace("\\", "/")
            pkg = f"package:{PROJECT_NAME}/{rel}"
            file_map[file].append(pkg)

            # Key 2: 核心文件名 (去前缀)
            core_name = file
            if file.startswith(f"{new_prefix}_"):
                core_name = file.replace(f"{new_prefix}_", "", 1)
                if core_name != file:
                    file_map[core_name].append(pkg)
            elif file.startswith(new_prefix) and len(file) > len(new_prefix):
                core_name = file[len(new_prefix):]
                if core_name: file_map[core_name].append(pkg)

            # Key 3: 反向模拟旧文件名 (多层旧前缀 alias)
            base_stem, file_ext = os.path.splitext(file)
            core_base = base_stem
            if base_stem.startswith(f"{new_prefix}_"):
                core_base = base_stem[len(new_prefix) + 1:]
            elif base_stem == new_prefix:
                core_base = ""
            for stem in legacy_snake_stems(core_base):
                file_map[f"{stem}{file_ext}"].append(pkg)

    # 2. 建立 Part 关系
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if file.endswith(".dart"):
                path = os.path.join(root, file)
                try:
                    with open(path, 'r', encoding='utf-8') as f:
                        m = re.search(r"part\s+of\s+(['\"])(.+?)(['\"]);", f.read(1024))
                        if m: part_map[file] = os.path.basename(m.group(2))
                except: pass

    # 3. 逐个文件修复 Import
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            path = os.path.join(root, file)

            # 绝对忽略的文件不修复
            if is_strict_ignored(path): continue
            if file.endswith(".g.dart") or file.endswith(".freezed.dart"): continue

            try:
                with open(path, 'r', encoding='utf-8') as f: content = f.read()
                new_c = content

                def cb(m):
                    full=m.group(0); kw=m.group(1); q=m.group(2); p=m.group(3); end=m.group(4)

                    for ignore_ref in CONFIG["IGNORED_REFERENCES"]:
                        if p.endswith(ignore_ref):
                            return full

                    if p.startswith("dart:"):
                        return full

                    transformed = transform_import_path(p, importing_file_path=path)
                    if transformed != p:
                        if kw == 'part':
                            final = os.path.basename(transformed)
                            if p != final:
                                return f"part {q}{final}{end}"
                        else:
                            return f"{kw} {q}{transformed}{end}"

                    is_internal = False
                    if p.startswith("package:"):
                        is_internal = is_internal_package_path(p)
                        if not is_internal:
                            return full
                    elif not p.startswith("dart:"):
                        is_internal = True

                    if not is_internal:
                        return full

                    fname = os.path.basename(p)
                    cands = file_map.get(fname)

                    if not cands:
                        return full

                    best = p
                    if len(cands) == 1:
                        best = cands[0]
                    else:
                        bs = -1
                        feat = p if p.startswith("package:") else os.path.join(os.path.dirname(path), p)
                        for c in cands:
                            if c.endswith(f"/{file}"): continue
                            s = calculate_similarity(feat, c)
                            if s > bs: bs = s; best = c

                    rname = os.path.basename(best)
                    if rname in part_map:
                        pp = file_map.get(part_map[rname])
                        if pp and kw != 'part': best = pp[0]

                    if kw == 'part':
                        final = os.path.basename(best)
                        if p != final: return f"part {q}{final}{end}"
                    else:
                        if p != best: return f"{kw} {q}{best}{end}"
                    return full

                new_c = re.sub(r'(import|export|part)\s+([\'"])(.+?)([\'"])', cb, new_c)
                if new_c != content:
                    with open(path, 'w', encoding='utf-8') as f: f.write(new_c)
            except: pass
    print("✅ 引用修复完成。")

# ================= 核心逻辑: Phase 3.5 main.dart 专用回滚 =================
def revert_main_dart_references():
    print("\n🚑 [Phase 3.5] 修复 main.dart 引用错误...")
    wrong_name = f"{CONFIG['NEW_PREFIX']}_main.dart"
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            path = os.path.join(root, file)
            if is_strict_ignored(path): continue

            try:
                with open(path, 'r', encoding='utf-8') as f: content = f.read()
                if wrong_name in content:
                    new_content = content.replace(wrong_name, "main.dart")
                    with open(path, 'w', encoding='utf-8') as f: f.write(new_content)
            except: pass
    print(f"✅ 已修正 main.dart 引用。")

# ================= 核心逻辑: Phase 4 类名同步 =================
def sync_class_names():
    print("\n🧬 [Phase 4] 类名同步 (碰撞检测+驼峰修复)...")

    # 1. 预扫描：收集待改类名（只来自非忽略、非生成注解文件）
    scan_files = []
    candidate_classes = set()
    for root, _, fs in os.walk(LIB_DIR):
        for f in fs:
            if f.endswith(".dart"):
                path = os.path.join(root, f)
                if is_rename_ignored(path):
                    continue
                scan_files.append(path)
                try:
                    with open(path, 'r', encoding='utf-8', errors='ignore') as fr:
                        content = fr.read()
                    if "@JsonSerializable" in content or "@Freezed" in content:
                        continue
                    defs = re.findall(r'\b(class|enum|mixin|extension)\s+([A-Za-z0-9_]+)', content)
                    for _, cls_name in defs:
                        if cls_name != 'on':
                            candidate_classes.add(cls_name)
                except Exception:
                    pass

    # 2. 全局预计算映射（含碰撞消歧），再逐文件应用
    rename_map = build_class_rename_map(candidate_classes)

    for path in scan_files:
        try:
            with open(path, 'r', encoding='utf-8') as f:
                content = f.read()

            if "@JsonSerializable" in content or "@Freezed" in content:
                continue

            new_content = content
            file_mod = False
            for old_name in sorted(rename_map.keys(), key=len, reverse=True):
                if old_name in new_content:
                    new_content = re.sub(rf'\b{old_name}\b', rename_map[old_name], new_content)
                    file_mod = True

            if file_mod:
                with open(path, 'w', encoding='utf-8') as f:
                    f.write(new_content)
        except Exception:
            pass

    CHANGE_LOGS["classes_renamed"] = rename_map

    # 3. 全局引用替换 (应用到所有非绝对忽略文件)
    if rename_map:
        print(f"   ↳ 正在将 {len(rename_map)} 个新类名应用到全局...")
        sorted_old = sorted(rename_map.keys(), key=len, reverse=True)

        for root, _, fs in os.walk(LIB_DIR):
            for f in fs:
                if not f.endswith(".dart"): continue
                path = os.path.join(root, f)

                if is_strict_ignored(path): continue
                if f.endswith(".g.dart") or f.endswith(".freezed.dart"): continue

                try:
                    with open(path, 'r', encoding='utf-8') as f_read:
                        content = f_read.read()

                    new_c = content
                    for old in sorted_old:
                        if old in new_c:
                            new_c = re.sub(rf'\b{old}\b', rename_map[old], new_c)

                    if new_c != content:
                        with open(path, 'w', encoding='utf-8') as f_write:
                            f_write.write(new_c)
                except Exception: pass

    print("✅ 类名同步完成。")

# ================= 核心逻辑: Phase 6 生成文件修复 =================
def fix_gen():
    print("\n🔧 [Phase 6] 修复 Generated...")
    for root, _, files in os.walk(LIB_DIR):
        for file in files:
            if not file.endswith(".dart"): continue
            path = os.path.join(root, file)
            if is_strict_ignored(path): continue

            try:
                with open(path, 'r', encoding='utf-8') as f: lines = f.readlines()
                nl = []
                mod = False
                for l in lines:
                    m = re.search(r"part\s+(['\"])(.+?)(['\"]);", l)
                    if m:
                        q=m.group(1); pf=m.group(2); end=m.group(3)

                        # 检查引用忽略
                        skip = False
                        for ignore_ref in CONFIG["IGNORED_REFERENCES"]:
                            if pf.endswith(ignore_ref): skip = True; break
                        if skip:
                            nl.append(l); continue

                        new_pf = get_new_name_segment(pf)
                        if pf != new_pf:
                            nl.append(f"part {q}{new_pf}{end};\n"); mod = True; continue
                    nl.append(l)
                if mod:
                    with open(path, 'w', encoding='utf-8') as f: f.writelines(nl)
            except: pass
    print("✅ 完成。")

# ================= 核心逻辑: Phase 7 生成报告 =================
def save_json_report():
    scripts_dir = os.path.join(PROJECT_ROOT, "scripts")
    if not os.path.exists(scripts_dir):
        try:
            os.makedirs(scripts_dir)
        except:
            scripts_dir = PROJECT_ROOT

    report_path = os.path.join(scripts_dir, "refactor_report.json")

    CHANGE_LOGS["timestamp"] = time.strftime("%Y-%m-%d %H:%M:%S", time.localtime())
    CHANGE_LOGS["project_name"] = PROJECT_NAME

    print(f"\n📝 [Phase 7] 生成重构报告: {report_path}")
    try:
        with open(report_path, 'w', encoding='utf-8') as f:
            json.dump(CHANGE_LOGS, f, indent=2, ensure_ascii=False)
        print("✅ 报告已生成。")
    except Exception as e:
        print(f"❌ 报告生成失败: {e}")

def main():
    import argparse
    parser = argparse.ArgumentParser(description="Flutter 项目自动化重构工具")
    parser.add_argument(
        "--fix-report-only",
        action="store_true",
        help="仅修正 refactor_report.json 中的路径映射（不执行重构）",
    )
    parser.add_argument(
        "--fix-imports-only",
        action="store_true",
        help="仅执行 Phase 3 import 修复，不重命名文件/类",
    )
    args = parser.parse_args()

    print(f"==================================================")
    print(f"   Flutter 重构工具  (Doc Edition)")
    print(f"   当前项目名: {PROJECT_NAME}")
    print(f"==================================================\n")
    if not PROJECT_NAME:
        print("❌ 无法读取 pubspec.yaml 中的 name 字段，脚本终止。")
        return

    if args.fix_report_only:
        repair_report_paths()
        return

    if args.fix_imports_only:
        fix_imports_reality_check()
        print("\n🎉 import 修复完成！")
        print("👉 请务必执行: flutter clean && flutter pub get && dart run build_runner build --delete-conflicting-outputs")
        return

    scan_protected_files()
    execute_physical_renames()
    fix_broken_syntax()
    fix_imports_reality_check()
    revert_main_dart_references()
    sync_class_names()
    fix_gen()
    save_json_report()

    print("\n🎉 全部完成！")
    print("👉 请务必执行: flutter clean && flutter pub get && dart run build_runner build --delete-conflicting-outputs")

if __name__ == "__main__":
    main()