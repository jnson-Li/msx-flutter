"""
iOS 项目混淆脚本 (MSX 定制版)
==========================================
特性：
1. 目标目录：flutter_jc/ios/MSX（脚本位于 flutter_jc/scripts/）
2. 仿生词库：科技/数据/量子物理主题
3. 保留底层修复容错机制与确定性生成逻辑
"""

import os
import re
import random
import string
import sys
import json
import hashlib
from pathlib import Path
from typing import Dict, List, Set, Tuple

# ==================== 配置区域 ====================

# 脚本位于 flutter_jc/scripts/，混淆目标为 flutter_jc/ios/MSX
SCRIPT_DIR = Path(__file__).resolve().parent
PROJECT_ROOT = SCRIPT_DIR.parent
IOS_DIR = PROJECT_ROOT / "ios"

# 目标混淆目录
RUNNER_DIR = IOS_DIR / "MSX"

# Xcode 工程文件：ios/MSX.xcodeproj 或 ios/MSX/MSX.xcodeproj
XCODE_PROJECT_FILE = IOS_DIR / "MSX.xcodeproj" / "project.pbxproj"
if not XCODE_PROJECT_FILE.exists():
    XCODE_PROJECT_FILE = RUNNER_DIR / "MSX.xcodeproj" / "project.pbxproj"

# 需要忽略的文件夹（不进行混淆）
IGNORE_FOLDERS = {
    'DXRisk', 'Lib', 'Assets.xcassets', 'Base.lproj', 'ar.lproj', 'en.lproj',
    'es.lproj', 'hi.lproj', 'id.lproj', 'ja.lproj', 'ko.lproj', 'ru.lproj',
    'th.lproj', 'tr.lproj', 'vi.lproj', 'zh-Hans.lproj', 'zh-Hant.lproj',
    '.git', 'Pods', 'Frameworks', 'Products', 'DerivedData','GTCaptcha4','Support'
}

# 需要忽略的文件（不进行混淆）
IGNORE_FILES = {
    'AppDelegate.swift',
    'AppHostApi.swift',
    'Info.plist',
    'MSX-Bridging-Header.h',
    'GeneratedPluginRegistrant.h',
    'GeneratedPluginRegistrant.m',
    'GoogleService-Info.plist',
    'Launch.storyboard',
    'Main.storyboard',
    "MXCSafeManger.swift",
    'JCH5CookieManager.swift',
}

# 需要忽略的类名（不进行混淆）
IGNORE_CLASSES = {
    'AppDelegate',
    'FlutterAppInfoApi', 'HostAppInfoApi', 'HostAppInfoApiSetup',
    'PigeonError', 'FlutterAppInfoApiProtocol',
    'Int', 'String', 'Bool', 'Double', 'Float', 'Character',
    'Array', 'Dictionary', 'Set', 'Optional', 'Range', 'ClosedRange',
    'Any', 'AnyObject', 'AnyClass', 'AnyHashable', 'Data',
    'Error', 'Codable', 'Encodable', 'Decodable',
    'Equatable', 'Comparable', 'Hashable', 'Identifiable',
    'Collection', 'Sequence', 'IteratorProtocol',
    'Void', 'Never', 'Result',
    'JCUI','ThemePicker',
    # --- 下面是新增的 Swift 基础系统类/结构体，防止 extension 误伤 ---
    'URL', 'URLRequest', 'URLResponse', 'URLSession',
    'Date', 'UUID', 'Task', 'Notification',
    'CGFloat', 'CGPoint', 'CGSize', 'CGRect', 'Swift',
    # --- 本次排查出的新增系统和高危底层类 ---
    'Decimal', 'Formatter', 'Encoding', 'Results',
    'JCH5CookieManager',

}

# 需要忽略的文件扩展名
IGNORE_EXTENSIONS = {
    '.png', '.jpg', '.jpeg', '.gif', '.webp',
    '.json', '.plist', '.strings', '.xcconfig',
    '.h', '.m', '.mm', '.lproj',
    '.framework', '.bundle', '.xcframework',
}

