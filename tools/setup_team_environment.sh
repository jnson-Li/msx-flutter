#!/usr/bin/env bash

# MSX Flutter 团队新人环境初始化与标准版本检查脚本。
#
# 检查标准：
# - Flutter 3.38.10（通过 FVM）
# - Dart 3.10.9（通过 FVM）
# - JDK 17
# - Ruby 3.3.x（以 .ruby-version 为准）
# - Bundler 2.6.x（以 Gemfile.lock 的 BUNDLED WITH 为准）
# - fir-cli（通过 Bundler，用于上传 FIR）
# - Node.js >= 18、Git、Android SDK/NDK、macOS Xcode 工具链
# - Husky（node_modules/husky 与 .husky/pre-commit）
#
# 用法：
#   bash tools/setup_team_environment.sh
#   MSX_AUTO_CONFIRM=1 bash tools/setup_team_environment.sh

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"
export PUB_HOSTED_URL="https://pub.flutter-io.cn"
export FLUTTER_STORAGE_BASE_URL="https://storage.flutter-io.cn"

EXPECTED_FLUTTER="3.38.10"
EXPECTED_DART="3.10.9"
EXPECTED_JAVA_MAJOR="17"
EXPECTED_RUBY="$(tr -d '[:space:]' < .ruby-version 2>/dev/null || true)"
EXPECTED_BUNDLER="$(awk '/^BUNDLED WITH$/{getline; gsub(/[[:space:]]/, ""); print; exit}' Gemfile.lock 2>/dev/null || true)"
EXPECTED_COCOAPODS="$(sed -n 's/^    cocoapods (\([^)]*\)).*/\1/p' Gemfile.lock | head -1)"
EXPECTED_FASTLANE="$(sed -n 's/^    fastlane (\([^)]*\)).*/\1/p' Gemfile.lock | head -1)"
EXPECTED_ANDROID_PLATFORM="android-36"
EXPECTED_ANDROID_BUILD_TOOLS="36.1.0"
EXPECTED_ANDROID_NDK="28.2.13676358"
AUTO_CONFIRM="${MSX_AUTO_CONFIRM:-0}"

log() {
  printf '[MSX environment] %s\n' "$*"
}

warn() {
  printf '[MSX environment][WARN] %s\n' "$*" >&2
}

fail() {
  printf '[MSX environment][ERROR] %s\n' "$*" >&2
  exit 1
}

has_command() {
  command -v "$1" >/dev/null 2>&1
}

confirm() {
  local prompt="$1"
  if [[ "$AUTO_CONFIRM" == "1" ]]; then
    return 0
  fi

  if [[ ! -t 0 ]]; then
    fail "$prompt；当前不是交互终端，请人工处理，或设置 MSX_AUTO_CONFIRM=1 后重试"
  fi

  read -r -p "$prompt [y/N] " answer
  [[ "$answer" =~ ^[Yy]$ ]]
}

jdk17_install_hint() {
  if [[ "$(uname -s)" == "Darwin" ]]; then
    cat >&2 <<'提示'
未检测到 JDK 17。推荐安装方式：
1. Android Studio → Settings/Preferences → Build Tools → Gradle → Gradle JDK → Download JDK
2. 选择版本 17、供应商 Eclipse Temurin，完成安装后重新执行本脚本

也可以使用 Homebrew：
  brew install --cask temurin@17

安装后验证：
  /usr/libexec/java_home -V
  export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
  export PATH="$JAVA_HOME/bin:$PATH"
  java -version
提示
  else
    cat >&2 <<'提示'
未检测到 JDK 17。请安装 Eclipse Temurin/OpenJDK 17：
- Ubuntu/Debian：sudo apt install openjdk-17-jdk
- Windows：winget install EclipseAdoptium.Temurin.17.JDK

安装后重新打开终端，设置 JAVA_HOME，并执行 java -version 验证。
提示
  fi
}

version_from_first_line() {
  sed -n '1p' | tr -d '\r'
}

check_basic_tools() {
  local missing=0 command_name
  for command_name in git node npm; do
    if ! has_command "$command_name"; then
      warn "未找到命令：$command_name"
      missing=1
    fi
  done
  [[ "$missing" == "0" ]] || fail '基础工具不完整，请安装 Git 和 Node.js LTS 后重新执行。'

  local node_major
  node_major="$(node --version | sed -n 's/^v\([0-9][0-9]*\).*/\1/p')"
  [[ -n "$node_major" && "$node_major" -ge 18 ]] || fail "Node.js 版本不符合 Husky 要求：当前 ${node_major:-unknown}，要求 >= 18。"
  log "Git、Node.js ${node_major}、npm 检查通过"
}

