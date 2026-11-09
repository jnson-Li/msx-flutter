#!/usr/bin/env python3
"""Validate a Git commit message against the MSX team convention."""

from __future__ import annotations

import re
import sys
from pathlib import Path


ALLOWED_TYPES = {
    "feat",
    "fix",
    "refactor",
    "perf",
    "docs",
    "test",
    "build",
    "ci",
    "chore",
    "style",
}
HEADER_RE = re.compile(
    r"^\[MSX-(?P<meegle_id>[0-9]+)\](?P<type>[a-z]+)(?:\((?P<scope>[a-z0-9]+(?:-[a-z0-9]+)*)\))?(?P<breaking>!)?: (?P<description>\S.*)$"
)
CHINESE_RE = re.compile(r"[\u3400-\u4dbf\u4e00-\u9fff]")
REFS_RE = re.compile(r"^Refs: 【[^】\r\n]+】(?:[，,] 【[^】\r\n]+】)*$")
BREAKING_RE = re.compile(r"^BREAKING CHANGE: \S.*$")


def validate(message: str) -> list[str]:
    lines = [line.rstrip() for line in message.splitlines()]
    while lines and (not lines[0].strip() or lines[0].startswith("#")):
        lines.pop(0)
    while lines and (not lines[-1].strip() or lines[-1].startswith("#")):
        lines.pop()

    if not lines:
        return ["提交信息不能为空"]

    errors: list[str] = []
    header = lines[0]
    match = HEADER_RE.fullmatch(header)
    if not match:
        return [
            "标题格式错误，应为 [MSX-<数字MeegleID>]<type>(<scope>)!: <中文描述>；scope 和 ! 可省略",
        ]

    commit_type = match.group("type")
    description = match.group("description")
    if commit_type not in ALLOWED_TYPES:
        errors.append(f"type 必须为以下之一：{', '.join(sorted(ALLOWED_TYPES))}")
    if not CHINESE_RE.search(description):
        errors.append("标题描述必须使用中文")
    if description.endswith((".", "。")):
        errors.append("标题描述末尾不能添加句号")
    if len(lines) > 1 and lines[1].strip():
        errors.append("标题与正文之间需要空一行")

    body_lines = [
        line for line in lines[1:]
        if line.strip() and not line.startswith(("#", "Refs:", "BREAKING CHANGE:"))
    ]
    if body_lines and "修改内容：" not in body_lines:
        errors.append("正文必须包含独占一行的「修改内容：」小标题")

    for line in lines[1:]:
        if line.startswith("Refs:") and not REFS_RE.fullmatch(line):
            errors.append("任务关联格式应为 Refs: 【真实任务名称】；多个任务用中文逗号分隔")
        if line.startswith("BREAKING CHANGE:") and not BREAKING_RE.fullmatch(line):
            errors.append("不兼容变更说明格式应为 BREAKING CHANGE: <说明>")
    if match.group("breaking") and not any(
        line.startswith("BREAKING CHANGE:") for line in lines[1:]
    ):
        errors.append("标题包含 ! 时，正文还需提供 BREAKING CHANGE: <说明>")

    return errors


def main() -> int:
    if len(sys.argv) != 2:
        print(f"用法: {Path(sys.argv[0]).name} <commit-message-file>", file=sys.stderr)
        return 2

    message_path = Path(sys.argv[1])
    try:
        message = message_path.read_text(encoding="utf-8")
    except OSError as error:
        print(f"无法读取提交信息文件：{error}", file=sys.stderr)
        return 2

    errors = validate(message)
    if errors:
        print("[commit-msg] 提交信息不符合团队规范：", file=sys.stderr)
        for error in errors:
            print(f"  - {error}", file=sys.stderr)
        print("参考模板：feat(account): 新增子账户查询功能", file=sys.stderr)
        return 1

    header = next(
        (line.rstrip() for line in message.splitlines() if line.strip() and not line.startswith("#")),
        "",
    )
    if len(header) > 72:
        print(f"[commit-msg][WARN] 标题长度为 {len(header)}，规范建议不超过 72 个字符")
    print("[commit-msg] 提交信息格式检查通过")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
