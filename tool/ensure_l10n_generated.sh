#!/bin/sh
set -eu

# 本地运行可通过 DART_BIN 指定已安装的 Dart；CI 和团队环境默认使用项目 FVM。
run_dart() {
  if [ -n "${DART_BIN:-}" ]; then
    "$DART_BIN" "$@"
  elif [ -x ".fvm/flutter_sdk/bin/dart" ]; then
    # 直接使用项目 FVM 链接中的 Dart，避免全局 FVM CLI 与旧 Dart 运行时不兼容。
    .fvm/flutter_sdk/bin/dart "$@"
  else
    echo "未找到项目 Dart SDK 链接 .fvm/flutter_sdk。请先安装兼容的 FVM，再在项目根目录执行：fvm install 3.38.10 && fvm use 3.38.10" >&2
    return 127
  fi
}

# 无论从哪个目录调用，都以项目根目录的本机生成凭据检查产物。
project_root=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)
cd "$project_root"
run_dart run tool/ensure_l10n_generated.dart "$@"
