#!/usr/bin/env bash
set -euo pipefail

# after_script 使用新 shell，不能依赖 script 导出的路径；用 GitLab 内置 ID
# 重建当前任务唯一的文件名，拒绝缺失或非法 ID，避免清理其他任务的钥匙串。
if [[ ! "${CI_PIPELINE_ID:-}" =~ ^[0-9]+$ || ! "${CI_JOB_ID:-}" =~ ^[0-9]+$ ]]; then
  echo "Skip keychain cleanup: missing or invalid CI pipeline/job ID"
  exit 0
fi

# macOS 的 /tmp 指向 /private/tmp；使用同一路径即可删除对应文件。
rm -f -- "/tmp/msx-build-signing-${CI_PIPELINE_ID}-${CI_JOB_ID}.keychain-db"