check_flutter_and_dart() {
  has_command fvm || fail '未找到 FVM。请先安装 FVM，并确保 fvm 已加入 PATH。'

  local flutter_output flutter_version dart_output dart_version
  flutter_output="$(fvm flutter --version 2>&1)" || fail "无法执行 fvm flutter --version：\n${flutter_output}"
  flutter_version="$(printf '%s\n' "$flutter_output" | sed -n 's/^Flutter \([^ ]*\).*/\1/p' | head -1)"
  [[ "$flutter_version" == "$EXPECTED_FLUTTER" ]] || fail "Flutter 版本不符合标准：当前 ${flutter_version:-unknown}，要求 ${EXPECTED_FLUTTER}。请执行：fvm install ${EXPECTED_FLUTTER} && fvm use ${EXPECTED_FLUTTER}"

  dart_output="$(fvm dart --version 2>&1)" || fail "无法执行 fvm dart --version：\n${dart_output}"
  dart_version="$(printf '%s\n' "$dart_output" | sed -n 's/.*Dart SDK version: \([^ ]*\).*/\1/p' | head -1)"
  [[ "$dart_version" == "$EXPECTED_DART" ]] || fail "Dart 版本不符合标准：当前 ${dart_version:-unknown}，要求 ${EXPECTED_DART}。请确认 FVM 使用的是 Flutter ${EXPECTED_FLUTTER}。"

  log "Flutter ${flutter_version} / Dart ${dart_version} 检查通过"
}

check_java() {
  if ! has_command java; then
    jdk17_install_hint
    fail '未找到 Java。安装 JDK 17 后重新执行本脚本。'
  fi

  local java_major java_home_17
  java_major="$(java -version 2>&1 | sed -n 's/.*version "\([0-9][0-9]*\).*/\1/p' | head -1)"

  # macOS 可能默认使用 Android Studio 自带的 JBR 21；如果本机已有 JDK 17，
  # 使用系统 java_home 解析实际安装路径，避免把某台电脑的绝对路径写入仓库。
  if [[ "$java_major" != "$EXPECTED_JAVA_MAJOR" && "$(uname -s)" == "Darwin" ]] && command -v /usr/libexec/java_home >/dev/null 2>&1; then
    java_home_17="$(/usr/libexec/java_home -v 17 2>/dev/null || true)"
    if [[ -n "$java_home_17" && -x "$java_home_17/bin/java" ]]; then
      export JAVA_HOME="$java_home_17"
      export PATH="$JAVA_HOME/bin:$PATH"
      java_major="$(java -version 2>&1 | sed -n 's/.*version "\([0-9][0-9]*\).*/\1/p' | head -1)"
      log "已自动切换当前初始化流程使用 JDK 17：$JAVA_HOME"
    fi
  fi

  if [[ "$java_major" != "$EXPECTED_JAVA_MAJOR" ]]; then
    jdk17_install_hint
    fail "JDK 版本不符合标准：当前 Java ${java_major:-unknown}，要求 JDK ${EXPECTED_JAVA_MAJOR}。安装或切换 JDK 17 后重新执行本脚本。"
  fi

  log "JDK ${java_major} 检查通过"
}

check_android_sdk() {
  local sdk_root="${ANDROID_SDK_ROOT:-${ANDROID_HOME:-}}"
  if [[ -z "$sdk_root" && "$(uname -s)" == "Darwin" ]]; then
    sdk_root="$HOME/Library/Android/sdk"
  elif [[ -z "$sdk_root" ]]; then
    sdk_root="$HOME/Android/Sdk"
  fi

  if [[ ! -d "$sdk_root" ]]; then
    warn "未找到 Android SDK：${sdk_root}。请在 Android Studio SDK Manager 中安装 Android SDK；继续检查其他环境。"
    return 0
  fi
  export ANDROID_SDK_ROOT="$sdk_root"

  local missing=0 sdk_path
  for sdk_path in \
    "platforms/${EXPECTED_ANDROID_PLATFORM}" \
    "build-tools/${EXPECTED_ANDROID_BUILD_TOOLS}" \
    "ndk/${EXPECTED_ANDROID_NDK}" \
    "platform-tools/adb"; do
    if [[ ! -e "$sdk_root/$sdk_path" ]]; then
      warn "Android SDK 缺少：$sdk_path"
      missing=1
    fi
  done
  if [[ "$missing" != "0" ]]; then
    warn "Android SDK 组件不完整，请安装 Platform 36、Build Tools ${EXPECTED_ANDROID_BUILD_TOOLS}、NDK ${EXPECTED_ANDROID_NDK} 和 Platform-Tools；继续检查其他环境。"
    return 0
  fi
  log "Android SDK Platform 36 / Build Tools ${EXPECTED_ANDROID_BUILD_TOOLS} / NDK ${EXPECTED_ANDROID_NDK} 检查通过"
}