# 文件夹前缀和类前缀 (建议使用 JC 或 CM)
FOLDER_PREFIX = "XC"
CLASS_PREFIX = "XC"

# 是否启用混淆
RENAME_FOLDERS = True
RENAME_CLASSES = True

# 映射文件保存路径 (保存在 scripts 目录下)
MAPPING_FILE = SCRIPT_DIR / "ios_obfuscation_mapping.json"

# ==================== 全新“科技/矩阵”词库混淆配置 ====================

# A类：业务/功能后缀（偏“工程/领域服务”风格）
WORD_LIST_A =[
    'Manager', 'Service', 'Provider', 'Repository', 'Gateway',
    'Controller', 'Mediator', 'Adapter', 'Translator', 'Formatter',
    'Serializer', 'Parser', 'Builder', 'Factory', 'Composer',
    'Orchestrator', 'Synchronizer', 'Monitor', 'Inspector', 'Auditor',
    'Planner', 'Runner', 'Handler', 'Processor', 'Evaluator',
    'Notifier', 'Reporter', 'Indexer', 'Cache', 'Session'
]

# B类：实体/名词（偏“地理/航海/气象/地质”主题，避免与原词库相似）
WORD_LIST_B =[
    'Harbor', 'Tide', 'Current', 'Reef', 'Cove', 'Strait', 'Delta', 'Bay',
    'Dune', 'Canyon', 'Ridge', 'Valley', 'Plateau', 'Summit', 'Glacier',
    'Monsoon', 'Breeze', 'Nimbus', 'Aurora', 'Mirage', 'Lantern', 'Beacon',
    'Compass', 'Sail', 'Anchor', 'Keel', 'Voyage', 'Atlas', 'Harborline', 'Seaway'
]

# C类：形容词/修饰词（偏“质感/可靠/节奏”主题，避免与原词库重复）
WORD_LIST_C =[
    'Calm', 'Brisk', 'Steady', 'Silent', 'Gentle', 'Bright', 'Crisp',
    'Mellow', 'Keen', 'Neat', 'Tidy', 'Exact', 'Durable', 'Resilient',
    'Swiftly', 'Solidly', 'Careful', 'Prudent', 'Focused', 'Trusted',
    'Warm', 'Cool', 'Dry', 'Fresh', 'Dense', 'Light', 'Smooth',
    'Plain', 'Lively', 'Quiet'
]

# 敏感词黑名单（避免触发系统类检测）
FORBIDDEN_WORDS = {
    'Apple', 'System', 'NS', 'UI', 'Web', 'Kit', 'Private', 'Crypto',
    'Foundation', 'CoreData', 'UIKit', 'AppKit', 'SwiftUI', 'Combine','URL'
}

# 命名模板类型
NAMING_TEMPLATES =[
    'C_B_A',  # 示例: SecureMatrixRouter
    'B_A',    # 示例: QuantumNode
    'B_B_A',  # 示例: NexusPulseDispatcher
    'C_B_B_A' # 示例: SyncGridVectorProxy
]

# ==================== 工具函数 ====================

class SeededRandom:
    def __init__(self, seed: int):
        self.seed = seed & 0xFFFFFFFF
        self.state = self.seed

    def _next(self):
        self.state = (self.state * 1103515245 + 12345) & 0xFFFFFFFF
        return self.state

    def choice(self, seq):
        if not seq:
            return None
        index = self._next() % len(seq)
        return seq[index]

    def choices(self, population, k=1):
        result =[]
        for _ in range(k):
            index = self._next() % len(population)
            result.append(population[index])
        return result

