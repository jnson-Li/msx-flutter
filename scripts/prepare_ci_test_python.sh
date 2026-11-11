#!/usr/bin/env bash
# 单测与离线解密使用相同的 Python 依赖；只在准备阶段安装，不在测试中联网。
msx_prepare_diagnostic_python() {
  local project_root runtime_root selected
  project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)" || return 1
  if [ -n "${MSX_DIAGNOSTIC_PYTHON:-}" ]; then
    selected="$MSX_DIAGNOSTIC_PYTHON"
  else
    runtime_root="$project_root/.dart_tool/msx-diagnostic-python"
    python3 -m venv "$runtime_root" || return 1
    selected="$runtime_root/bin/python3"
    "$selected" -m pip install --disable-pip-version-check \
      -r "$project_root/scripts/diagnostic_python_requirements.txt" || return 1
  fi
  # 显式指定解释器时同样严格校验，缺依赖明确失败，不跳过解密测试。
  "$selected" -I -c 'from cryptography.hazmat.primitives.ciphers.aead import AESGCM' || return 1
  export MSX_DIAGNOSTIC_PYTHON="$selected"
}

msx_prepare_diagnostic_python