check_android_credentials() {
  local gradle_properties="${HOME:-}/.gradle/gradle.properties"
  local gradle_user='' gradle_token='' github_user="${GITHUB_USER:-}" github_token="${GITHUB_TOKEN:-}"

  # Gradle 支持在用户目录保存凭据；仅读取是否存在有效值，绝不输出凭据内容。
  if [[ -f "$gradle_properties" ]]; then
    gradle_user="$(awk -F= '$1 ~ /^[[:space:]]*gpr_user[[:space:]]*$/ {sub(/^[[:space:]]*/, "", $2); sub(/[[:space:]]*$/, "", $2); print $2; exit}' "$gradle_properties")"
    gradle_token="$(awk -F= '$1 ~ /^[[:space:]]*gpr_key[[:space:]]*$/ {sub(/^[[:space:]]*/, "", $2); sub(/[[:space:]]*$/, "", $2); print $2; exit}' "$gradle_properties")"
  fi

  [[ -n "$github_user" ]] || github_user="$gradle_user"
  [[ -n "$github_token" ]] || github_token="$gradle_token"
  if [[ -z "$github_user" || -z "$github_token" ]]; then
    warn '未设置 GITHUB_USER/GITHUB_TOKEN；Android wallet-core GitHub Packages 依赖解析可能返回 401。请通过本机环境变量配置，不要写入仓库或日志。'
  else
    log 'Android GitHub Packages 凭据已配置（已隐藏具体值）'
  fi
}

check_ios_tools() {
  [[ "$(uname -s)" == "Darwin" ]] || {
    warn '当前不是 macOS，跳过 Xcode/iOS 工具检查'
    return 0
  }

  if ! has_command xcodebuild; then
    warn '未找到 xcodebuild。请安装 Xcode 并执行一次 xcode-select --install；继续检查其他环境。'
    return 0
  fi
  if ! has_command xcrun; then
    warn '未找到 xcrun。请安装完整 Xcode，并在 Xcode 设置中安装 Command Line Tools；继续检查其他环境。'
    return 0
  fi
  local xcode_version
  if ! xcode_version="$(xcodebuild -version 2>&1)"; then
    warn 'xcodebuild 不可用（可能尚未选择 Xcode 或 Command Line Tools）；继续检查其他环境。'
    return 0
  fi
  printf '%s\n' "$xcode_version" | sed -n '1,2p'
  log 'Xcode/iOS 工具检查通过'
}

activate_rbenv() {
  [[ -n "${GEM_HOME:-}" ]] || unset GEM_HOME
  [[ -n "${GEM_PATH:-}" ]] || unset GEM_PATH
  [[ -n "${RUBY_VERSION:-}" ]] || unset RUBY_VERSION
  eval "$(rbenv init - bash)"
}