def generate_fake_class_name(class_name: str, used_names: Set[str]) -> str:
    seed = int(hashlib.md5(class_name.encode('utf-8')).hexdigest(), 16)
    seeded_random = SeededRandom(seed)
    max_attempts = 200

    for attempt in range(max_attempts):
        template = seeded_random.choice(NAMING_TEMPLATES)
        adj = seeded_random.choice(WORD_LIST_C)
        noun1 = seeded_random.choice(WORD_LIST_B)
        noun2 = seeded_random.choice(WORD_LIST_B)
        suffix = seeded_random.choice(WORD_LIST_A)

        if template == 'C_B_A':
            new_name = f"{adj}{noun1}{suffix}"
        elif template == 'B_A':
            new_name = f"{noun1}{suffix}"
        elif template == 'B_B_A':
            while noun2 == noun1:
                noun2 = seeded_random.choice(WORD_LIST_B)
            new_name = f"{noun1}{noun2}{suffix}"
        else:
            while noun2 == noun1:
                noun2 = seeded_random.choice(WORD_LIST_B)
            new_name = f"{adj}{noun1}{noun2}{suffix}"

        contains_forbidden = any(
            forbidden.lower() in new_name.lower()
            for forbidden in FORBIDDEN_WORDS
        )
        if contains_forbidden:
            continue

        if new_name not in used_names:
            return new_name

    backup_suffix = ''.join(seeded_random.choices(string.ascii_uppercase + string.digits, k=8))
    backup_name = f"{CLASS_PREFIX}{backup_suffix}"

    attempt = 0
    original_seed = seed
    while backup_name in used_names and attempt < 100:
        seed = (original_seed + attempt + 1) & 0xFFFFFFFF
        seeded_random = SeededRandom(seed)
        backup_suffix = ''.join(seeded_random.choices(string.ascii_uppercase + string.digits, k=8))
        backup_name = f"{CLASS_PREFIX}{backup_suffix}"
        attempt += 1

    return backup_name

def should_ignore_path(path: Path) -> bool:
    if path.name in IGNORE_FOLDERS:
        return True
    if path.is_file() and path.name in IGNORE_FILES:
        return True
    if path.suffix in IGNORE_EXTENSIONS:
        return True
    for part in path.parts:
        if part in IGNORE_FOLDERS:
            return True
    return False

def find_swift_files(root_dir: Path) -> List[Path]:
    swift_files =[]
    for file_path in root_dir.rglob("*.swift"):
        if not should_ignore_path(file_path):
            swift_files.append(file_path)
    return swift_files

def extract_class_names(file_path: Path) -> Set[str]:
    class_names = set()
    try:
        with open(file_path, 'r', encoding='utf-8', errors='ignore') as f:
            content = f.read()

        class_pattern = r'\b(?:class|struct|enum|protocol)\s+([A-Z][a-zA-Z0-9_]*)\s*[:{]'
        matches = re.findall(class_pattern, content)
        for match in matches:
            if not match.startswith(('NS', 'UI', 'CG', 'CA', 'AV', 'SK', 'SCN', 'MTL')):
                if match not in IGNORE_CLASSES:
                    class_names.add(match)

        extension_pattern = r'\bextension\s+([A-Z][a-zA-Z0-9_]*)'
        ext_matches = re.findall(extension_pattern, content)
        for match in ext_matches:
            if not match.startswith(('NS', 'UI', 'CG', 'CA', 'AV', 'SK', 'SCN', 'MTL')):
                if match not in IGNORE_CLASSES:
                    class_names.add(match)

        global_const_pattern = r'^\s*(?:let|var|public let|public var|private let|private var|internal let|internal var)\s+([A-Z][a-zA-Z0-9_]*)\s*='
        global_const_matches = re.findall(global_const_pattern, content, re.MULTILINE)
        for match in global_const_matches:
            class_names.discard(match)

    except Exception as e:
        print(f"⚠️ 读取文件失败: {file_path} - {e}")
    return class_names

