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

# 官方脚本同步验证构建输入，然后异步上传；验证失败必须传回 Xcode。
exec "$runner" -gsp "$configuration"
