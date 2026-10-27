#!/usr/bin/env bash
set -euo pipefail

# CI 专用：先按锁文件安装，仅缺失 Spec / 源过期时更新索引后重试一次。
# GitLab 使用 Bundler；Jenkins 使用它原有的系统 CocoaPods，保持各入口的 Ruby 环境。
pod_command=(bundle exec pod)
if [[ "${1:-}" == "--system-pod" ]]; then
    pod_command=(pod)
elif [[ "$#" -gt 0 ]]; then
    echo "Unsupported CocoaPods mode" >&2
    exit 2
fi

install_log="$(mktemp "${TMPDIR:-/tmp}/msx-ci-pods.XXXXXX")"
trap 'rm -f "$install_log"' EXIT

install_pods() {
    "${pod_command[@]}" install --project-directory=ios 2>&1 | tee "$install_log"
    local results=("${PIPESTATUS[@]}")
    if [[ "${results[1]}" -ne 0 ]]; then return "${results[1]}"; fi
    return "${results[0]}"
}

if install_pods; then
    exit 0
else
    install_status=$?
fi

# 31 是 CocoaPods 的 Spec not found 状态；部分解析错误返回 1，需检查明确的诊断。
# 不使用笼统的版本冲突或下载失败作为更新依据，避免签名、网络等错误触发源刷新。
if [[ "$install_status" -eq 31 ]] || grep -Eiq \
    'Spec not found|None of your spec sources contain a spec satisfying|Unable to find a specification for|spec repos(itories)? (are|is) (too )?out.of.date|specs repository is too out.of.date' \
    "$install_log"; then
    echo "========== 缺少 Pod Spec 或源过期，执行 pod repo update =========="
    "${pod_command[@]}" repo update
    echo "========== 更新完成，重新安装 Pods（仅重试一次） =========="
    if install_pods; then
        exit 0
    else
        exit $?
    fi
fi

echo "Pod install failed without a missing Spec / outdated source diagnostic; skip repo update" >&2
exit "$install_status"
