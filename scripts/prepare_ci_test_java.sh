#!/usr/bin/env bash
# 由 flutter-test 的 before_script source，导出的 JDK 同时用于 Dart 启动的 Gradle 子进程。

msx_test_java_is_17() {
  [ -n "$1" ] || return 1
  [ -x "$1/bin/java" ] || return 1
  local version
  version="$("$1/bin/java" -version 2>&1)" || return 1
  [[ "$version" =~ version[[:space:]]+\"17[\.\"] ]]
}

msx_prepare_ci_test_java() {
  local candidate selected=""
  # 显式指定时严格校验；默认仅复用 17，不能继承 Runner 或 Android Studio 的较新 JDK。
  if [ -n "${MSX_TEST_JAVA_HOME:-}" ]; then
    if ! msx_test_java_is_17 "$MSX_TEST_JAVA_HOME"; then
      echo "MSX_TEST_JAVA_HOME must point to JDK 17" >&2
      return 1
    fi
    selected="$MSX_TEST_JAVA_HOME"
  else
    if msx_test_java_is_17 "${JAVA_HOME:-}"; then
      selected="$JAVA_HOME"
    fi
    if [ -z "$selected" ] && command -v brew >/dev/null 2>&1; then
      candidate="$(brew --prefix openjdk@17 2>/dev/null)" || candidate=""
      if msx_test_java_is_17 "$candidate"; then selected="$candidate"; fi
    fi
    if [ -z "$selected" ] && [ -x /usr/libexec/java_home ]; then
      candidate="$(/usr/libexec/java_home -v 17 2>/dev/null)" || candidate=""
      if msx_test_java_is_17 "$candidate"; then selected="$candidate"; fi
    fi
    # Linux Runner 可复用常见发行版的 JDK 17；macOS 缺失时通过现有 Homebrew 安装。
    for candidate in /usr/lib/jvm/java-17* /usr/lib/jvm/*17*; do
      if [ -z "$selected" ] && msx_test_java_is_17 "$candidate"; then
        selected="$candidate"
      fi
    done
    if [ -z "$selected" ] && command -v brew >/dev/null 2>&1; then
      brew install openjdk@17 || return 1
      candidate="$(brew --prefix openjdk@17)" || return 1
      if msx_test_java_is_17 "$candidate"; then selected="$candidate"; fi
    fi
  fi
  if [ -z "$selected" ]; then
    echo "JDK 17 is required for CI tests; install it or set MSX_TEST_JAVA_HOME" >&2
    return 1
  fi
  export JAVA_HOME="$selected"
  export PATH="$JAVA_HOME/bin:$PATH"
  java -version
}

msx_prepare_ci_test_java
