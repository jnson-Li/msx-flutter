#!/usr/bin/env bash
set -euo pipefail

# iOS 的 1024 图标作为双端共用母版；Android 使用无损 WebP，避免 Logo 边缘有损失真。
# 优先使用 cwebp，也支持当前 Node 模块搜索路径中已安装的 sharp，不自动下载依赖。
project_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
source_icon="$project_root/ios/MSX/Assets.xcassets/AppIcon.appiconset/App-Icon-1024x1024.png"
resources="$project_root/android/app/src/main/res"
[[ -f "$source_icon" ]] || { echo '缺少 iOS AppIcon 母版' >&2; exit 1; }
command -v sips >/dev/null || { echo '此脚本需要 macOS sips' >&2; exit 1; }
if command -v cwebp >/dev/null; then
  encoder='cwebp'
elif command -v node >/dev/null && node -e 'require("sharp")' >/dev/null 2>&1; then
  encoder='sharp'
else
  # PNG 是无损且 Android 原生支持的格式；没有 WebP 编码器时直接使用 PNG。
  encoder='png'
fi
if [[ "$encoder" == 'png' ]]; then
  icon_extension='png'
  format_label='PNG'
else
  icon_extension='webp'
  format_label='WebP'
fi

# 两种编码器都显式启用无损编码；先在临时目录生成全部文件，成功后再替换资源。
encode_webp() {
  if [[ "$encoder" == 'cwebp' ]]; then
    cwebp -quiet -lossless -exact "$1" -o "$2"
  else
    node - "$1" "$2" <<'NODE'
const sharp = require('sharp');
sharp(process.argv[2]).webp({ lossless: true, effort: 6 })
  .toFile(process.argv[3]).catch(error => {
    console.error(`WebP encoding failed: ${error.message}`);
    process.exitCode = 1;
  });
NODE
  fi
}

encode_icon() {
  if [[ "$encoder" == 'png' ]]; then
    cp "$1" "$2"
  else
    encode_webp "$1" "$2"
  fi
}

staging="$(mktemp -d "${TMPDIR:-/tmp}/msx-android-icons.XXXXXX")"
trap 'rm -rf "$staging"' EXIT
# 传统图标使用 48dp，自适应图层使用 108dp；按五种密度生成与原 PNG 一致的像素尺寸。
# 自适应 XML 将完整母版每侧内缩 1/6 到中心 72dp，不能直接铺满背景，否则桌面裁切会放大 Logo。
for spec in 'mdpi:48:108' 'hdpi:72:162' 'xhdpi:96:216' 'xxhdpi:144:324' 'xxxhdpi:192:432'; do
  IFS=: read -r density legacy_size adaptive_size <<< "$spec"
  destination="$staging/mipmap-$density"
  mkdir -p "$destination"
  sips -s format png -z "$legacy_size" "$legacy_size" "$source_icon" -o "$destination/legacy.png" >/dev/null
  encode_icon "$destination/legacy.png" "$destination/ic_launcher.$icon_extension"
  cp "$destination/ic_launcher.$icon_extension" "$destination/ic_launcher_round.$icon_extension"
  sips -s format png -z "$adaptive_size" "$adaptive_size" "$source_icon" -o "$destination/adaptive.png" >/dev/null
  encode_icon "$destination/adaptive.png" "$destination/ic_launcher_background.$icon_extension"
done

# 资源 ID 与 XML 保持不变；只替换编码格式，移除同名 PNG，避免资源合并冲突。
for density in mdpi hdpi xhdpi xxhdpi xxxhdpi; do
  destination="$resources/mipmap-$density"
  mkdir -p "$destination"
  for name in ic_launcher ic_launcher_round ic_launcher_background; do
    cp "$staging/mipmap-$density/$name.$icon_extension" "$destination/$name.$icon_extension"
    if [[ "$icon_extension" == 'png' ]]; then
      rm -f "$destination/$name.webp"
    else
      rm -f "$destination/$name.png"
    fi
  done
  rm -f "$destination/ic_launcher_foreground.webp"
done
printf 'Android launcher icons synced from iOS AppIcon using lossless %s.\n' "$format_label"
