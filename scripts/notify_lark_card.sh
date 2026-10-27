#!/usr/bin/env bash
set -euo pipefail

# 飞书/Lark 打包通知脚本：构建+上传完成后发送卡片消息（含 FIR 下载入口）。
#
# 用法：
#   notify_lark_card.sh --platform ios|android --netenv test|pre
#       [--version 1.10.0] [--sequence 10001] [--build 2610131839]
#       [--download-url https://fir.xcxwo.com/cxw6tzeq]
#       [--status success|failure] [--dry-run]
#
# 机器人 Token 读取优先级：
#   1. 环境变量 LARK_NOTIFY_ROBOT —— GitLab CI/CD Variables 注入（打包机 CI 场景）
#   2. 本地授权文件 ~/.config/msx-fastlane/appstore-connect.env 中的
#      lark_notify_robot（本地手动打包 fallback；只提取该单 key，不加载整个文件，
#      避免把 App Store Connect 私钥等敏感值带入脚本环境）

# ---------- 默认值 ----------
DOWNLOAD_URL="https://fir.xcxwo.com/cxw6tzeq"
STATUS="success"
DRY_RUN=0

# Fastlane 可能从 fastlane/ 目录执行；默认版本和构建记录始终按项目根目录读取。
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
project_root="${CI_PROJECT_DIR:-$(cd "$script_dir/.." && pwd)}"

# ---------- 二维码 img_key ----------
# 飞书/Lark 自建应用上传图片获取（im:resource 权限，长期有效），内容对应下载链接：
#   FIR 链接 https://fir.xcxwo.com/cxw6tzeq -> QR_IMG_KEY_FIR
#   TestFlight https://testflight.apple.com/join/PszZs2Np -> QR_IMG_KEY_TESTFLIGHT
QR_IMG_KEY_FIR="img_v3_0215o_c163f8fe-e9d7-4e0b-aacf-3ecd35cb6ahu"
QR_IMG_KEY_TESTFLIGHT="img_v3_0215o_3bf9ba0a-754e-44b1-8a19-2e31b37a24hu"

# ---------- 参数解析 ----------
PLATFORM=""
NETENV=""
VERSION=""
BUILD=""
SEQUENCE=""

while [ "$#" -gt 0 ]; do
  case "$1" in
    --platform) PLATFORM="${2:-}"; shift 2 ;;
    --netenv) NETENV="${2:-}"; shift 2 ;;
    --version) VERSION="${2:-}"; shift 2 ;;
    --build) BUILD="${2:-}"; shift 2 ;;
    --sequence) SEQUENCE="${2:-}"; shift 2 ;;
    --download-url) DOWNLOAD_URL="${2:-}"; shift 2 ;;
    --status) STATUS="${2:-}"; shift 2 ;;
    --dry-run) DRY_RUN=1; shift ;;
    *) echo "未知参数：$1" >&2; exit 2 ;;
  esac
done

[ -n "$PLATFORM" ] || { echo "缺少 --platform（ios|android）" >&2; exit 2; }
[ -n "$NETENV" ] || { echo "缺少 --netenv（test|pre）" >&2; exit 2; }
case "$STATUS" in success|failure) ;; *) echo "非法 --status：$STATUS" >&2; exit 2 ;; esac

# 平台显示名规范化：参数仍接受小写 ios/android，卡片内展示为 iOS / Android
case "$PLATFORM" in
  ios) PLATFORM_DISPLAY="iOS" ;;
  android) PLATFORM_DISPLAY="Android" ;;
  *) PLATFORM_DISPLAY="$PLATFORM" ;;
esac

# ---------- 机器人 Token 解析 ----------
# 兼容大小写：GitLab 可能按大写 LARK_NOTIFY_ROBOT 或原样 lark_notify_robot 注入环境变量
LARK_NOTIFY_ROBOT="${LARK_NOTIFY_ROBOT:-${lark_notify_robot:-}}"
if [ -z "$LARK_NOTIFY_ROBOT" ] && [ -f "${HOME}/.config/msx-fastlane/appstore-connect.env" ]; then
  # 仅提取 lark_notify_robot 单行，避免 source 整个文件泄漏其他敏感变量
  LARK_NOTIFY_ROBOT="$(grep -E '^lark_notify_robot=' "${HOME}/.config/msx-fastlane/appstore-connect.env" | head -n 1 | cut -d= -f2-)"
