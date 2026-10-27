#!/usr/bin/env bash

# 为当前仓库启用团队提交模板和 commit-msg 检查。
# 每位团队成员首次拉取后执行一次：bash tools/setup_git_commit.sh

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
TEMPLATE_PATH="$ROOT_DIR/.gitmessage"

if ! git rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  printf '[Git setup][ERROR] 当前目录不属于 Git 仓库\n' >&2
  exit 1
fi

# SourceTree keeps a repository-local draft that can outlive Git's commit.template setting.
SOURCETREE_CONFIG_PATH="$(git rev-parse --git-path sourcetreeconfig)"
python3 "$ROOT_DIR/scripts/refresh_sourcetree_commit_template.py" \
  "$SOURCETREE_CONFIG_PATH" "$TEMPLATE_PATH"

if [[ "$(git config --local --get core.hooksPath || true)" == ".husky/_" \
  && "$(git config --local --get commit.template || true)" == "$TEMPLATE_PATH" \
  && "$(git config --local --get commit.cleanup || true)" == "scissors" \
  && -f .husky/_/commit-msg \
  && -f .husky/commit-msg ]]; then
  printf '[Git setup] 提交模板和检查已启用，跳过配置\n'
  exit 0
fi

if [[ ! -x node_modules/.bin/husky ]]; then
  printf '[Git setup][ERROR] Husky 尚未安装，请先执行 npm install\n' >&2
  exit 1
fi

# Husky v9 generates its Git hook dispatcher locally; it is intentionally not committed.
if [[ ! -f .husky/_/commit-msg ]]; then
  node_modules/.bin/husky
fi

[[ -f .husky/_/commit-msg ]] || {
  printf '[Git setup][ERROR] Husky 未生成 commit-msg dispatcher，请检查安装结果\n' >&2
  exit 1
}

git config --local core.hooksPath .husky/_
git config --local commit.template "$TEMPLATE_PATH"
git config --local commit.cleanup scissors

printf '[Git setup] 已启用仓库提交模板：%s\n' "$TEMPLATE_PATH"
printf '[Git setup] 已启用 scissors 清理，模板说明会在提交时自动移除\n'
printf '[Git setup] 已启用提交信息检查：.husky/commit-msg\n'
printf '[Git setup] 后续提交会自动检查格式；提交模板可通过 git commit（不带 -m）打开\n'
