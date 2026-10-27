#!/usr/bin/env python3
"""Reject duplicate JSON object keys in staged ARB files."""

from __future__ import annotations

import json
import subprocess
import sys
from pathlib import PurePosixPath
from typing import Any


def staged_arb_files() -> list[str]:
    result = subprocess.run(
        ["git", "diff", "--cached", "--name-only", "--diff-filter=ACMR", "--", "*.arb"],
        check=True,
        capture_output=True,
        text=True,
    )
    return [name for name in result.stdout.splitlines() if PurePosixPath(name).suffix == ".arb"]


def parse_arb(path: str) -> list[str]:
    content = subprocess.run(
        ["git", "show", f":{path}"], check=True, capture_output=True, text=True
    ).stdout
    duplicates: list[str] = []

    def object_pairs(pairs: list[tuple[str, Any]]) -> dict[str, Any]:
        keys: set[str] = set()
        for key, _ in pairs:
            if key in keys:
                duplicates.append(repr(key))
            keys.add(key)
        return dict(pairs)

    # ARB is JSON; object_pairs_hook checks every object, including nested metadata.
    json.loads(content, object_pairs_hook=object_pairs)
    return duplicates


def main() -> int:
    try:
        files = staged_arb_files()
        failed = False
        for path in files:
            try:
                duplicates = parse_arb(path)
            except (json.JSONDecodeError, UnicodeDecodeError) as error:
                print(f"[ARB] {path}: 无效 JSON：{error}", file=sys.stderr)
                failed = True
                continue
            except subprocess.CalledProcessError as error:
                print(f"[ARB] 无法读取暂存文件 {path}: {error}", file=sys.stderr)
                return 2
            for duplicate in duplicates:
                print(f"[ARB] {path}: 重复对象键 {duplicate}", file=sys.stderr)
                failed = True
        if failed:
            print("[ARB] 检查失败，已阻止提交。", file=sys.stderr)
            return 1
        if files:
            print(f"[ARB] 检查通过：{len(files)} 个暂存 ARB 文件。")
        return 0
    except subprocess.CalledProcessError as error:
        print(f"[ARB] 无法读取暂存 ARB 文件列表: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    raise SystemExit(main())