fi
if [ -z "$LARK_NOTIFY_ROBOT" ]; then
  echo "缺少 lark_notify_robot：已检查环境变量 LARK_NOTIFY_ROBOT / lark_notify_robot 与 ${HOME}/.config/msx-fastlane/appstore-connect.env，均未取到值。请确认 GitLab CI/CD Variables 已配置且未勾选 Protected。" >&2
  exit 1
fi
# 校验值格式：防止 Variable type 误配为 File（GitLab 会注入临时文件路径而非 URL）
case "$LARK_NOTIFY_ROBOT" in
  http://*|https://*) ;;
  *)
    echo "lark_notify_robot 值不是有效 URL（当前开头：${LARK_NOTIFY_ROBOT:0:20}...）：可能把 Variable type 配成了 File，应为 Variable" >&2
    exit 1
    ;;
esac

# ---------- 版本信息 ----------
# 构建号优先级：显式 --build > fastlane 写入的 build/last_build_number.txt（真实产物构建号）> pubspec.yaml 默认 +N
if [ -z "$BUILD" ]; then
  build_number_file="${project_root}/build/last_build_number.txt"
  if [ -f "$build_number_file" ]; then
    BUILD="$(tr -d '[:space:]' < "$build_number_file")"
  fi
fi

# 展示序号与平台原生构建号分开保存；通知版本拼成四段，括号里保留原生构建号。
if [ -z "$SEQUENCE" ]; then
  sequence_file="${project_root}/build/last_display_build_sequence.txt"
  if [ -f "$sequence_file" ]; then
    SEQUENCE="$(tr -d '[:space:]' < "$sequence_file")"
  fi
fi

# 版本号未显式传入时从 pubspec.yaml 读取；构建号仍为空时才回退 pubspec 的 +N
pubspec="${project_root}/pubspec.yaml"
if [ -z "$VERSION" ] || [ -z "$BUILD" ]; then
  if [ -f "$pubspec" ]; then
    full_version="$(awk -F: '/^version:/{gsub(/[[:space:]]/, "", $2); print $2}' "$pubspec" | head -n 1)"
    if [ -z "$VERSION" ]; then
      VERSION="${full_version%%+*}"
    fi
    if [ -z "$BUILD" ]; then
      BUILD="${full_version##*+}"
      [ "$BUILD" = "$full_version" ] && BUILD=""
    fi
  fi
fi

# ---------- GitLab CI 上下文（本地执行时为空则省略） ----------
branch="${CI_COMMIT_BRANCH:-${CI_COMMIT_TAG:-}}"
commit_subject="$(git log -1 --format=%s 2>/dev/null || true)"
commit_summary=""
if [ -n "$commit_subject" ]; then
  script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
  commit_summary="$(printf '%s' "$commit_subject" | ruby -E UTF-8:UTF-8 \
    -r "$script_dir/testflight_changelog_formatter.rb" \
    -e 'print TestflightChangelogFormatter.format(STDIN.read)')"
fi
job="${CI_JOB_NAME:-}"

# ---------- 组装卡片内容 ----------
case "$STATUS" in
  success) header_template="green"; header_title="✅ MSX 打包完成";;
  failure) header_template="red"; header_title="❌ MSX 打包失败";;
esac

# JSON 字符串转义：先转义反斜杠与双引号，再把真实换行转为 JSON 的 \n 转义序列
# awk 从第 2 行起在行首补 \n，等价于行间分隔；单行输入不产生尾随 \n
json_escape() {
  printf '%s' "$1" \
    | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g' -e 's/\r//g' \
    | awk 'NR>1{printf "\\n"} {printf "%s", $0}'
}

# 组装左侧信息文本（与卡片结构一致：纵向 6 行，格式 **label**：value）
if [ "$STATUS" = "success" ]; then
  info_lines="**平台**：${PLATFORM_DISPLAY}"
  info_lines="${info_lines}"$'\n'"**环境**：${NETENV}"
  if [ -n "$VERSION" ]; then
    display_version="$VERSION"
    [ -n "$SEQUENCE" ] && display_version="${display_version}.${SEQUENCE}"
    [ -n "$BUILD" ] && display_version="${display_version}(${BUILD})"
    info_lines="${info_lines}"$'\n'"**版本**：${display_version}"
  fi
  # 渠道说明：按下载链接区分 FIR 包 / TestFlight 包
  case "$DOWNLOAD_URL" in
    *testflight.apple.com*) info_lines="${info_lines}"$'\n'"**渠道**：TestFlight" ;;
    *) info_lines="${info_lines}"$'\n'"**渠道**：FIR" ;;
  esac
