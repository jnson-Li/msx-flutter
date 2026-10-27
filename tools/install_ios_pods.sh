#!/usr/bin/env bash

# 使用项目锁定的 Ruby/CocoaPods 依赖安装 iOS Pods。
# 用法：bash tools/install_ios_pods.sh

set -Eeuo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT_DIR"

if [[ ! -f "$ROOT_DIR/Gemfile" || ! -f "$ROOT_DIR/Gemfile.lock" ]]; then
  echo '[MSX Pods][ERROR] 缺少 Gemfile 或 Gemfile.lock，请先在项目根目录配置 Ruby 依赖。' >&2
  exit 1
fi

if ! command -v bundle >/dev/null 2>&1; then
  echo '[MSX Pods][ERROR] 未找到 Bundler，请先执行环境初始化脚本。' >&2
  exit 1
fi

if [[ ! -f "$ROOT_DIR/ios/Podfile" ]]; then
  echo '[MSX Pods][ERROR] 未找到 ios/Podfile，请确认当前目录是项目根目录。' >&2
  exit 1
fi

echo '[MSX Pods] 使用项目锁定的 CocoaPods 安装 iOS 依赖'
bundle exec pod install --project-directory=ios