def scan_all_classes(swift_files: List[Path]) -> Dict[str, str]:
    all_classes = set()
    print("🔍 正在扫描类名...")
    for file_path in swift_files:
        classes = extract_class_names(file_path)
        all_classes.update(classes)

    existing_mapping = {}
    if MAPPING_FILE.exists():
        try:
            with open(MAPPING_FILE, 'r', encoding='utf-8') as f:
                mapping_data = json.load(f)
                existing_mapping = mapping_data.get('class_mapping', {})
                if existing_mapping:
                    print(f"📂 发现已有映射文件，包含 {len(existing_mapping)} 个类名映射")
        except Exception as e:
            print(f"⚠️ 读取已有映射文件失败: {e}")

    class_mapping = {}
    used_names = set()

    for old_name, new_name in existing_mapping.items():
        if old_name in all_classes and old_name not in IGNORE_CLASSES:
            used_names.add(new_name)

    print("🎲 正在生成仿生类名（科技矩阵词库，确定性生成）...")
    for class_name in sorted(all_classes):
        if class_name not in IGNORE_CLASSES:
            if class_name in existing_mapping:
                new_name = existing_mapping[class_name]
                class_mapping[class_name] = new_name
                if len(class_mapping) <= 5:
                    print(f"  📝 {class_name} -> {new_name} (复用已有映射)")
            else:
                new_name = generate_fake_class_name(class_name, used_names)
                if new_name:
                    class_mapping[class_name] = new_name
                    used_names.add(new_name)
                    if len(class_mapping) <= 5:
                        print(f"  📝 {class_name} -> {new_name}")

    print(f"✅ 找到 {len(class_mapping)} 个类，已生成混淆名称")
    if existing_mapping:
        reused_count = sum(1 for name in class_mapping.keys() if name in existing_mapping)
        if reused_count > 0:
            print(f"📋 复用了 {reused_count} 个已有映射，新增 {len(class_mapping) - reused_count} 个映射")
    return class_mapping

def replace_class_names_in_file(file_path: Path, class_mapping: Dict[str, str]) -> bool:
    try:
        with open(file_path, 'r', encoding='utf-8') as f:
            content = f.read()

        original_content = content
        sorted_classes = sorted(class_mapping.keys(), key=len, reverse=True)

        for old_name in sorted_classes:
            new_name = class_mapping[old_name]
            if old_name in IGNORE_CLASSES:
                continue

            pattern = r'\b' + re.escape(old_name) + r'\b'
            lines = content.split('\n')
            new_lines =[]

            for line in lines:
                if re.match(r'^\s*(let|var|public let|public var|private let|private var|internal let|internal var)\s+' + re.escape(old_name) + r'\s*=', line):
                    new_lines.append(line)
                else:
                    if re.search(pattern, line):
                        line = re.sub(pattern, new_name, line)
                    new_lines.append(line)
            content = '\n'.join(new_lines)

        if content != original_content:
            with open(file_path, 'w', encoding='utf-8') as f:
                f.write(content)
            return True

    except Exception as e:
        print(f"⚠️ 处理文件失败: {file_path} - {e}")
    return False

def rename_swift_file(file_path: Path, class_mapping: Dict[str, str]) -> Tuple[Path, Path]:
    file_name = file_path.stem
    if file_name in class_mapping:
        new_name = class_mapping[file_name] + file_path.suffix
        new_path = file_path.parent / new_name
        try:
            file_path.rename(new_path)
            return file_path, new_path
        except Exception as e:
            print(f"⚠️ 重命名文件失败: {file_path} - {e}")
    return file_path, file_path

def process_folders(runner_dir: Path) -> Dict[str, str]:
    if not RENAME_FOLDERS:
        return {}

    folder_mapping = {}
    all_folders =[]

    for folder_path in runner_dir.rglob("*"):
        if folder_path.is_dir() and not should_ignore_path(folder_path):
            all_folders.append(folder_path)

    all_folders.sort(key=lambda p: len(p.parts), reverse=True)

    print("🔄 正在重命名文件夹...")
    for folder_path in all_folders:
        old_name = folder_path.name
        parent_name = folder_path.parent.name

        if parent_name in folder_mapping:
            new_parent_name = folder_mapping[parent_name]
            new_parent_path = folder_path.parent.parent / new_parent_name
            folder_path = new_parent_path / old_name

        new_name = f"{FOLDER_PREFIX}{old_name}"
        new_path = folder_path.parent / new_name

        try:
            if folder_path.exists():
                folder_path.rename(new_path)
                rel_path = str(folder_path.relative_to(runner_dir))
                folder_mapping[rel_path] = str(new_path.relative_to(runner_dir))
                print(f"  📁 {rel_path} -> {str(new_path.relative_to(runner_dir))}")
        except Exception as e:
            print(f"⚠️ 重命名文件夹失败: {folder_path} - {e}")

    return folder_mapping

