#!/bin/sh
set -eu

tool_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
project_dir=$(CDPATH= cd -- "$tool_dir/.." && pwd)

# 日常运行时只在提交模板或 Hook 缺失时补配；配置已就绪会快速退出。
if ! bash "$project_dir/tools/setup_git_commit.sh"; then
  printf '[flutter-run][WARN] Git 提交规范未能自动配置；可在依赖安装后执行 bash tools/setup_git_commit.sh\n' >&2
fi

"$tool_dir/ensure_l10n_generated.sh"

# 日常运行只传入本地展示序号；原生构建号和打包产物信息由打包入口更新。
display_build_sequence=$(MSX_BUILD_SEQUENCE_FILE="$project_dir/.dart_tool/msx_debug_build_sequence" \
  ruby "$project_dir/scripts/next_local_build_sequence.rb")
if [ -n "${FLUTTER_BIN:-}" ]; then
  exec "$FLUTTER_BIN" run "$@" \
    --dart-define=MSX_LOCAL_BUILD_SEQUENCE="$display_build_sequence"
fi

exec fvm flutter run "$@" \
  --dart-define=MSX_LOCAL_BUILD_SEQUENCE="$display_build_sequence"
