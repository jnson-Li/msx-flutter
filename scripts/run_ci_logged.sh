#!/usr/bin/env bash

# 执行 CI 命令，同时保留完整输出供失败任务 artifact 下载。
# 用法：bash scripts/run_ci_logged.sh ci-failure-logs/fastlane.log <command> [args...]

set -u

log_file="${1:-}"
shift || true

if [[ -z "$log_file" || "$#" -eq 0 ]]; then
  echo '用法：run_ci_logged.sh <log-file> <command> [args...]' >&2
  exit 2
fi

mkdir -p "$(dirname "$log_file")"
set -o pipefail
"$@" 2>&1 | tee "$log_file"
status=${PIPESTATUS[0]}
exit "$status"
