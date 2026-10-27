#!/usr/bin/env python3
"""Overwrite SourceTree's on-disk draft for this repository with the Git template."""

from __future__ import annotations

import os
import sys
import tempfile
from pathlib import Path


NEWLINE_TOKEN = "{{newline}}"


def refresh(config_path: Path, template_path: Path) -> bool:
    """Always replace SourceTree's repository draft with the current Git template."""
    if not template_path.is_file():
        return False

    config_text = config_path.read_text(encoding="utf-8") if config_path.is_file() else ""
    lines = config_text.splitlines()
    template_text = template_path.read_text(encoding="utf-8").rstrip("\n")
    encoded_template = template_text.replace("\n", NEWLINE_TOKEN)
    draft_line = f"draftCommit={encoded_template}"
    draft_found = False

    # SourceTree serializes line breaks as tokens; replace every draft key so stale duplicates cannot win.
    for index, line in enumerate(lines):
        if not line.startswith("draftCommit="):
            continue
        lines[index] = draft_line
        draft_found = True
    if not draft_found:
        lines.append(draft_line)

    # Replace atomically so interruption cannot leave SourceTree's settings truncated.
    file_mode = config_path.stat().st_mode if config_path.exists() else 0o600
    file_descriptor, temporary_name = tempfile.mkstemp(dir=config_path.parent)
    try:
        with os.fdopen(file_descriptor, "w", encoding="utf-8") as temporary_file:
            temporary_file.write("\n".join(lines) + "\n")
        os.chmod(temporary_name, file_mode)
        os.replace(temporary_name, config_path)
    finally:
        if os.path.exists(temporary_name):
            os.unlink(temporary_name)
    print("[Git setup] 已覆盖本仓库 SourceTree 的磁盘提交草稿")
    print("[Git setup] 若 SourceTree 已打开此仓库，请先关闭仓库窗口，再运行脚本并重新打开；打开中的提交框不会自动重载磁盘草稿")
    return True


if __name__ == "__main__":
    if len(sys.argv) != 3:
        raise SystemExit("usage: refresh_sourcetree_commit_template.py <sourcetreeconfig> <template>")
    refresh(Path(sys.argv[1]), Path(sys.argv[2]))
