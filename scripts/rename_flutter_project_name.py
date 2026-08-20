#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
标准化重命名 Flutter 工程/包名/各平台 Pigeon channel 前缀。

目标（把旧名 OLD_NAME 统一替换为 NEW_NAME）：
- Flutter 包名：pubspec.yaml 的 `name:`
- Flutter module 标识：pubspec.yaml 的 module.androidPackage / module.iosBundleIdentifier（可选，默认开启）
- Dart 导入前缀：package:OLD_NAME/ -> package:NEW_NAME/
- Pigeon channel 前缀：dev.flutter.pigeon.OLD_NAME -> dev.flutter.pigeon.NEW_NAME（Flutter / iOS Host / Android Host）
- 文档与脚本提示：README.md、tools/run_config_dart.sh、.gitignore 等
- 清理 iOS 生成文件：ios/Flutter/Generated.xcconfig、ios/Flutter/flutter_export_environment.sh

用法：
  ./scripts/rename_flutter_project_name.py --old mxcm --new msx --no-update-module-identifiers
  ./scripts/rename_flutter_project_name.py --old msx --new msx --no-update-module-identifiers

建议在仓库根目录（含 pubspec.yaml）执行。
"""

from __future__ import annotations

import argparse
import os
import re
import sys
from pathlib import Path


TEXT_EXTS = {
    ".dart",
    ".yaml",
    ".yml",
    ".md",
    ".sh",
    ".txt",
    ".kt",
    ".java",
    ".swift",
    ".m",
    ".mm",
    ".h",
    ".xml",
    ".gradle",
    ".plist",
    ".pbxproj",
    ".xcconfig",
}

SKIP_DIR_PARTS = {
    ".git",
    ".dart_tool",
    "build",
    ".ios",
    ".android",
    ".idea",
}


def eprint(*args: object) -> None:
    print(*args, file=sys.stderr)


def read_text(path: Path) -> str | None:
    try:
        return path.read_text(encoding="utf-8")
    except Exception:
        return None


def write_text(path: Path, content: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(content, encoding="utf-8")


def replace_in_file(path: Path, replacements: list[tuple[str, str]]) -> bool:
    s = read_text(path)
    if s is None:
        return False
    s2 = s
    for old, new in replacements:
        s2 = s2.replace(old, new)
    if s2 == s:
        return False
    write_text(path, s2)
    return True


def replace_regex_in_file(path: Path, pattern: str, repl: str) -> bool:
    s = read_text(path)
    if s is None:
        return False
    s2, n = re.subn(pattern, repl, s, flags=re.MULTILINE)
    if n == 0:
        return False
    write_text(path, s2)
    return True


def scan_count(root: Path, needle: str) -> int:
    count = 0
    for p in root.rglob("*"):
        if not p.is_file():
            continue
        parts = set(p.parts)
        if parts & SKIP_DIR_PARTS:
            continue
        if p.name.startswith(".") and p.name not in {".gitignore"}:
            continue
        if p.suffix not in TEXT_EXTS:
            continue
        s = read_text(p)
        if s is None:
            continue
        count += s.count(needle)
    return count


def iter_text_files(root: Path) -> list[Path]:
    files: list[Path] = []
    for p in root.rglob("*"):
        if not p.is_file():
            continue
        # 跳过常见产物/缓存
        parts = set(p.parts)
        if parts & SKIP_DIR_PARTS:
            continue
        if p.suffix not in TEXT_EXTS:
            continue
        files.append(p)
    return files


def update_pubspec(pubspec: Path, old_name: str, new_name: str, update_module_identifiers: bool) -> list[str]:
    changed: list[str] = []
    if not pubspec.exists():
        raise SystemExit(f"找不到 {pubspec}，请在包含 pubspec.yaml 的目录执行。")

    # 1) name: xxx
    if replace_regex_in_file(pubspec, r"^name:\s*%s\s*$" % re.escape(old_name), f"name: {new_name}"):
        changed.append(str(pubspec))

    # 2) module identifiers（可选）
    if update_module_identifiers:
        if replace_in_file(pubspec, [(f"androidPackage: com.app.{old_name}", f"androidPackage: com.app.{new_name}")]):
            if str(pubspec) not in changed:
                changed.append(str(pubspec))
        if replace_in_file(pubspec, [(f"iosBundleIdentifier: com.app.{old_name}", f"iosBundleIdentifier: com.app.{new_name}")]):
            if str(pubspec) not in changed:
                changed.append(str(pubspec))

    return changed


def main() -> int:
    parser = argparse.ArgumentParser()
    parser.add_argument("--old", default="flutter_jc", help="旧名字（默认 flutter_jc）")
    parser.add_argument("--new", required=True, help="新名字，例如 msx")
    parser.add_argument(
        "--no-update-module-identifiers",
        action="store_true",
        help="不修改 pubspec.yaml module 的 androidPackage/iosBundleIdentifier（更保守）",
    )
    parser.add_argument(
        "--repo-root",
        default=".",
        help="Flutter 工程根目录（默认当前目录，需包含 pubspec.yaml）",
    )
    args = parser.parse_args()

    old_name = args.old.strip()
    new_name = args.new.strip()
    if not old_name or not new_name:
        raise SystemExit("old/new 不能为空")
    if old_name == new_name:
        eprint("old 与 new 相同，无需处理。")
        return 0

    repo_root = Path(args.repo_root).resolve()
    pubspec = repo_root / "pubspec.yaml"

    # sibling host projects
    siblings_root = repo_root.parent
    ios_jc = siblings_root / "ios_jc"
    android_jc = siblings_root / "android_jc"

    update_module_identifiers = not args.no_update_module_identifiers

    before_count = scan_count(repo_root, old_name)
    before_pigeon = scan_count(repo_root, f"dev.flutter.pigeon.{old_name}")
    before_pkg_import = scan_count(repo_root, f"package:{old_name}/")

    print(f"[scan] repo_root={repo_root}")
    print(f"[scan] '{old_name}' occurrences (rough): {before_count}")
    print(f"[scan] 'package:{old_name}/' occurrences (rough): {before_pkg_import}")
    print(f"[scan] 'dev.flutter.pigeon.{old_name}' occurrences (rough): {before_pigeon}")

    changed_files: set[str] = set()

    # A) pubspec
    for f in update_pubspec(pubspec, old_name, new_name, update_module_identifiers):
        changed_files.add(f)

    # B) Dart import prefix + generic text replacements in repo root
    # - 只做“精确前缀替换”，避免误伤其它字符串
    for p in iter_text_files(repo_root):
        # Dart import 前缀
        replaced = False
        if p.suffix == ".dart":
            if replace_in_file(p, [(f"package:{old_name}/", f"package:{new_name}/")]):
                replaced = True
        # Pigeon channel 前缀（所有文本文件都可能出现：Dart/Kotlin/Swift 等）
        if replace_in_file(p, [(f"dev.flutter.pigeon.{old_name}", f"dev.flutter.pigeon.{new_name}")]):
            replaced = True
        # README / .gitignore / 脚本提示里常见的直接文案（保守：只替换明确 token）
        if p.name in {"README.md", ".gitignore"} or str(p).endswith("tools/run_config_dart.sh"):
            if replace_in_file(p, [(old_name, new_name)]):
                replaced = True
        if replaced:
            changed_files.add(str(p))

    # C) 删除 iOS 生成文件（它们经常带旧绝对路径/不应进 git）
    for gen in [
        repo_root / "ios" / "Flutter" / "Generated.xcconfig",
        repo_root / "ios" / "Flutter" / "flutter_export_environment.sh",
    ]:
        if gen.exists():
            try:
                gen.unlink()
                print(f"[delete] {gen}")
            except Exception as ex:
                eprint(f"[warn] 删除失败: {gen}: {ex}")

    # D) sibling host projects: ios_jc / android_jc（只改 pigeon prefix）
    for host_root in [ios_jc, android_jc]:
        if not host_root.exists():
            continue
        for p in iter_text_files(host_root):
            if replace_in_file(p, [(f"dev.flutter.pigeon.{old_name}", f"dev.flutter.pigeon.{new_name}")]):
                changed_files.add(str(p))

    after_repo_pigeon = scan_count(repo_root, f"dev.flutter.pigeon.{old_name}")
    after_repo_pkg = scan_count(repo_root, f"package:{old_name}/")
    after_repo_old = scan_count(repo_root, old_name)
    after_ios_pigeon = scan_count(ios_jc, f"dev.flutter.pigeon.{old_name}") if ios_jc.exists() else 0
    after_android_pigeon = scan_count(android_jc, f"dev.flutter.pigeon.{old_name}") if android_jc.exists() else 0

    print(f"[done] changed_files={len(changed_files)}")
    print(f"[verify] repo old-name '{old_name}' occurrences (rough): {after_repo_old}")
    print(f"[verify] repo 'package:{old_name}/' occurrences (rough): {after_repo_pkg}")
    print(f"[verify] repo 'dev.flutter.pigeon.{old_name}' occurrences (rough): {after_repo_pigeon}")
    if ios_jc.exists():
        print(f"[verify] ios_jc 'dev.flutter.pigeon.{old_name}' occurrences (rough): {after_ios_pigeon}")
    if android_jc.exists():
        print(f"[verify] android_jc 'dev.flutter.pigeon.{old_name}' occurrences (rough): {after_android_pigeon}")

    if after_repo_pkg != 0 or after_repo_pigeon != 0 or after_ios_pigeon != 0 or after_android_pigeon != 0:
        eprint("[warn] 仍存在旧前缀命中，请手动复核输出并按需扩展脚本规则。")
        return 2

    return 0


if __name__ == "__main__":
    raise SystemExit(main())