ensure_ruby_and_bundler() {
  [[ -n "$EXPECTED_RUBY" ]] || fail '无法读取 .ruby-version，不能确认 Ruby 标准版本。'
  [[ -n "$EXPECTED_BUNDLER" ]] || fail '无法读取 Gemfile.lock 的 BUNDLED WITH，不能确认 Bundler 标准版本。'

  if has_command rbenv && rbenv versions --bare | grep -Fxq "$EXPECTED_RUBY"; then
    activate_rbenv
  fi

  has_command ruby || fail '未找到 Ruby。建议使用 rbenv 安装项目要求的 Ruby。'
  has_command gem || fail '未找到 gem。请检查 Ruby 安装。'

  local ruby_version bundler_version
  ruby_version="$(ruby -e 'print RUBY_VERSION')"
  bundler_version="$(bundle --version 2>/dev/null | sed -n 's/.* \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$/\1/p' | head -1 || true)"

  if [[ "$ruby_version" != "$EXPECTED_RUBY" || "$bundler_version" != "$EXPECTED_BUNDLER" ]]; then
    warn "Ruby/Bundler 与项目不匹配：当前 Ruby ${ruby_version}、Bundler ${bundler_version:-unknown}；要求 Ruby ${EXPECTED_RUBY}、Bundler ${EXPECTED_BUNDLER}。"
    if ! confirm '是否使用 rbenv 安装并切换项目要求的 Ruby，再安装 Bundler？'; then
      fail '用户取消 Ruby/Bundler 安装。'
    fi

    has_command rbenv || fail '未找到 rbenv，无法自动安装项目 Ruby。请先安装 rbenv。'
    rbenv install -s "$EXPECTED_RUBY"
    rbenv local "$EXPECTED_RUBY"
    rbenv rehash || true
    activate_rbenv

    ruby_version="$(ruby -e 'print RUBY_VERSION')"
    [[ "$ruby_version" == "$EXPECTED_RUBY" ]] || fail "Ruby 切换失败：当前 ${ruby_version}，要求 ${EXPECTED_RUBY}。"
    gem install bundler -v "$EXPECTED_BUNDLER" --no-document
  fi

  bundler_version="$(bundle --version | sed -n 's/.* \([0-9][0-9]*\.[0-9][0-9]*\.[0-9][0-9]*\)$/\1/p' | head -1)"
  [[ "$ruby_version" == "$EXPECTED_RUBY" ]] || fail "Ruby 版本不符合标准：当前 ${ruby_version}，要求 ${EXPECTED_RUBY}。"
  [[ "$bundler_version" == "$EXPECTED_BUNDLER" ]] || fail "Bundler 版本不符合标准：当前 ${bundler_version}，要求 ${EXPECTED_BUNDLER}。"

  log "Ruby ${ruby_version} / Bundler ${bundler_version} 检查通过"
  ensure_global_cocoapods
}

ensure_global_cocoapods() {
  local installed_cocoapods
  installed_cocoapods="$(pod --version 2>/dev/null || true)"

  if [[ "$installed_cocoapods" == "$EXPECTED_COCOAPODS" ]]; then
    log "当前 Ruby 的 CocoaPods ${installed_cocoapods} 已安装"
    return 0
  fi

  warn "当前 Ruby ${EXPECTED_RUBY} 下未找到 CocoaPods ${EXPECTED_COCOAPODS}；检测到版本：${installed_cocoapods:-未安装}。"
  confirm "是否在当前 Ruby 环境安装 CocoaPods ${EXPECTED_COCOAPODS}？" || fail '用户取消 CocoaPods 安装。'
  gem install cocoapods -v "$EXPECTED_COCOAPODS" --no-document
  if has_command rbenv; then
    rbenv rehash || true
  fi

  installed_cocoapods="$(pod --version 2>/dev/null || true)"
  [[ "$installed_cocoapods" == "$EXPECTED_COCOAPODS" ]] || fail "CocoaPods 安装后版本仍不正确：当前 ${installed_cocoapods:-unknown}，要求 ${EXPECTED_COCOAPODS}。"
  log "当前 Ruby 的 CocoaPods ${installed_cocoapods} 安装完成"
}

ensure_husky() {
  if [[ -d node_modules/husky && -f .husky/pre-commit ]]; then
    log 'Husky 已安装，跳过安装'
    bash "$ROOT_DIR/tools/setup_git_commit.sh"
    return 0
  fi

  warn '未检测到完整的 Husky 安装（需要 node_modules/husky 和 .husky/pre-commit）。'
  confirm '是否执行 npm install 安装并初始化 Husky？' || fail '用户取消 Husky 安装。'
  has_command npm || fail '未找到 npm。请先安装 Node.js LTS。'
  npm install

  [[ -d node_modules/husky && -f .husky/pre-commit ]] || fail 'Husky 安装后仍未找到完整配置，请检查 npm install 输出。'
  bash "$ROOT_DIR/tools/setup_git_commit.sh"
  log 'Husky 安装完成'
}