def update_pbxproj_file_paths(pbxproj_path: Path, folder_mapping: Dict[str, str], file_mapping: Dict[str, str]):
    print("🔄 正在更新 project.pbxproj 文件路径...")
    try:
        with open(pbxproj_path, 'r', encoding='utf-8') as f:
            content = f.read()

        original_content = content

        # 1. 更新文件夹路径
        sorted_folders = sorted(folder_mapping.items(), key=lambda x: len(x[0]), reverse=True)
        for old_folder_path, new_folder_path in sorted_folders:
            old_escaped = re.escape(old_folder_path)
            new_escaped = new_folder_path

            pattern = rf'path = {old_escaped}(/|";|;)'
            replacement = rf'path = {new_escaped}\g<1>'
            content = re.sub(pattern, replacement, content)

            content = content.replace(f'/* {old_folder_path} */', f'/* {new_folder_path} */')
            content = content.replace(f'/* {old_folder_path}/', f'/* {new_folder_path}/')

            old_folder_name = Path(old_folder_path).name
            new_folder_name = Path(new_folder_path).name
            if old_folder_name != new_folder_name:
                if old_folder_name != "Flutter":
                    # 【安全修复】继承原有的引号状态 \g<1> \g<2> 保证绝对平衡
                    pattern = rf'(path\s*=\s*)("?){re.escape(old_folder_name)}\2;'
                    replacement = rf'\g<1>\g<2>{new_folder_name}\g<2>;'
                    content = re.sub(pattern, replacement, content)

                    # 【安全修复】以文件夹开头的长路径：连同它前面的引号一并继承
                    pattern_start = rf'(path\s*=\s*"?){re.escape(old_folder_name)}/'
                    replacement_start = rf'\g<1>{new_folder_name}/'
                    content = re.sub(pattern_start, replacement_start, content)

                    # 嵌在中间的文件夹替换
                    pattern_mid = rf'/{re.escape(old_folder_name)}/'
                    replacement_mid = f'/{new_folder_name}/'
                    content = re.sub(pattern_mid, replacement_mid, content)

        # 防止 Flutter 目录被误伤
        content = re.sub(r'path = CVFlutter/(AppFrameworkInfo\.plist|Debug\.xcconfig|Release\.xcconfig|Generated\.xcconfig)',
                         r'path = Flutter/\1', content)

        # 2. 更新文件路径
        sorted_files = sorted(file_mapping.items(), key=lambda x: len(x[0]), reverse=True)
        for old_file_path, new_file_path in sorted_files:
            old_name = Path(old_file_path).name
            new_name = Path(new_file_path).name
            old_dir = str(Path(old_file_path).parent)
            new_dir = str(Path(new_file_path).parent)

            if old_dir != '.':
                old_full = old_dir + '/' + old_name
                new_full = new_dir + '/' + new_name
                content = content.replace(old_full, new_full)

            content = content.replace(f'/* {old_name} */', f'/* {new_name} */')

            # 【安全修复】文件名的替换也继承原有的引号状态
            pattern_path = rf'(path\s*=\s*)("?){re.escape(old_name)}\2;'
            replacement_path = rf'\g<1>\g<2>{new_name}\g<2>;'
            content = re.sub(pattern_path, replacement_path, content)

            pattern_name = rf'(name\s*=\s*)("?){re.escape(old_name)}\2;'
            replacement_name = rf'\g<1>\g<2>{new_name}\g<2>;'
            content = re.sub(pattern_name, replacement_name, content)

            # 【安全修复】保留路径结尾任意的标点符号（比如 "; 或 ; 或 "）
            pattern_slash = rf'/{re.escape(old_name)}(["\']?;)'
            replacement_slash = rf'/{new_name}\g<1>'
            content = re.sub(pattern_slash, replacement_slash, content)

        if content != original_content:
            with open(pbxproj_path, 'w', encoding='utf-8') as f:
                f.write(content)
            print("✅ project.pbxproj 文件路径已更新")

    except Exception as e:
        print(f"❌ 更新 project.pbxproj 失败: {e}")
