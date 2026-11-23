#!/bin/sh
set -eu

# 仅商店 Release 真机包自动上传；其他配置、缺失平台及显式延后上传均直接跳过。
if [ "${CONFIGURATION:-}" != "Release-Store" ] || [ "${PLATFORM_NAME:-}" != "iphoneos" ] || [ "${SKIP_CRASHLYTICS:-}" = "true" ]; then
  echo 'Crashlytics symbols: skipped for this build'
  exit 0
fi

# 使用最终 App 内的配置，确保内测包与商店包的符号归属匹配；禁止回退到源码配置。
: "${PODS_ROOT:?Missing PODS_ROOT}"
: "${TARGET_BUILD_DIR:?Missing TARGET_BUILD_DIR}"
: "${UNLOCALIZED_RESOURCES_FOLDER_PATH:?Missing UNLOCALIZED_RESOURCES_FOLDER_PATH}"
: "${DWARF_DSYM_FOLDER_PATH:?Missing DWARF_DSYM_FOLDER_PATH}"
: "${DWARF_DSYM_FILE_NAME:?Missing DWARF_DSYM_FILE_NAME}"
configuration="${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}/GoogleService-Info.plist"
symbols="${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}"
runner="${PODS_ROOT}/FirebaseCrashlytics/run"
if [ ! -f "$configuration" ]; then
  echo 'error: Crashlytics requires the Firebase configuration in the built App' >&2
  exit 1
fi
if [ ! -d "$symbols" ]; then
  echo 'error: Crashlytics requires the generated dSYM bundle' >&2
  exit 1
fi
if [ ! -x "$runner" ]; then
  echo 'error: Crashlytics run tool is unavailable; run pod install' >&2
  exit 1
fi

# Dart 混淆时还需上传 Flutter 的 dSYM；主 App 的 dSYM 无法还原 Dart 堆栈。
# 只对混淆构建要求此文件，普通构建继续沿用原有上传路径及跳过规则。
if [ "${DART_OBFUSCATION:-false}" = "true" ]; then
  flutter_symbols="${DWARF_DSYM_FOLDER_PATH}/App.framework.dSYM"
  uploader="${PODS_ROOT}/FirebaseCrashlytics/upload-symbols"
  if [ ! -s "$flutter_symbols/Contents/Resources/DWARF/App" ]; then
    echo 'error: Crashlytics requires the Flutter dSYM for obfuscated builds' >&2
    exit 1
  fi
  if [ ! -x "$uploader" ]; then
    echo 'error: Crashlytics Flutter symbol uploader is unavailable' >&2
    exit 1
  fi
  "$uploader" --build-phase --validate -gsp "$configuration" -- "$flutter_symbols"
  "$runner" -gsp "$configuration"
  # 同步执行以传播 Flutter 符号上传失败，避免混淆包交付后无法定位 Dart 异常。
  exec "$uploader" --build-phase -gsp "$configuration" -- "$flutter_symbols"
fi

# 官方脚本同步验证原生构建输入，然后异步上传；验证失败必须传回 Xcode。
exec "$runner" -gsp "$configuration"
