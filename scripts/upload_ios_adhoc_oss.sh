#!/usr/bin/env bash
set -euo pipefail

# iOS Ad Hoc 分发脚本：
# 1. 从 IPA 读取 Bundle ID、版本号和构建号；
# 2. 生成安装清单 MSX_NEW.plist；
# 3. 上传 IPA 和 plist；
# 4. 输出可用于二维码的 itms-services 安装链接。
#
# 默认使用当前项目已有的 AWS S3 分发配置。
# 使用 Aliyun OSS 时设置 UPLOAD_TOOL=ossutil，并提供 OSS_BUCKET_URL。

PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
IPA_PATH="${1:-${PROJECT_ROOT}/build/ios/ipa/MSX_NEW.ipa}"
UPLOAD_TOOL="${UPLOAD_TOOL:-aws}"
BUCKET="${S3_BUCKET:-jucoin-apk-s3}"
NETENV="${NETENV:-test}"
# IPA 与 plist 直接放在该目录下，便于固定二维码地址。
REMOTE_DIR="${OSS_PREFIX:-public/app}"
PUBLIC_BASE_URL="${PUBLIC_BASE_URL:-https://demo.msxzcun.click}"
APP_TITLE="${APP_TITLE:-MSX_NEW}"
IPA_NAME="${IPA_NAME:-MSX_NEW.ipa}"
OSS_BUCKET_URL="${OSS_BUCKET_URL:-}"

if [[ ! -f "$IPA_PATH" ]]; then
  echo "错误：找不到 IPA：$IPA_PATH" >&2
  exit 1
fi

for command_name in unzip plutil mktemp find; do
  if ! command -v "$command_name" >/dev/null 2>&1; then
    echo "错误：缺少命令 $command_name" >&2
    exit 1
  fi
done

if [[ "$UPLOAD_TOOL" == "aws" ]] && ! command -v aws >/dev/null 2>&1; then
  echo "错误：UPLOAD_TOOL=aws 时需要安装并配置 AWS CLI" >&2
  exit 1
fi

if [[ "$UPLOAD_TOOL" == "ossutil" ]] && ! command -v ossutil >/dev/null 2>&1; then
  echo "错误：UPLOAD_TOOL=ossutil 时需要安装 ossutil" >&2
  exit 1
fi

if [[ "$UPLOAD_TOOL" != "aws" && "$UPLOAD_TOOL" != "ossutil" ]]; then
  echo "错误：UPLOAD_TOOL 只能是 aws 或 ossutil" >&2
  exit 1
fi

if [[ "$UPLOAD_TOOL" == "ossutil" && -z "$OSS_BUCKET_URL" ]]; then
  echo "错误：UPLOAD_TOOL=ossutil 时必须设置 OSS_BUCKET_URL，例如 oss://my-bucket" >&2
  exit 1
fi

WORK_DIR="$(mktemp -d "${TMPDIR:-/tmp}/msx-ios-upload.XXXXXX")"
trap 'rm -rf "$WORK_DIR"' EXIT

unzip -q "$IPA_PATH" 'Payload/*.app/Info.plist' -d "$WORK_DIR"
APP_PLIST="$(find "$WORK_DIR/Payload" -maxdepth 2 -name Info.plist -type f -print -quit)"

if [[ -z "$APP_PLIST" ]]; then
  echo "错误：IPA 中没有找到应用 Info.plist" >&2
  exit 1
fi

plist_value() {
  local key="$1"
  plutil -extract "$key" raw -o - "$APP_PLIST" 2>/dev/null | tr -d '\n'
}

BUNDLE_ID="$(plist_value CFBundleIdentifier)"
VERSION="$(plist_value CFBundleShortVersionString)"
BUILD_NUMBER="$(plist_value CFBundleVersion)"

if [[ -z "$BUNDLE_ID" || -z "$VERSION" || -z "$BUILD_NUMBER" ]]; then
  echo "错误：无法从 IPA 读取 Bundle ID、版本号或构建号" >&2
  exit 1
fi

PLIST_NAME="${APP_TITLE}.plist"
PUBLIC_DIR="${PUBLIC_BASE_URL%/}/${REMOTE_DIR}"
IPA_URL="${PUBLIC_DIR}/${IPA_NAME}"
PLIST_URL="${PUBLIC_DIR}/${PLIST_NAME}"
MANIFEST_PATH="${WORK_DIR}/${PLIST_NAME}"

cat > "$MANIFEST_PATH" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>items</key>
  <array>
    <dict>
      <key>assets</key>
      <array>
        <dict>
          <key>kind</key>
          <string>software-package</string>
          <key>url</key>
          <string>${IPA_URL}</string>
        </dict>
      </array>
      <key>metadata</key>
      <dict>
        <key>bundle-identifier</key>
        <string>${BUNDLE_ID}</string>
        <key>bundle-version</key>
        <string>${BUILD_NUMBER}</string>
        <key>kind</key>
        <string>software</string>
        <key>title</key>
        <string>${APP_TITLE}</string>
      </dict>
    </dict>
  </array>
</dict>
</plist>
EOF

plutil -lint "$MANIFEST_PATH" >/dev/null

upload_aws() {
  local source_path="$1"
  local object_key="$2"
  local content_type="$3"
  local endpoint_args=()

  if [[ -n "${AWS_ENDPOINT_URL:-}" ]]; then
    endpoint_args+=(--endpoint-url "$AWS_ENDPOINT_URL")
  fi

  aws s3 cp "$source_path" "s3://${BUCKET}/${object_key}" \
    --content-type "$content_type" \
    "${endpoint_args[@]}"
}

upload_ossutil() {
  local source_path="$1"
  local object_key="$2"
  ossutil cp --update "$source_path" "${OSS_BUCKET_URL%/}/${object_key}"
}

upload_file() {
  local source_path="$1"
  local object_key="$2"
  local content_type="$3"

  if [[ "$UPLOAD_TOOL" == "aws" ]]; then
    upload_aws "$source_path" "$object_key" "$content_type"
  else
    upload_ossutil "$source_path" "$object_key"
  fi
}

upload_file "$IPA_PATH" "${REMOTE_DIR}/${IPA_NAME}" "application/octet-stream"
upload_file "$MANIFEST_PATH" "${REMOTE_DIR}/${PLIST_NAME}" "application/xml"

INSTALL_URL="itms-services://?action=download-manifest&url=${PLIST_URL}"

echo
echo "上传完成"
echo "应用名称：${APP_TITLE}"
echo "Bundle ID：${BUNDLE_ID}"
echo "版本：${VERSION} (${BUILD_NUMBER})"
echo "IPA：${IPA_URL}"
echo "plist：${PLIST_URL}"
echo "iOS 安装链接：${INSTALL_URL}"
echo "二维码内容应使用上面的 iOS 安装链接"