def update_pbxproj_class_names(pbxproj_path: Path, class_mapping: Dict[str, str]):
    print("🔄 正在更新 project.pbxproj 中的类名...")
    try:
        with open(pbxproj_path, 'r', encoding='utf-8') as f:
            content = f.read()

        original_content = content
        sorted_classes = sorted(class_mapping.keys(), key=len, reverse=True)

        for old_name in sorted_classes:
            new_name = class_mapping[old_name]
            if new_name in content:
                continue
            if old_name in IGNORE_CLASSES:
                continue

            patterns =[
                (rf'/\* {re.escape(old_name)} \*/', f'/* {new_name} */'),
                (rf'/\* {re.escape(old_name)}\.swift \*/', f'/* {new_name}.swift */'),
                (rf'/\* {re.escape(old_name)}/', f'/* {new_name}/'),
            ]

            for pattern, replacement in patterns:
                content = re.sub(pattern, replacement, content)

        if content != original_content:
            with open(pbxproj_path, 'w', encoding='utf-8') as f:
                f.write(content)
            print("✅ project.pbxproj 类名已更新")

    except Exception as e:
        print(f"❌ 更新 project.pbxproj 类名失败: {e}")

def fix_ignored_files_class_references(class_mapping: Dict[str, str]) -> int:
    print("🔄 正在修复被忽略文件中的类名引用...")
    ignored_files_to_fix = [RUNNER_DIR / 'AppDelegate.swift']
    fixed_count = 0

    for file_path in ignored_files_to_fix:
        if not file_path.exists():
            continue
        try:
            content = file_path.read_text(encoding='utf-8')
            original_content = content
            sorted_classes = sorted(class_mapping.keys(), key=len, reverse=True)
            for old_name in sorted_classes:
                new_name = class_mapping[old_name]
                if old_name in IGNORE_CLASSES:
                    continue
                pattern = r'\b' + re.escape(old_name) + r'\b'
                content = re.sub(pattern, new_name, content)

            if content != original_content:
                file_path.write_text(content, encoding='utf-8')
                fixed_count += 1
                print(f"  ✅ 已更新: {file_path.relative_to(RUNNER_DIR)}")
        except Exception as e:
            print(f"⚠️ 处理文件失败: {file_path} - {e}")
    return fixed_count

def fix_protocol_implementation_types(swift_files: List[Path], class_mapping: Dict[str, str]) -> int:
    print("🔄 正在修复协议实现中的类型引用...")
    fixed_count = 0

    for file_path in swift_files:
        try:
            content = file_path.read_text(encoding='utf-8')
            original_content = content
            sorted_classes = sorted(class_mapping.keys(), key=len, reverse=True)
            for old_name in sorted_classes:
                new_name = class_mapping[old_name]
                if old_name in IGNORE_CLASSES:
                    continue

                patterns =[
                    (rf'\(_ vc: {re.escape(old_name)}\)', f'(_ vc: {new_name})'),
                    (rf'\(vc: {re.escape(old_name)}\)', f'(vc: {new_name})'),
                    (rf': {re.escape(old_name)}\)', f': {new_name})'),
                    (rf'-> {re.escape(old_name)}\?', f'-> {new_name}?'),
                    (rf'-> {re.escape(old_name)}', f'-> {new_name}'),
                    (rf': {re.escape(old_name)}\?', f': {new_name}?'),
                    (rf': {re.escape(old_name)}', f': {new_name}'),
                ]
                for pattern, replacement in patterns:
                    content = re.sub(pattern, replacement, content)

            if content != original_content:
                file_path.write_text(content, encoding='utf-8')
                fixed_count += 1
        except Exception as e:
            pass
    return fixed_count

