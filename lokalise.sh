#!/bin/sh

# 下载凭据仅从环境读取；缺失时退出，不执行下载或后续本地资源处理。
: "${LOKALISE_API_TOKEN:?请先设置 LOKALISE_API_TOKEN}"

# 下载到独立临时目录；命令成功且五种语言的 ARB 均有效后才允许替换项目资源。
# 每次重试使用不同目录，避免上次下载的半成品被误判为本次成功；失败日志不原样输出凭据或 URL。
donloadL10n() {
    if ! command -v lokalise2 >/dev/null 2>&1; then
        echo "未找到 lokalise2，停止处理本地翻译资源" >&2
        return 127
    fi
    download_dir=$(mktemp -d "${TMPDIR:-/tmp}/msx-lokalise.XXXXXX") || return 1
    trap 'rm -rf "$download_dir"' 0
    trap 'exit 1' HUP INT TERM
    count=1
    while [ "$count" -le 6 ]; do
        attempt_dir="$download_dir/attempt-$count"
        mkdir -p "$attempt_dir" || return 1
        echo "...........开始下载翻译（尝试 ${count}/6）.........."
        download_status=0
        lokalise2 file download \
            --token "$LOKALISE_API_TOKEN" \
            --project-id 751952216a99498f6ef3b7.86623491 \
            --filter-langs en,cn,zh_TW,zh_CN,ja,ko \
            --language-mapping '[{"original_language_iso":"cn","custom_language_iso":"zh"},{"original_language_iso":"cn","custom_language_iso":"zh_CN"} ]' \
            --format arb \
            --async \
            --original-filenames=false \
            --bundle-structure intl_%LANG_ISO%.%FORMAT% \
            --export-empty-as base \
            --export-sort a_z \
            --unzip-to "$attempt_dir" \
            --replace-breaks=false \
            --include-pids 9623491568f2049c48fe56.53969131 \
            >/dev/null 2>&1 || download_status=$?
        if [ "$download_status" -eq 0 ] && python3 - "$attempt_dir" <<'PY_VALIDATE'
import json
from pathlib import Path
import sys

try:
    for locale in ('en', 'zh_CN', 'zh_TW', 'ja', 'ko'):
        value = json.loads((Path(sys.argv[1]) / f'intl_{locale}.arb').read_text(encoding='utf-8'))
        if not isinstance(value, dict) or not value:
            raise ValueError('empty or invalid ARB')
except (OSError, ValueError):
    print('下载资源缺失或 ARB JSON 无效', file=sys.stderr)
    sys.exit(1)
PY_VALIDATE
        then
            downloaded_source="$attempt_dir"
            echo "...........翻译下载及资源校验成功.........."
            return 0
        fi
        echo "翻译下载或资源校验失败（尝试 ${count}/6，下载退出码 ${download_status}）" >&2
        if [ "$count" -eq 6 ]; then
            echo "翻译下载失败，停止处理本地翻译资源" >&2
            return 1
        fi
        count=$((count + 1))
        sleep 2 || return 1
    done
    return 1
}

# 将下载的翻译占位符替换为 MSX 品牌文案，主机名按占位符约定区分大小写。
replace_placeholders() {
    echo "...........修改占位品牌相关.........."
    for file in ./lib/l10n/*.arb; do
        echo "正在修改 $file"

        sed -i '' -e 's/{appUpperHost}/MSX/g' \
                  -e 's/{appLowerHost}/msx/g' \
                  -e 's/{appHost}/www.msx.tech/g' \
                  -e 's/{otcTgId}/MSX.tech/g' \
                  -e 's/{exChainName}/MSX Smart Chain/g' \
                  -e 's/{appCard}/MSXCard/g' \
                  -e 's/{exPay}/MSXPay/g' \
                  -e 's/{appCamelHost}/MSX/g' \
                  -e 's/{appName}/MSX/g' \
                  -e 's/{exCoin}/MSX/g' \
                  -e 's/{appSupportEmail}/support@msx.tech/g' \
                  "$file"
        echo "修改成功: $file"
    done
}

# 检查并修改无效键和占位符
check_and_fix_invalid_keys() {
    # 扫描所有 .arb 文件，查找类似 USER-LOGIN-0, USER-LOGIN-1, USER-LOGIN-2 等无效键
    echo "...........检查并修改无效键.........."

    # 使用正则表达式查找类似 USER-LOGIN-数字 的键
    invalid_keys=$(grep -r "USER-LOGIN-[0-9]" ./lib/l10n)

    if [ ! -z "$invalid_keys" ]; then
        echo "发现无效键：${invalid_keys}"

        # 使用 sed 修改所有 USER-XX-数字 格式的键
        # 将 USER-XX-数字 修改为 USER_XX_数字 格式
        find ./lib/l10n -type f -name "*.arb" -exec sed -i '' 's/USER-\([^ ]*\)-\([0-9]*\)/USER_\1_\2/g' {} \;
        find ./lib/l10n -type f -name "*.arb" -exec sed -i '' 's/CONTRACT_1093-1108_title/CONTRACT_1093_1108_title/g' {} \;

        echo "已自动修改无效键 USER-XX-数字 为 USER_XX_数字"
    else
        echo "没有发现无效键。"
    fi
}

# 下载失败（包括凭据错误、网络错误或不完整资源）必须中止整个脚本。
# 下载器只写临时目录，失败时不会触碰项目 ARB、pending 译文或生成产物。
donloadL10n || exit $?
for locale in en zh_CN zh_TW ja ko; do
    cp "$downloaded_source/intl_${locale}.arb" "./lib/l10n/intl_${locale}.arb" || exit $?
done

replace_placeholders

if [ $? -eq 0 ]; then
  echo "...........依赖解析成功.........."

  # 检查并修复无效键和占位符
  check_and_fix_invalid_keys

  echo "...........合并 pending Lokalise key.........."
  dart run tool/merge_pending_l10n.dart
  if [ $? -ne 0 ]; then
    echo "...........合并 pending l10n 失败.........."
    exit 1
  fi

  # 使用 FVM 的 Dart 版本生成本地化文件
  echo "...........生成本地化文件.........."
  dart run lokalise_flutter_sdk:gen-lok-l10n

  if [ $? -eq 0 ]; then
    echo "...........更新本地化校验文件.........."
    dart run tool/generate_l10n_manifest.dart
  fi

  if [ $? -eq 0 ]; then
    echo "...........更新成功.........."
  else
    echo "...........生成本地化文件失败.........."
    exit 1
  fi
else
  echo "...........依赖解析失败.........."
  exit 1
fi
