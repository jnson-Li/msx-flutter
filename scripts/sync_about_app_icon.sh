#!/usr/bin/env bash
set -euo pipefail

# 关于我们页生成 76 逻辑像素的 3 倍图；分享页沿用原资源尺寸及路径。
# 两者使用同一 iOS AppIcon 母版，分享图的明暗主题均保持统一品牌外观。
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_icon="$project_root/ios/MSX/Assets.xcassets/AppIcon.appiconset/App-Icon-1024x1024.png"
destination="$project_root/assets/images/logo/app_icon.png"
share_resources="$project_root/assets/msxImage"
[[ -f "$source_icon" ]] || { echo '缺少 iOS AppIcon 母版' >&2; exit 1; }
command -v sips >/dev/null || { echo '此脚本需要 macOS sips' >&2; exit 1; }

# 先生成临时 PNG，成功后替换资源，避免生成失败破坏已有图片。
staging="$(mktemp -d "${TMPDIR:-/tmp}/msx-about-icon.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
sips -s format png -z 228 228 "$source_icon" -o "$staging/app_icon.png" >/dev/null
sips -s format png -z 192 192 "$source_icon" -o "$staging/share_app_icon.png" >/dev/null
mkdir -p "$(dirname "$destination")"
cp "$staging/app_icon.png" "$destination"
cp "$staging/share_app_icon.png" "$share_resources/msx_user_app_logo.png"
cp "$staging/share_app_icon.png" "$share_resources/msx_user_app_logo_dark.png"
printf 'About and share page icons synced from iOS AppIcon (228 / 192 px PNG).\n'
