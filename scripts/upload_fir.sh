#!/usr/bin/env bash
set -euo pipefail

# 优先从环境变量读取；若未设置，尝试从本机凭据文件读取
if [ -z "${FIR_API_TOKEN:-}" ]; then
  env_file="${HOME}/.config/msx-fastlane/appstore-connect.env"
  if [ -f "$env_file" ]; then
    token_line=$(grep -E '^\s*FIR_API_TOKEN=' "$env_file" | tail -n 1 || true)
    if [ -n "$token_line" ]; then
      FIR_API_TOKEN=$(echo "$token_line" | cut -d'=' -f2- | tr -d '"' | tr -d "'" | tr -d '[:space:]')
      export FIR_API_TOKEN
    fi
  fi
fi

# FIR 上传只接受 API Token；禁止在脚本、仓库或日志中写入账号密码。
: "${FIR_API_TOKEN:?缺少 FIR_API_TOKEN，请在本机私密环境 (~/.config/msx-fastlane/appstore-connect.env) 或 CI/CD Variables 中配置}"

artifact="${1:?请传入 IPA 或 APK 路径}"

if [ ! -f "$artifact" ]; then
  echo "FIR 上传文件不存在：$artifact"
  exit 1
fi

# 第二个参数由构建入口传入，避免从文件名猜测环境；手动调用兼容 FIR_NETENV。
netenv="${2:-${FIR_NETENV:-}}"
changelog="${FIR_CHANGELOG:-优化使用体验，提高稳定性}"
fallback_changelog="$changelog"
environment_name=""
environment_prefix=""
case "$netenv" in
  pre) environment_name="pre" ;;
  test) environment_name="test" ;;
  develop) environment_name="dev" ;;
  prd) environment_name="prod" ;;
  "") ;; # 兼容原有只传产物路径的调用，不猜测环境。
  *) echo "不支持的 FIR 环境：$netenv" >&2; exit 1 ;;
esac

# FIR、TestFlight 和 Lark 共用 48 字节标题预算（最多 16 个汉字或 48 个
# ASCII 字符）；超长时在标题后添加省略号，按完整字符截取，避免切断中文。
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# CI 优先使用 GitLab 分支名；本机从当前 checkout 读取，兼容 detached checkout 时回退到 CI ref。
branch_name="${CI_COMMIT_BRANCH:-}"
if [ -z "$branch_name" ]; then
  branch_name="$(git branch --show-current 2>/dev/null || true)"
fi
if [ -z "$branch_name" ]; then
  branch_name="${CI_COMMIT_REF_NAME:-detached}"
fi
if [ -n "$environment_name" ]; then
  environment_prefix="${environment_name}|${branch_name}"
fi

# 在更新说明中附上最近一次提交标题，方便从下载页对应到代码变更。
commit_subject="$(git log -1 --format=%s 2>/dev/null || true)"
commit_prefix="$(printf '%s' "$commit_subject" | ruby -E UTF-8:UTF-8 \
  -r "$script_dir/testflight_changelog_formatter.rb" \
  -e 'print TestflightChangelogFormatter.format(STDIN.read)')"
if [ -n "$commit_prefix" ]; then
  changelog="${environment_prefix:+${environment_prefix}|}${commit_prefix}"
else
  changelog="${environment_prefix:+${environment_prefix}|}${fallback_changelog}"
fi

fir_command=()

fir_command_works() {
  "$@" --version >/dev/null 2>&1
}

resolve_fir_cli() {
  # 优先使用项目 Bundler。Fastlane 在 bundle exec 环境中运行时，必须沿用
  # 同一套 Ruby/Gem 路径，否则全局或 rbenv 中的 fir 可能无法被加载。
  if command -v bundle >/dev/null 2>&1 && \
    fir_command_works bundle exec fir; then
    fir_command=(bundle exec fir)
    return 0
  fi

  # 未进入 Bundler 时，直接使用当前 Ruby 的 fir 可执行文件。
  if command -v ruby >/dev/null 2>&1 && fir_command_works ruby -S fir; then
    fir_command=(ruby -S fir)
    return 0
  fi

  # 本地从 Xcode/GUI 启动时可能没有继承 rbenv PATH，显式尝试 rbenv shim。
  if command -v rbenv >/dev/null 2>&1 && \
    rbenv which fir >/dev/null 2>&1 && fir_command_works rbenv exec fir; then
    fir_command=(rbenv exec fir)
    return 0
  fi

  rbenv_root="${RBENV_ROOT:-${HOME}/.rbenv}"
  if [ -x "${rbenv_root}/bin/rbenv" ] && \
    "${rbenv_root}/bin/rbenv" which fir >/dev/null 2>&1 && \
    fir_command_works "${rbenv_root}/bin/rbenv" exec fir; then
    fir_command=("${rbenv_root}/bin/rbenv" exec fir)
    return 0
  fi
  if [ -x "${rbenv_root}/shims/fir" ] && fir_command_works "${rbenv_root}/shims/fir"; then
    fir_command=("${rbenv_root}/shims/fir")
    return 0
  fi

  if command -v fir >/dev/null 2>&1 && fir_command_works fir; then
    fir_command=(fir)
    return 0
  fi
  return 1
}

install_fir_cli() {
  command -v gem >/dev/null 2>&1 || {
    echo "未找到 gem，无法自动安装 fir-cli；请先准备项目要求的 Ruby 环境" >&2
    exit 1
  }

  # Gemfile 已声明 fir-cli 时，优先安装到项目 Bundler 环境，兼容 bundle exec
  # Fastlane，避免安装到另一个 Ruby 后仍然无法找到 fir。
  if command -v bundle >/dev/null 2>&1 && [ -f Gemfile ]; then
    echo "未检测到项目 Bundler 环境中的 fir-cli，正在执行 bundle install..." >&2
    if bundle install --jobs 4 --retry 3 && resolve_fir_cli; then
      return 0
    fi
  fi

  if command -v rbenv >/dev/null 2>&1; then
    echo "未检测到 fir-cli，正在当前 rbenv Ruby 环境自动安装..." >&2
    rbenv install -s "$(cat .ruby-version 2>/dev/null || true)" 2>/dev/null || true
    rbenv exec gem install fir-cli --no-document
    rbenv rehash >/dev/null 2>&1 || true
  else
    echo "未检测到 fir-cli，正在当前 Ruby 环境自动安装..." >&2
    gem install fir-cli --no-document
  fi

  resolve_fir_cli || {
    echo "fir-cli 自动安装完成，但仍无法找到可执行的 fir 命令" >&2
    exit 1
  }
}

if ! resolve_fir_cli; then
  echo "未找到 fir-cli；当前 FIR HTTP 上传接口不支持固定历史版本，无法保证版本显示在下载页面。请安装项目锁定的 fir-cli 后重试。" >&2
  exit 1
fi

echo "开始上传 FIR（通过 fir-cli）：$(basename "$artifact")"
FIR_TIMEOUT="${FIR_TIMEOUT:-600}" env \
  -u RUBYOPT \
  "${fir_command[@]}" publish "$artifact" \
  -T "$FIR_API_TOKEN" \
  --changelog "$changelog" \
  --force_pin_history \
  --skip_update_icon \
  --save_uploaded_info
echo "FIR 上传完成"