else
  info_lines="**任务**：${job:-${PLATFORM_DISPLAY}/${NETENV}}"
  info_lines="${info_lines}"$'\n'"**平台**：${PLATFORM_DISPLAY}"
  info_lines="${info_lines}"$'\n'"**环境**：${NETENV}"
fi
if [ -n "$branch" ]; then
  info_lines="${info_lines}"$'\n'"**分支**：${branch}"
fi
if [ -n "$commit_summary" ]; then
  info_lines="${info_lines}"$'\n'"**Commit**：${commit_summary}"
fi
info_lines="$(json_escape "$info_lines")"

header_title="$(json_escape "$header_title")"
download_url="$(json_escape "$DOWNLOAD_URL")"

# 按下载链接选择对应二维码：TestFlight 公共测试链接用 TestFlight 二维码，其余用 FIR 二维码
case "$DOWNLOAD_URL" in
  *testflight.apple.com*) QR_IMG_KEY="$QR_IMG_KEY_TESTFLIGHT" ;;
  *) QR_IMG_KEY="$QR_IMG_KEY_FIR" ;;
esac

# iOS + FIR 包的安装提示（note 灰色小字）：FIR 包需注册设备 UUID，未注册请用 TestFlight 包；Android / TestFlight 包不显示
tip_element=""
if [ "$STATUS" = "success" ] && [ "$PLATFORM_DISPLAY" = "iOS" ]; then
  case "$DOWNLOAD_URL" in
    *testflight.apple.com*) ;;
    *)
      tip_text="📱 iOS 安装提示：此 FIR 包需先将设备 UUID 注册到开发者账号后才能安装；<br>未注册设备请使用 TestFlight 包。"
      tip_text="$(json_escape "$tip_text")"
      tip_element="
      {
        \"tag\": \"note\",
        \"elements\": [
          {
            \"tag\": \"lark_md\",
            \"content\": \"${tip_text}\"
          }
        ]
      },"
      ;;
  esac
fi

# 飞书/Lark 自定义机器人卡片消息（msg_type=interactive）
payload="$(cat <<EOF
{
  "msg_type": "interactive",
  "card": {
    "config": {
      "wide_screen_mode": true
    },
    "header": {
      "template": "${header_template}",
      "title": {
        "tag": "plain_text",
        "content": "${header_title}"
      }
    },
    "elements": [
      {
        "tag": "column_set",
        "flex_mode": "bisect",
        "horizontal_spacing": "default",
        "background_style": "default",
        "columns": [
          {
            "tag": "column",
            "width": "weighted",
            "weight": 3,
            "vertical_align": "center",
            "elements": [
              {
                "tag": "div",
                "text": {
                  "tag": "lark_md",
                  "content": "${info_lines}"
                }
              }
            ]
          },
          {
            "tag": "column",
            "width": "weighted",
            "weight": 1,
            "vertical_align": "middle",
            "elements": [
              {
                "tag": "img",
                "img_key": "${QR_IMG_KEY}",
                "alt": {
                  "tag": "plain_text",
                  "content": "扫码下载"
                },
                "mode": "fit_horizontal",
                "compact_width": true,
                "preview": true
              }
            ]
          }
        ]
      },
      ${tip_element}
      {
        "tag": "action",
        "actions": [
          {
            "tag": "button",
            "type": "primary",
            "text": {
              "tag": "plain_text",
              "content": "下载安装"
            },
            "url": "${download_url}"
          }
        ]
      }
    ]
  }
}
EOF
)"

if [ "$DRY_RUN" -eq 1 ]; then
  echo "===== dry-run payload ====="
  printf '%s\n' "$payload"
  echo "===== end ====="
  exit 0
fi

# ---------- 发送 ----------
response="$(curl -sS -m 30 -H "Content-Type: application/json" -d "$payload" "$LARK_NOTIFY_ROBOT" || true)"
echo "Lark 响应：${response:-（无响应）}"

# 飞书 webhook 成功响应为 {"code":0,...} 或 {"StatusCode":0,...}
if printf '%s' "$response" | grep -Eq '"code"\s*:\s*0|"StatusCode"\s*:\s*0'; then
  echo "打包通知已发送"
else
  echo "打包通知发送失败（请检查 lark_notify_robot 是否有效）" >&2
  exit 1
fi
