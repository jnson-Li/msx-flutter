#!/usr/bin/env python3
# -*- coding: utf-8 -*-

"""
将 Dart/脚本中的 MCM* 标识符改为 MSX*。

规则：
1. MCMMSXFoo → MSXFoo（避免 MCMMSXApp 变成 MSXMSXApp）
2. MCMFoo / MCM_Foo → MSXFoo / MSX_Foo

保护运行时约定字符串（HTTP 头、接口枚举值、本地表名、埋点常量、dart-define）：
- MCMUser-Agent
- MCMTransfer / MCMApproval（仅引号内的 ABI/接口值；ERC20 ABI 会先还原为 Transfer/Approval）
- MCMPlateConfig（本地表名）
- MCMAssets（埋点常量）
- MCMEnv（dart-define 键，脚本结束后再补 MSXEnv 兼容）

不修改：域名、applicationId、WebView JS 通道名。
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]

TEXT_EXTS = {
    ".dart",
    ".kt",
    ".java",
    ".swift",
    ".m",
    ".mm",
    ".h",
    ".json",
    ".yaml",
    ".yml",
    ".md",
    ".sh",
    ".txt",
    ".xml",
    ".gradle",
}

SKIP_DIR_PARTS = {
    ".git",
    ".dart_tool",
    "build",
    ".idea",
    "Pods",
    ".ios",
    ".android",
}

SKIP_FILES = {
    "refactor_report.json",
    "refactor_full_flutter_patch.diff",
}

# 先还原 ERC20 标准事件名，再做 MCM→MSX，避免链上事件对不上
ERC20_FIXES: list[tuple[str, str]] = [
    ('"name":"MCMTransfer"', '"name":"Transfer"'),
    ('"name":"MCMApproval"', '"name":"Approval"'),
    ("self.event('MCMTransfer')", "self.event('Transfer')"),
    ("self.event('MCMApproval')", "self.event('Approval')"),
]

# 只保护引号内的约定字符串，类名本身仍会改成 MSX*
PROTECTED_QUOTED = [
    '"MCMUser-Agent"',
    "'MCMUser-Agent'",
    '"MCMTransfer"',
    "'MCMTransfer'",
    '"MCMApproval"',
    "'MCMApproval'",
    '"MCMPlateConfig"',
    "'MCMPlateConfig'",
    '"MCMAssets"',
    "'MCMAssets'",
    '"MCMEnv"',
    "'MCMEnv'",
]

PLACEHOLDER_FMT = "___MSX_PROTECT_{i}___"

RE_MCMMSX = re.compile(r"\bMCMMSX")
RE_MCM = re.compile(r"\bMCM")


def should_skip(path: Path) -> bool:
    if path.name in SKIP_FILES:
        return True
    if path.suffix.lower() not in TEXT_EXTS:
        return True
    for part in path.parts:
        if part in SKIP_DIR_PARTS:
            return True
    return False


def protect(s: str) -> str:
    out = s
    for i, token in enumerate(PROTECTED_QUOTED):
        if token in out:
            out = out.replace(token, PLACEHOLDER_FMT.format(i=i))
    return out


def unprotect(s: str) -> str:
    out = s
    for i, token in enumerate(PROTECTED_QUOTED):
        out = out.replace(PLACEHOLDER_FMT.format(i=i), token)
    return out


def transform(content: str, path: Path) -> str:
    if path.name == "msx_erc20.contract.dart":
        for old, new in ERC20_FIXES:
            content = content.replace(old, new)

    protected = protect(content)
    replaced = RE_MCMMSX.sub("MSX", protected)
    replaced = RE_MCM.sub("MSX", replaced)
    return unprotect(replaced)


def patch_env_config(path: Path) -> None:
    """枚举改为 MSXEnv 后，同时识别 --dart-define=MSXEnv 与旧的 MCMEnv。"""
    text = path.read_text(encoding="utf-8")
    old = """MSXEnv _getJcEnvFromEnvironment() {
  const String envValue = String.fromEnvironment('MCMEnv', defaultValue: 'prd');
  switch (envValue.toLowerCase()) {
"""
    new = """MSXEnv _getJcEnvFromEnvironment() {
  const String envValue = String.fromEnvironment('MSXEnv', defaultValue: '');
  const String legacyEnvValue = String.fromEnvironment('MCMEnv', defaultValue: 'prd');
  final String resolved = envValue.isNotEmpty ? envValue : legacyEnvValue;
  switch (resolved.toLowerCase()) {
"""
    if old in text:
        path.write_text(text.replace(old, new), encoding="utf-8")
        return
    # 若保护逻辑让 MCMEnv 留在 fromEnvironment，上面的 old 即可命中。
    # 若未命中，尝试已全部变成 MSXEnv 的版本再补兼容。
    already = """MSXEnv _getJcEnvFromEnvironment() {
  const String envValue = String.fromEnvironment('MSXEnv', defaultValue: 'prd');
  switch (envValue.toLowerCase()) {
"""
    if already in text:
        path.write_text(text.replace(already, new), encoding="utf-8")


def main() -> int:
    changed_files = 0
    changed_bytes = 0
    for path in ROOT.rglob("*"):
        if not path.is_file() or should_skip(path):
            continue
        try:
            original = path.read_text(encoding="utf-8")
        except (UnicodeDecodeError, OSError):
            continue
        updated = transform(original, path)
        if updated != original:
            path.write_text(updated, encoding="utf-8")
            changed_files += 1
            changed_bytes += abs(len(updated) - len(original))

    env_path = ROOT / "lib" / "msx_env_config.dart"
    if env_path.exists():
        patch_env_config(env_path)

    print(f"updated {changed_files} files")
    return 0


if __name__ == "__main__":
    sys.exit(main())