check_ruby_tools() {
  local cocoapods_version fastlane_version
  cocoapods_version="$(bundle _"$EXPECTED_BUNDLER"_ exec pod --version 2>/dev/null || true)"
  fastlane_version="$(FASTLANE_SKIP_UPDATE_CHECK=1 bundle _"$EXPECTED_BUNDLER"_ exec fastlane --version 2>/dev/null | sed -n 's/^fastlane \([0-9][0-9.]*\)$/\1/p' | head -1)"

  [[ "$cocoapods_version" == "$EXPECTED_COCOAPODS" ]] || fail "CocoaPods 版本不符合锁文件：当前 ${cocoapods_version:-unknown}，要求 ${EXPECTED_COCOAPODS}。"
  [[ "$fastlane_version" == "$EXPECTED_FASTLANE" ]] || fail "Fastlane 版本不符合锁文件：当前 ${fastlane_version:-unknown}，要求 ${EXPECTED_FASTLANE}。"
  log "CocoaPods ${cocoapods_version} / Fastlane ${fastlane_version} 检查通过"
}

ensure_fir_cli() {
  local fir_version
  fir_version="$(bundle _"$EXPECTED_BUNDLER"_ exec ruby -S fir --version 2>/dev/null || true)"
  if [[ -n "$fir_version" ]]; then
    log "fir-cli 已安装（${fir_version}）"
    return 0
  fi

  warn '当前 Bundler 环境未找到 fir-cli。'
  confirm '是否执行 bundle install 安装项目锁定的 fir-cli？' || fail '用户取消 fir-cli 安装。'
  bundle _"$EXPECTED_BUNDLER"_ install --jobs 4 --retry 3

  fir_version="$(bundle _"$EXPECTED_BUNDLER"_ exec ruby -S fir --version 2>/dev/null || true)"
  [[ -n "$fir_version" ]] || fail 'fir-cli 安装后仍无法执行 fir，请检查 Ruby/Bundler 环境和 bundle install 输出。'
  log "fir-cli 安装完成（${fir_version}）"
}

install_project_dependencies() {
  log '同步 Flutter 项目依赖'
  fvm flutter pub get
  log '同步 Ruby 项目依赖'
  bundle _"$EXPECTED_BUNDLER"_ install --jobs 4 --retry 3
  check_ruby_tools
  ensure_fir_cli
}

persist_flutter_mirrors() {
  local startup_file login_file candidate mirror_config shell_name
  local -a startup_files
  shell_name="${SHELL:-}"
  case "${shell_name##*/}" in
    zsh)
      startup_files=("${ZDOTDIR:-$HOME}/.zshrc")
      ;;
    bash)
      login_file="$HOME/.bash_profile"
      for candidate in "$HOME/.bash_profile" "$HOME/.bash_login" "$HOME/.profile"; do
        if [[ -f "$candidate" && -r "$candidate" ]]; then
          login_file="$candidate"
          break
        fi
      done
      startup_files=("$HOME/.bashrc" "$login_file")
      ;;
    *)
      warn "请在当前 Shell 的启动配置中设置 PUB_HOSTED_URL=$PUB_HOSTED_URL 和 FLUTTER_STORAGE_BASE_URL=$FLUTTER_STORAGE_BASE_URL。"
      return 0
      ;;
  esac

  mirror_config="$(printf '# MSX Flutter 镜像\nexport PUB_HOSTED_URL="%s"\nexport FLUTTER_STORAGE_BASE_URL="%s"\n' \
    "$PUB_HOSTED_URL" "$FLUTTER_STORAGE_BASE_URL")"
  for startup_file in "${startup_files[@]}"; do
    if [[ -f "$startup_file" && "$(cat "$startup_file")" == *"$mirror_config"* ]]; then
      continue
    fi
    printf '\n%s\n' "$mirror_config" >> "$startup_file" ||
      fail "无法写入 Flutter 镜像配置：$startup_file"
    log "已将 Flutter 镜像写入 ${startup_file}，新开终端后生效"
  done
}

main() {
  [[ -f "$ROOT_DIR/pubspec.yaml" ]] || fail '请在 Flutter 项目根目录执行此脚本。'
  [[ -f "$ROOT_DIR/Gemfile.lock" ]] || fail '缺少 Gemfile.lock，无法确认 Bundler 标准版本。'

  log '开始检查团队开发环境'
  check_basic_tools
  check_flutter_and_dart
  check_java
  check_android_sdk
  check_android_credentials
  check_ios_tools
  ensure_ruby_and_bundler
  ensure_husky
  install_project_dependencies
  persist_flutter_mirrors
  log '团队环境初始化完成，可以开始开发和提交代码。'
}

if [[ "${BASH_SOURCE[0]}" == "$0" ]]; then
  main "$@"
fi
