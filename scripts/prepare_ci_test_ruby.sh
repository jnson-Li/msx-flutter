#!/usr/bin/env bash
# 仅由单测准备流程 source：复用锁定 Ruby/Gem，绝不清理 build 或准备打包签名。

msx_prepare_ci_test_ruby() {
  # Shell Runner 不保证继承交互式 PATH；版本来自 CI 变量，与打包流程保持一致。
  if ! command -v rbenv >/dev/null 2>&1 && [ -x /opt/homebrew/bin/brew ]; then
    export PATH="/opt/homebrew/bin:$PATH"
  elif ! command -v rbenv >/dev/null 2>&1 && [ -x /usr/local/bin/brew ]; then
    export PATH="/usr/local/bin:$PATH"
  fi
  if ! command -v rbenv >/dev/null 2>&1 && command -v brew >/dev/null 2>&1; then
    brew install rbenv || return 1
  fi
  command -v rbenv >/dev/null 2>&1 || { echo 'rbenv is required for CI tests' >&2; return 1; }
  if ! rbenv commands 2>/dev/null | grep -qx install && command -v brew >/dev/null 2>&1; then
    brew install ruby-build || return 1
  fi
  eval "$(rbenv init - --no-rehash bash)" || return 1
  rbenv install -s "$MSX_RUBY_VERSION" || return 1
  export RBENV_VERSION="$MSX_RUBY_VERSION"
  export PATH="$(rbenv root)/shims:$(rbenv root)/bin:$PATH"
  if ! rbenv rehash; then
    local shim
    shim="$(rbenv root)/shims/.rbenv-shim"
    if [ -f "$shim" ]; then rm -f -- "$shim" || true; fi
    rbenv rehash || true
  fi
  hash -r 2>/dev/null || true
  ruby -e 'required=Gem::Version.new(ENV.fetch("MSX_RUBY_VERSION")); actual=Gem::Version.new(RUBY_VERSION); abort("CI test Ruby version mismatch") unless actual.segments[0, 2] == required.segments[0, 2]' || return 1
  if ! ruby -e 'exit Gem::Specification.find_all_by_name("bundler", ENV.fetch("MSX_BUNDLER_VERSION")).any?' >/dev/null 2>&1; then
    gem install --force bundler -v "$MSX_BUNDLER_VERSION" --no-document || return 1
    rbenv rehash || return 1
  fi
  hash -r 2>/dev/null || true
  command -v ruby | grep -q '/\.rbenv/' || return 1
  command -v bundle | grep -q '/\.rbenv/' || return 1

  # Gem 下载缓存保留在 Runner 用户目录；不进入测试内核缓存包。
  export BUNDLE_PATH="${MSX_TEST_BUNDLE_CACHE_ROOT:-$HOME/.cache/msx-bundle}/ruby-${MSX_RUBY_VERSION}-bundler-${MSX_BUNDLER_VERSION}"
  mkdir -p "$BUNDLE_PATH" || return 1
  bundle config set path "$BUNDLE_PATH" || return 1
  if ! bundle _${MSX_BUNDLER_VERSION}_ check; then
    bundle _${MSX_BUNDLER_VERSION}_ install --jobs 4 --retry 3 || return 1
  fi
  bundle _${MSX_BUNDLER_VERSION}_ exec ruby -e 'require "xcodeproj"; require "cfpropertylist"; puts "CI test Ruby dependencies ready"'
}

msx_prepare_ci_test_ruby
