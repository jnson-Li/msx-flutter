#!/usr/bin/env bash

# Install only a repository-local Git commit message template.
# Usage: bash setup_team_commit_template.sh [numeric-task-id]

set -Eeuo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
TEMPLATE_SOURCE="$SCRIPT_DIR/team_commit_template.gitmessage"
TASK_ID="${1:-000000}"

if [[ ! "$TASK_ID" =~ ^[0-9]+$ ]]; then
  printf '[Git template][ERROR] Meegle 任务 ID 必须为数字\n' >&2
  exit 2
fi

if [[ $# -gt 1 ]]; then
  printf '用法：bash %s [数字任务ID]\n' "$0" >&2
  exit 2
fi

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf '[Git template][ERROR] 请在目标 Git 仓库中运行此脚本\n' >&2
  exit 1
fi

if [[ ! -f "$TEMPLATE_SOURCE" ]]; then
  printf '[Git template][ERROR] 找不到模板文件：%s\n' "$TEMPLATE_SOURCE" >&2
  exit 1
fi

GIT_DIR="$(git rev-parse --absolute-git-dir)"
TEMPLATE_DEST="$GIT_DIR/team-commit-template"
mkdir -p "$(dirname "$TEMPLATE_DEST")"
sed "s/^\\[MSX-000000\\]/[MSX-$TASK_ID]/" "$TEMPLATE_SOURCE" > "$TEMPLATE_DEST"
git config --local commit.template "$TEMPLATE_DEST"

printf '[Git template] 已为当前仓库配置提交模板，任务 ID：%s\n' "$TASK_ID"
