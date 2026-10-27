#!/usr/bin/env bash

# MSX Flutter 工程开发环境与 Husky 一次性初始化脚本。
#
# 用法：
#   bash tools/setup_husky.sh
#   MSX_SETUP_PLATFORM=ios bash tools/setup_husky.sh
#   MSX_SETUP_PLATFORM=android bash tools/setup_husky.sh
#   MSX_SETUP_PLATFORM=all bash tools/setup_husky.sh
#
# npm install 会通过 package.json 的 prepare 脚本自动调用本文件的 --prepare 模式。

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

MARKER_FILE="$ROOT_DIR/.dart_tool/.msx_dev_env_initialized"
PLATFORM="${MSX_SETUP_PLATFORM:-auto}"
PREPARE_ONLY=false

if [[ "${1:-}" == "--prepare" ]]; then
  PREPARE_ONLY=true
fi

log() {
  printf '[MSX setup] %s\n' "$*"
}

warn() {
  printf '[MSX setup][WARN] %s\n' "$*" >&2
}

fail() {
  printf '[MSX setup][ERROR] %s\n' "$*" >&2
  exit 1
}

has_command() {
  command -v "$1" >/dev/null 2>&1
}

require_command() {
  has_command "$1" || fail "缺少命令：$1，请先安装并加入 PATH"
}

platforms_to_setup() {
  case "$PLATFORM" in
    auto)
      if [[ "$(uname -s)" == "Darwin" ]]; then
        printf 'ios android\n'
      else
        printf 'android\n'
      fi
      ;;
    ios|android|all)
      [[ "$PLATFORM" == "all" ]] && printf 'ios android\n' || printf '%s\n' "$PLATFORM"
      ;;
    *)
      fail "MSX_SETUP_PLATFORM 只能是 auto、ios、android 或 all"
      ;;
  esac
}

ensure_package_json() {
  if [[ ! -f package.json ]]; then
    require_command npm
    log '未发现 package.json，创建 npm 配置'
    npm init -y >/dev/null
  fi
}

ensure_husky() {
  require_command node
  require_command npm
  ensure_package_json

  if [[ ! -d node_modules/husky ]]; then
    log '本地未安装 Husky，开始安装'
    npm install --save-dev husky
  else
    log 'Husky 已安装，跳过安装'
  fi

  npm pkg set scripts.prepare='bash tools/setup_husky.sh --prepare' >/dev/null
  mkdir -p .husky
}

ensure_pre_commit() {
  local hook_file="$ROOT_DIR/.husky/pre-commit"

  if [[ ! -f "$hook_file" ]] || grep -q '^npm test$' "$hook_file"; then
    log '生成 .husky/pre-commit'
    cat > "$hook_file" <<'HOOK'
#!/usr/bin/env sh

set -e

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

files=$(git diff --cached --name-only --diff-filter=ACMR -- '*.dart' || true)
if [ -n "$files" ]; then
  echo "[Husky] 仅格式化本次新增的 Dart 文件"
  while IFS= read -r file; do
    case "$file" in
      *.g.dart|*.freezed.dart) continue ;;
    esac
    if ! git cat-file -e "HEAD:$file" 2>/dev/null; then
      fvm dart format "$file"
      git add -- "$file"
    fi
  done <<EOF
$files
EOF

  echo "[Husky] 仅分析本次暂存的 Dart 文件"
  analysis_log="$(mktemp)"
  analysis_status=0
  fvm dart analyze $files >"$analysis_log" 2>&1 || analysis_status=$?
  cat "$analysis_log"

  if grep -Eq '(^|[[:space:]])error[[:space:]]•' "$analysis_log"; then
    rm -f "$analysis_log"
    echo "[Husky] 暂存文件存在 Dart error，阻止提交"
    exit 1
  fi

  if [ "$analysis_status" -ne 0 ] && ! grep -Eq '(^|[[:space:]])(warning|info)[[:space:]]•' "$analysis_log"; then
    rm -f "$analysis_log"
    echo "[Husky] Dart analyze 执行异常，阻止提交"
    exit "$analysis_status"
  fi

  rm -f "$analysis_log"
  echo "[Husky] warning/info 放行"
fi
HOOK
  fi

  chmod +x "$hook_file"
}

ensure_flutter() {
  require_command fvm
  fvm flutter --version >/dev/null
  log '执行 Flutter 依赖同步'
  fvm flutter pub get
}

setup_ios() {
  [[ "$(uname -s)" == "Darwin" ]] || fail 'iOS 初始化只能在 macOS 执行'
  require_command xcodebuild
  require_command pod

  log '检查 iOS Flutter 缓存'
  fvm flutter precache --ios
  log '安装 iOS Pods'
  bash "$ROOT_DIR/tools/install_ios_pods.sh"
}

setup_android() {
  require_command java
  [[ -x android/gradlew ]] || fail '缺少 android/gradlew'

  local java_major
  java_major="$(java -version 2>&1 | sed -n 's/.*version "\([0-9][0-9]*\).*/\1/p' | head -1)"
  [[ "$java_major" == "17" ]] || fail "Android 构建需要 JDK 17，当前检测到 Java ${java_major:-unknown}"

  if [[ -z "${GITHUB_USER:-}" || -z "${GITHUB_TOKEN:-}" ]]; then
    warn '未设置 GITHUB_USER/GITHUB_TOKEN，wallet-core GitHub Packages 依赖可能返回 401'
  fi

  log '检查 Android NDK 和 Gradle 配置'
  (cd android && ./gradlew :app:printNdkVersion)
}

run_platform_setup() {
  local platform
  while read -r platform; do
    [[ -z "$platform" ]] && continue
    case "$platform" in
      ios) setup_ios ;;
      android) setup_android ;;
    esac
  done < <(platforms_to_setup)
}

run_once() {
  [[ -f "$MARKER_FILE" ]] && return 0

  log '开始执行首次开发环境检查与初始化'
  ensure_flutter
  run_platform_setup

  mkdir -p "$(dirname "$MARKER_FILE")"
  {
    printf 'flutter_version='; fvm flutter --version | head -1
    printf 'platform=%s\n' "$PLATFORM"
    printf 'initialized_at=%s\n' "$(date '+%Y-%m-%dT%H:%M:%S%z')"
  } > "$MARKER_FILE"
  log '首次开发环境初始化完成'
}

ensure_husky
ensure_pre_commit
bash "$ROOT_DIR/tools/setup_git_commit.sh"

if [[ "$PREPARE_ONLY" == true ]]; then
  run_once
else
  run_once
fi

log 'Husky 配置完成'