def fix_global_constants(swift_files: List[Path]) -> int:
    print("🔄 正在修复全局常量...")
    constant_fixes = {
        f'{CLASS_PREFIX}SkinChanged': 'SkinChanged',
        f'{CLASS_PREFIX}PushNoticationHandlerName': 'PushNoticationHandlerName',
        f'{CLASS_PREFIX}ThemeUpdateNotification': 'ThemeUpdateNotification',
    }
    fixed_count = 0
    for file_path in swift_files:
        try:
            content = file_path.read_text(encoding='utf-8')
            original_content = content
            for old_name, new_name in sorted(constant_fixes.items(), key=lambda x: len(x[0]), reverse=True):
                pattern = r'\b' + re.escape(old_name) + r'\b'
                content = re.sub(pattern, new_name, content)
            if content != original_content:
                file_path.write_text(content, encoding='utf-8')
                fixed_count += 1
        except Exception as e:
            pass
    return fixed_count

def fix_swift_basic_types(swift_files: List[Path]) -> int:
    print("🔄 正在修复 Swift 基础类型...")
    type_fixes = {
        f'{CLASS_PREFIX}Int': 'Int',
        f'{CLASS_PREFIX}String': 'String',
        f'{CLASS_PREFIX}Bool': 'Bool',
        f'{CLASS_PREFIX}Double': 'Double',
        f'{CLASS_PREFIX}Float': 'Float',
        f'{CLASS_PREFIX}Character': 'Character',
        f'{CLASS_PREFIX}Data': 'Data',
        f'{CLASS_PREFIX}Array': 'Array',
        f'{CLASS_PREFIX}Dictionary': 'Dictionary',
        f'{CLASS_PREFIX}Set': 'Set',
        f'{CLASS_PREFIX}Optional': 'Optional',
        f'{CLASS_PREFIX}Range': 'Range',
        f'{CLASS_PREFIX}ClosedRange': 'ClosedRange',
        f'{CLASS_PREFIX}Any': 'Any',
        f'{CLASS_PREFIX}AnyObject': 'AnyObject',
        f'{CLASS_PREFIX}AnyClass': 'AnyClass',
        f'{CLASS_PREFIX}AnyHashable': 'AnyHashable',
        f'{CLASS_PREFIX}Error': 'Error',
        f'{CLASS_PREFIX}Codable': 'Codable',
        f'{CLASS_PREFIX}Encodable': 'Encodable',
        f'{CLASS_PREFIX}Decodable': 'Decodable',
        f'{CLASS_PREFIX}Equatable': 'Equatable',
        f'{CLASS_PREFIX}Comparable': 'Comparable',
        f'{CLASS_PREFIX}Hashable': 'Hashable',
        f'{CLASS_PREFIX}Identifiable': 'Identifiable',
        f'{CLASS_PREFIX}Void': 'Void',
        f'{CLASS_PREFIX}Never': 'Never',
        f'{CLASS_PREFIX}Result': 'Result',
        # --- 下面是新增的修复兜底 ---
        f'{CLASS_PREFIX}URL': 'URL',
        f'{CLASS_PREFIX}Date': 'Date',
        f'{CLASS_PREFIX}CGFloat': 'CGFloat',
        f'{CLASS_PREFIX}Task': 'Task',
        f'{CLASS_PREFIX}Swift': 'Swift',
    }
    fixed_count = 0
    for file_path in swift_files:
        try:
            content = file_path.read_text(encoding='utf-8')
            original_content = content
            for old_type, new_type in sorted(type_fixes.items(), key=lambda x: len(x[0]), reverse=True):
                pattern = r'\b' + re.escape(old_type) + r'\b'
                content = re.sub(pattern, new_type, content)
            if content != original_content:
                file_path.write_text(content, encoding='utf-8')
                fixed_count += 1
        except Exception as e:
            pass
    return fixed_count

