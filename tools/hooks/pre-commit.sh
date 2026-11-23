#!/usr/bin/env sh

set -e

# 强制使用国内 pub/存储镜像源，避免本机或 IDE 环境未配置 PUB_HOSTED_URL 时
# pub 回退到默认 pub.dev，导致 pubspec.lock 写入 pub.dev 地址被下方检查拦截。
export PUB_HOSTED_URL="${PUB_HOSTED_URL:-https://pub.flutter-io.cn}"
export FLUTTER_STORAGE_BASE_URL="${FLUTTER_STORAGE_BASE_URL:-https://storage.flutter-io.cn}"

# 只检查暂存区的 pubspec.lock，禁止其中出现 pub.dev 地址。
if git cat-file -e :pubspec.lock 2>/dev/null && git show :pubspec.lock | grep -Fq 'https://pub.dev'; then
  echo "[Husky] pubspec.lock 中不能出现 https://pub.dev，必须使用 https://pub.flutter-io.cn，阻止提交"
  exit 1
fi

# 将暂存 ARB 文件中的重复 JSON 对象键视为错误，避免带问题的本地化资源进入仓库。
echo "[Husky] 检查暂存 ARB 文件中的重复对象键"
python3 tool/check_arb_duplicate_keys.py

# 分析前校验本机多语言凭据，仅在输入或产物变化时重新生成；失败即阻止提交。
echo "[Husky] 检查多语言生成文件"
fvm dart run tool/ensure_l10n_generated.dart

# 忽略被 .gitignore 命中的路径，避免对生成目录执行 code 1。
files=$(git diff --cached --name-only --diff-filter=ACMR -- '*.dart' | while IFS= read -r file; do
  if ! git check-ignore --no-index -q -- "$file"; then
    printf '%s\n' "$file"
  fi
done || true)
if [ -n "$files" ]; then
  echo "[Husky] 仅格式化本次新增的 Dart 文件"
  set --
  while IFS= read -r file; do
    # 保留文件名中的空格，每个暂存路径作为一个分析参数。
    set -- "$@" "$file"
    case "$file" in
      *.g.dart|*.freezed.dart) continue ;;
    esac
    if ! git cat-file -e "HEAD:$file" 2>/dev/null; then
      # 新增文件若部分暂存，不能让格式化后的 git add 把未暂存逻辑一起带入提交。
      if ! git diff --quiet -- "$file"; then
        echo "[Husky] 新增 Dart 文件存在未暂存修改，请先整理暂存区：$file"
        exit 1
      fi
      fvm dart format "$file"
      git add -- "$file"
    fi
  done <<EOF
$files
EOF

  echo "[Husky] 仅分析本次暂存的 Dart 文件"
  analysis_log="$(mktemp)"
  analysis_status=0
  # warning/info 仅提示，不阻止提交；真正的 analyzer 执行异常或 error 仍需拦截。
  fvm dart analyze --no-fatal-warnings "$@" >"$analysis_log" 2>&1 || analysis_status=$?
  cat "$analysis_log"

  if [ "$analysis_status" -ne 0 ]; then
    rm -f "$analysis_log"
    echo "[Husky] Dart analyze 存在 error 或执行异常，阻止提交"
    exit "$analysis_status"
  fi

  rm -f "$analysis_log"
  echo "[Husky] warning/info 放行"
fi

# 暂停提交时自动跑单测和覆盖率 15% 门禁；保留实现供后续恢复。
# 覆盖率由定时 CI 的 flutter-coverage 全量采集并打印，不按比例阻止提交或 CI。
# python3 tool/check_new_file_coverage.py

echo "[Husky] pre-commit 检查通过"