def save_mapping(folder_mapping: Dict[str, str], class_mapping: Dict[str, str], file_mapping: Dict[str, str]):
    mapping_data = {
        'folder_mapping': folder_mapping,
        'class_mapping': class_mapping,
        'file_mapping': file_mapping,
        'folder_prefix': FOLDER_PREFIX,
        'class_prefix': CLASS_PREFIX,
    }
    try:
        with open(MAPPING_FILE, 'w', encoding='utf-8') as f:
            json.dump(mapping_data, f, indent=2, ensure_ascii=False)
        print(f"✅ 混淆映射已保存到: {MAPPING_FILE}")
    except Exception as e:
        print(f"⚠️ 保存映射失败: {e}")

def main():
    print("\n" + "="*60)
    print("   🚀 iOS 跨项目混淆脚本 (MSX 定制版)")
    print("="*60 + "\n")

    print(f"📁 Flutter 项目根目录: {PROJECT_ROOT}")
    print(f"📁 当前脚本路径: {SCRIPT_DIR}")
    print(f"🎯 目标混淆路径: {RUNNER_DIR}")
    print(f"🛠️  目标工程文件: {XCODE_PROJECT_FILE}\n")

    if not (PROJECT_ROOT / "pubspec.yaml").exists():
        print(f"❌ 错误: 未找到 Flutter 项目根目录 (缺少 pubspec.yaml): {PROJECT_ROOT}")
        sys.exit(1)

    if not RUNNER_DIR.exists():
        print(f"❌ 错误: 目标混淆目录不存在: {RUNNER_DIR}")
        print("   请确认 iOS 工程位于 flutter_jc/ios/MSX")
        sys.exit(1)

    if not XCODE_PROJECT_FILE.exists():
        print(f"❌ 错误: project.pbxproj 不存在: {XCODE_PROJECT_FILE}")
        sys.exit(1)

    print("⚠️  警告: 此操作将直接修改 flutter_jc/ios 目录下的代码和工程文件！")
    response = input("是否继续执行混淆? (yes/no): ").strip().lower()
    if response not in ['yes', 'y']:
        print("已取消操作")
        return

    swift_files = find_swift_files(RUNNER_DIR)

    class_mapping = {}
    if RENAME_CLASSES:
        class_mapping = scan_all_classes(swift_files)

    if RENAME_CLASSES and class_mapping:
        for file_path in swift_files:
            replace_class_names_in_file(file_path, class_mapping)

    file_mapping = {}
    if RENAME_CLASSES:
        for file_path in swift_files:
            old_path, new_path = rename_swift_file(file_path, class_mapping)
            if old_path != new_path:
                file_mapping[str(old_path.relative_to(RUNNER_DIR))] = str(new_path.relative_to(RUNNER_DIR))

    folder_mapping = {}
    if RENAME_FOLDERS:
        folder_mapping = process_folders(RUNNER_DIR)

    if folder_mapping or file_mapping:
        update_pbxproj_file_paths(XCODE_PROJECT_FILE, folder_mapping, file_mapping)

    if class_mapping:
        update_pbxproj_class_names(XCODE_PROJECT_FILE, class_mapping)
        fix_ignored_files_class_references(class_mapping)

        swift_files_after_rename = find_swift_files(RUNNER_DIR)
        fix_protocol_implementation_types(swift_files_after_rename, class_mapping)
        fix_global_constants(swift_files_after_rename)
        fix_swift_basic_types(swift_files_after_rename)

    save_mapping(folder_mapping, class_mapping, file_mapping)

    print("\n" + "="*60)
    print("✅ 混淆成功完成！")
    print("="*60)
    print("\n💡 温馨提示:")
    print("1. 请用 Xcode 打开 ios/MSX.xcworkspace")
    print("2. 必须执行一次 Clean Build Folder (快捷键: Shift + Cmd + K)")
    print("3. 如果编译报错，检查是否有未被加入黑名单的第三方库文件被混淆\n")

if __name__ == '__main__':
    main()
