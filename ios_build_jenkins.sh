#!/usr/bin/env bash
set -euo pipefail

# 固定区域
REGION="${AWS_REGION:-ap-southeast-1}"
export AWS_DEFAULT_REGION="$REGION"

# S3 目标（可用 Jenkins 参数覆盖）
BUCKET="${S3_BUCKET:-jucoin-apk-s3}"
PREFIX="${S3_PREFIX:-public-test/app}"

# iOS 构建配置参数
BUILD_CONFIG="${BUILD_CONFIG:-Profile}"
EXPORT_OPTIONS="${EXPORT_OPTIONS:-ios/ExportOptionsDev.plist}"
TARGET_NAME="${TARGET_NAME:-jutest}"
BUILD_NAME="${BUILD_NAME:-1.10.1}"
# Keep a display sequence separate from the timestamp used as the native build number.
JENKINS_BUILD_NUMBER="${BUILD_NUMBER:-}"
if [[ -n "${CI_PIPELINE_IID:-}" ]]; then
  if [[ ! "${CI_PIPELINE_IID}" =~ ^[1-9][0-9]*$ ]]; then
    echo "❌ CI_PIPELINE_IID 必须是正整数：${CI_PIPELINE_IID}" >&2
    exit 1
  fi
  DISPLAY_BUILD_SEQUENCE=$((10000 + CI_PIPELINE_IID))
elif [[ -n "${JENKINS_BUILD_NUMBER}" ]]; then
  if [[ ! "${JENKINS_BUILD_NUMBER}" =~ ^[1-9][0-9]*$ ]]; then
    echo "❌ Jenkins BUILD_NUMBER 必须是正整数：${JENKINS_BUILD_NUMBER}" >&2
    exit 1
  fi
  DISPLAY_BUILD_SEQUENCE=$((10000 + JENKINS_BUILD_NUMBER))
else
  echo "❌ CI 缺少 CI_PIPELINE_IID 或 Jenkins BUILD_NUMBER，无法生成展示序号" >&2
  exit 1
fi
# Use Unix epoch seconds for the iOS bundle build number. Keep a project-specific
# override so Jenkins' built-in BUILD_NUMBER remains the display sequence only.
BUILD_NUMBER="${MSX_BUILD_NUMBER:-$(date '+%s')}"
if [[ ! "${BUILD_NUMBER}" =~ ^[0-9]{10}$ ]]; then
  echo "❌ iOS 构建号必须是 10 位 Unix 秒级时间戳：${BUILD_NUMBER}" >&2
  exit 1
fi

case "${EXPORT_OPTIONS}" in
  ios/ExportOptionsDev.plist) ;;
  *) echo "❌ ios_build_jenkins.sh 仅允许 Ad Hoc 导出：${EXPORT_OPTIONS}" >&2; exit 1 ;;
esac

# Jenkins 内部分发包需要显示 DevTool；正式商店包仍由独立任务保持关闭。
ENABLE_DEVTOOL=true

# 网络环境参数
NETENV="${NETENV:-test}"
# 根据 NETENV 设置对应的 JcEnv 值
case "${NETENV}" in
  "develop")
    JC_ENV="develop"
    ;;
  "test")
    JC_ENV="test"
    ;;
  "pre")
    JC_ENV="pre"
    ;;
  "prd")
    JC_ENV="prd"
    ;;
  *)
    echo "⚠️ 未知的 NETENV 值: ${NETENV}，使用默认值 test"
    JC_ENV="test"
    ;;
esac

echo "========== iOS 构建配置 =========="
echo "构建配置: ${BUILD_CONFIG}"
echo "导出配置: ${EXPORT_OPTIONS}"
echo "目标名称: ${TARGET_NAME}"
echo "构建名称: ${BUILD_NAME}"
echo "构建编号: ${BUILD_NUMBER}"
echo "网络环境: ${NETENV} -> ${JC_ENV}"
echo "DevTool 开关: ${ENABLE_DEVTOOL}"
echo "工作目录: ${WORKSPACE}"

# 记录构建开始时间
BUILD_START_TIME=$(date +%s)
BUILD_START_READABLE=$(date '+%Y-%m-%d %H:%M:%S')

# 进入工作目录
cd "$WORKSPACE"
ruby scripts/set_xcode_build_number.rb "${BUILD_NUMBER}"
mkdir -p build
printf '%s' "${DISPLAY_BUILD_SEQUENCE}" > build/last_display_build_sequence.txt

# 在脚本开头就设置 Flutter 环境
echo "========== 设置 Flutter 环境 =========="
echo "当前 PATH: $PATH"
echo "当前用户: $(whoami)"
echo "当前目录: $(pwd)"

# 设置 Flutter 环境变量
export PATH="$HOME/flutter/bin:$PATH"
export PATH="/usr/local/bin:$PATH"
export PATH="/opt/homebrew/bin:$PATH"
export PATH="/Applications/flutter/bin:$PATH"

# 检查 Flutter 是否可用
echo "检查 Flutter 命令..."
if command -v flutter &> /dev/null; then
    echo "✅ Flutter 命令可用: $(which flutter)"
    echo "Flutter 版本: $(flutter --version | head -n 1)"
else
    echo "❌ Flutter 命令不可用，尝试查找..."
    
    # 尝试常见的 Flutter 安装路径
    FLUTTER_PATHS=(
        "$HOME/flutter/bin"
        "/usr/local/bin"
        "/opt/homebrew/bin"
        "/Applications/flutter/bin"
        "/usr/bin"
        "/opt/flutter/bin"
    )
    
    for path in "${FLUTTER_PATHS[@]}"; do
        echo "检查路径: $path"
        if [ -d "$path" ] && [ -f "$path/flutter" ]; then
            echo "✅ 找到 Flutter: $path"
            export PATH="$path:$PATH"
            break
        fi
    done
    
    # 再次检查
    if command -v flutter &> /dev/null; then
        echo "✅ Flutter 命令现在可用: $(which flutter)"
        echo "Flutter 版本: $(flutter --version | head -n 1)"
    else
        echo "❌ 仍然找不到 Flutter 命令"
        echo "当前 PATH: $PATH"
        echo "请检查 Flutter 安装路径"
        exit 1
    fi
fi

# 清理和获取依赖
echo "========== 清理项目 =========="
echo "执行 flutter clean..."
flutter clean
echo "执行 flutter pub get..."
flutter pub get --enforce-lockfile

# 仅 CI 按需刷新 Specs；本地 Flutter / Fastlane 打包入口保持不变。
bash scripts/install_ci_ios_pods.sh --system-pod

# 清理Xcode构建缓存（避免配置冲突）
echo "清理Xcode构建缓存..."
if [[ -d "${WORKSPACE}/ios/build" ]]; then
    rm -rf "${WORKSPACE}/ios/build"
    echo "✅ Xcode构建缓存已清理"
fi

if [[ -d "${WORKSPACE}/ios/DerivedData" ]]; then
    rm -rf "${WORKSPACE}/ios/DerivedData"
    echo "✅ Xcode DerivedData已清理"
fi

# 检查并安装 Rust 工具链
echo "========== 检查 Rust 工具链 =========="
if ! command -v rustup &> /dev/null; then
    echo "❌ Rust 工具链未安装，正在安装..."
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y
    source "$HOME/.cargo/env"
    echo "✅ Rust 工具链安装完成"
else
    echo "✅ Rust 工具链已安装: $(rustup --version)"
fi

# 检查 Rust 版本
rustc --version
cargo --version

# 解决 LLDB Init File 问题
echo "========== 解决 LLDB Init File 问题 =========="
if [ -f "ios/MSX.xcodeproj/xcshareddata/xcschemes/MSX.xcscheme" ]; then
    echo "✅ 找到 MSX.xcscheme 文件"
    
    # 备份原始文件
    cp "ios/MSX.xcodeproj/xcshareddata/xcschemes/MSX.xcscheme" "ios/MSX.xcodeproj/xcshareddata/xcschemes/MSX.xcscheme.backup"
    
    # 移除 LLDB Init File 设置
    echo "移除 LLDB Init File 设置..."
    sed -i '' '/LLDBInitFile/d' "ios/MSX.xcodeproj/xcshareddata/xcschemes/MSX.xcscheme"
    
    echo "✅ LLDB Init File 设置已移除"
else
    echo "⚠️ 未找到 MSX.xcscheme 文件"
fi


echo "========== 配置 iOS 签名环境 =========="

# 设置 Xcode 环境（不覆盖 Flutter 路径）
export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
export PATH="$DEVELOPER_DIR/usr/bin:$PATH"

# 确保使用正确的 Xcode 版本
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer

echo "========== 配置 iOS 签名环境 =========="

# 设置 Xcode 环境（不覆盖 Flutter 路径）
export DEVELOPER_DIR="/Applications/Xcode.app/Contents/Developer"
export PATH="$DEVELOPER_DIR/usr/bin:$PATH"

# 确保使用正确的 Xcode 版本
sudo xcode-select --switch /Applications/Xcode.app/Contents/Developer

# 配置代码签名环境变量
echo "配置代码签名环境变量..."
export CODESIGN_ALLOCATE="/Applications/Xcode.app/Contents/Developer/Toolchains/XcodeDefault.xctoolchain/usr/bin/codesign_allocate"

# 配置代码签名环境变量
export CODESIGNING_REQUIRES_TEAM_ID=YES
export DEVELOPMENT_TEAM="36QCPL8SQX"

# 由 DEVELOPMENT_TEAM 约束 Xcode 从钥匙串选择该开发团队的 Distribution 证书。
export CODESIGN_IDENTITY="Apple Distribution"

# 强制禁用自动签名
export CODE_SIGN_STYLE="Manual"
export CODE_SIGN_IDENTITY="Apple Distribution"
export CODE_SIGN_IDENTITY_IPHONEOS="Apple Distribution"
export CODE_SIGN_IDENTITY_IPHONESIMULATOR="Apple Development"

# 配置钥匙串访问权限（CI环境优化）
echo "配置钥匙串访问权限..."
echo "在CI环境中跳过交互式钥匙串操作..."

# 只进行非交互式检查，不进行需要密码的操作
if [[ -d "$HOME/Library/Keychains" ]]; then
    echo "检查钥匙串状态（只读操作）..."
    # 只显示钥匙串信息，不进行修改
    echo "当前钥匙串列表:"
    security list-keychains 2>/dev/null || echo "无法获取钥匙串列表"
    
    echo "默认钥匙串:"
    security default-keychain 2>/dev/null || echo "无法获取默认钥匙串"
else
    echo "⚠️ 钥匙串目录不存在"
fi

echo "✅ 钥匙串配置完成（跳过交互操作）"

# 验证签名证书可用性（非交互式）
echo "检查签名证书（非交互式）..."
security find-identity -v -p codesigning 2>/dev/null || echo "⚠️ 无法获取证书列表，继续使用配置的证书"

# 解决代码签名密码提示问题
echo "========== 配置代码签名环境 =========="

# 在自动化环境中跳过钥匙串操作，直接使用环境变量配置
echo "在自动化环境中跳过钥匙串操作..."

# 设置代码签名环境变量（避免钥匙串操作）
echo "设置代码签名环境变量..."
export CODESIGN_KEYCHAIN="~/Library/Keychains/login.keychain"
export CODESIGN_FLAGS="--force --timestamp --options=runtime"

# 配置 CocoaPods 环境变量
echo "配置 CocoaPods 环境变量..."
export COCOAPODS_DISABLE_STATS=true
export COCOAPODS_SKIP_CACHE=true
export COCOAPODS_CODESIGNING_REQUIRES_TEAM_ID=YES
export COCOAPODS_DEVELOPMENT_TEAM="36QCPL8SQX"

# 配置 Xcode 环境变量
echo "配置 Xcode 环境变量..."
export XCODE_CODESIGNING_REQUIRES_TEAM_ID=YES
export XCODE_DEVELOPMENT_TEAM="36QCPL8SQX"

# 强制Xcode使用手动签名
export XCODE_CODE_SIGN_STYLE="Manual"
export XCODE_CODE_SIGN_IDENTITY="Apple Distribution"
export XCODE_CODE_SIGN_IDENTITY_IPHONEOS="Apple Distribution"
export XCODE_CODE_SIGN_IDENTITY_IPHONESIMULATOR="Apple Development"

# 验证证书配置
echo "========== 验证证书配置 =========="
echo "使用手动签名模式"
echo "证书类型: ${CODESIGN_IDENTITY}"
echo "开发团队: ${DEVELOPMENT_TEAM}"

# 验证指定证书是否存在（非交互式）
echo "检查指定证书..."
CERT_CHECK=$(security find-identity -v -p codesigning 2>/dev/null | grep -E "Apple Distribution: .*\\(${DEVELOPMENT_TEAM}\\)" || echo "")
if [[ -n "${CERT_CHECK}" ]]; then
    echo "✅ 找到属于开发团队 ${DEVELOPMENT_TEAM} 的 Distribution 证书"
    echo "证书详情: ${CERT_CHECK}"
else
    echo "❌ 未找到属于开发团队 ${DEVELOPMENT_TEAM} 的 Distribution 证书"
    exit 1
fi

# 显示最终配置
echo "========== 代码签名配置汇总 =========="
echo "CODESIGN_IDENTITY: ${CODESIGN_IDENTITY}"
echo "DEVELOPMENT_TEAM: ${DEVELOPMENT_TEAM}"
echo "CODESIGN_KEYCHAIN: ${CODESIGN_KEYCHAIN}"
echo "COCOAPODS_DEVELOPMENT_TEAM: ${COCOAPODS_DEVELOPMENT_TEAM}"
echo "XCODE_DEVELOPMENT_TEAM: ${XCODE_DEVELOPMENT_TEAM}"

# 添加错误处理和回退机制
echo "========== 错误处理和回退机制 =========="

# 检查关键环境变量是否设置
MISSING_VARS=()
if [[ -z "${CODESIGN_IDENTITY}" ]]; then
    MISSING_VARS+=("CODESIGN_IDENTITY")
fi
if [[ -z "${DEVELOPMENT_TEAM}" ]]; then
    MISSING_VARS+=("DEVELOPMENT_TEAM")
fi

if [[ ${#MISSING_VARS[@]} -gt 0 ]]; then
    echo "⚠️ 检测到缺失的环境变量: ${MISSING_VARS[*]}"
    echo "尝试使用默认值..."
    
    # 设置默认值
    export CODESIGN_IDENTITY="${CODESIGN_IDENTITY:-Apple Distribution}"
    export DEVELOPMENT_TEAM="${DEVELOPMENT_TEAM:-36QCPL8SQX}"
    
    echo "✅ 已设置默认值:"
    echo "  CODESIGN_IDENTITY: ${CODESIGN_IDENTITY}"
    echo "  DEVELOPMENT_TEAM: ${DEVELOPMENT_TEAM}"
else
    echo "✅ 所有必要的环境变量已设置"
fi

# 验证 Xcode 环境
echo "验证 Xcode 环境..."
if [[ -d "/Applications/Xcode.app" ]]; then
    echo "✅ Xcode 已安装"
    XCODE_VERSION=$(/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" /Applications/Xcode.app/Contents/Info.plist 2>/dev/null || echo "未知")
    echo "  Xcode 版本: ${XCODE_VERSION}"
else
    echo "❌ Xcode 未安装或路径不正确"
    exit 1
fi

# 验证 Flutter 环境
echo "验证 Flutter 环境..."
if command -v flutter &> /dev/null; then
    echo "✅ Flutter 可用: $(which flutter)"
    FLUTTER_VERSION=$(flutter --version | head -n 1)
    echo "  Flutter 版本: ${FLUTTER_VERSION}"
else
    echo "❌ Flutter 不可用"
    exit 1
fi

# 验证描述文件
echo "检查描述文件..."
echo "检查系统级描述文件目录..."
if [ -d "/Documents/Provisioning/" ]; then
    echo "系统级描述文件目录存在:"
    ls -la "/Documents/Provisioning/"
else
    echo "系统级描述文件目录不存在"
fi

echo "检查 Xcode 默认描述文件目录..."
if [ -d "/Applications/Xcode.app/Contents/Developer/usr/share/provisioning_profiles" ]; then
    echo "Xcode 默认描述文件目录存在:"
    ls -la "/Applications/Xcode.app/Contents/Developer/usr/share/provisioning_profiles"
else
    echo "Xcode 默认描述文件目录不存在"
fi

# 查找所有可能的描述文件位置
echo "搜索所有描述文件..."
find /Library/MobileDevice -name "*.mobileprovision" 2>/dev/null | head -10 || echo "系统目录中未找到描述文件"
find "$HOME/Library/MobileDevice" -name "*.mobileprovision" 2>/dev/null | head -10 || echo "用户目录中未找到描述文件"
find "/Applications/Xcode.app" -name "*.mobileprovision" 2>/dev/null | head -10 || echo "Xcode 中未找到描述文件"

echo "========== 开始 iOS 构建 =========="

# 重新验证 Flutter 环境（防止在 cd 操作后环境变量丢失）
echo "重新验证 Flutter 环境..."
if ! command -v flutter &> /dev/null; then
    echo "❌ Flutter 命令丢失，重新设置环境..."
    
    # 重新设置 Flutter 环境变量
    export PATH="$HOME/flutter/bin:$PATH"
    export PATH="/usr/local/bin:$PATH"
    export PATH="/opt/homebrew/bin:$PATH"
    export PATH="/Applications/flutter/bin:$PATH"
    
    # 再次检查
    if ! command -v flutter &> /dev/null; then
        echo "❌ 无法恢复 Flutter 环境"
        echo "当前 PATH: $PATH"
        exit 1
    else
        echo "✅ Flutter 环境已恢复: $(which flutter)"
    fi
else
    echo "✅ Flutter 命令仍然可用: $(which flutter)"
fi

echo "Flutter 版本: $(flutter --version | head -n 1)"

# 使用指定的导出配置进行打包
echo "========== 开始 Flutter iOS 构建 =========="
echo "构建参数："
echo "  - 配置: ${BUILD_CONFIG}"
echo "  - 导出选项: ${EXPORT_OPTIONS}"
echo "  - 构建名称: ${BUILD_NAME}"
echo "  - 构建编号: ${BUILD_NUMBER}"
echo "  - 目标名称: ${TARGET_NAME}"
echo "  - 网络环境: ${NETENV} -> ${JC_ENV}"
echo "  - DevTool 开关: ${ENABLE_DEVTOOL}"

# 设置 Flutter 构建环境变量
export FLUTTER_SUPPRESS_ANALYTICS=true
export FLUTTER_TARGET_PLATFORM=ios

# 执行 Flutter 构建
if flutter build ipa \
  --profile \
  --export-options-plist="${EXPORT_OPTIONS}" \
  --build-name="${BUILD_NAME}" \
  --build-number="${BUILD_NUMBER}" \
  --dart-define=MSX_LOCAL_BUILD_SEQUENCE="${DISPLAY_BUILD_SEQUENCE}" \
  --dart-define=MSX_PACKAGE_PURPOSE=internal \
  --dart-define=ENABLE_DEVTOOL="${ENABLE_DEVTOOL}" \
  --dart-define=JcEnv="${JC_ENV}"; then
    echo "✅ iOS 构建成功"
else
    echo "❌ iOS 构建失败"
    echo "========== 构建失败诊断 =========="
    
    # 检查环境变量
    echo "代码签名配置:"
    echo "签名模式: 手动签名"
    echo "CODESIGN_IDENTITY: ${CODESIGN_IDENTITY}"
    echo "DEVELOPMENT_TEAM: ${DEVELOPMENT_TEAM}"
    
    # 检查证书状态
    echo ""
    echo "证书状态:"
    CERT_STATUS=$(security find-identity -v -p codesigning 2>/dev/null | grep -E "Apple Distribution: .*\\(${DEVELOPMENT_TEAM}\\)" || echo "")
    if [[ -n "${CERT_STATUS}" ]]; then
        echo "✅ 指定证书存在: ${CERT_STATUS}"
    else
        echo "⚠️ 指定证书状态未知（CI环境限制）"
        echo "尝试获取可用证书列表:"
        security find-identity -v -p codesigning 2>/dev/null | grep -E "(Apple Distribution|Apple Development)" || echo "无法获取证书列表"
    fi
    
    # 建议解决方案
    echo ""
    echo "建议检查:"
    echo "1. 证书是否有效且未过期"
    echo "2. DEVELOPMENT_TEAM 设置是否正确"
    echo "3. ExportOptions.plist 配置是否正确"
    
    exit 1
fi

echo "iOS 构建完成"

echo "========== 准备上传文件 =========="

# 查找生成的 IPA 文件
IPA_DIR="${WORKSPACE}/build/ios/ipa"
IPA_FILE="$(ls -t "${IPA_DIR}"/*.ipa | head -n 1)"

# 生成唯一的 IPA 文件名，避免同时打包时被覆盖
ORIGINAL_IPA_NAME="$(basename "${IPA_FILE}")"
IPA_BASE_NAME="${ORIGINAL_IPA_NAME%.ipa}"
TIMESTAMP=$(date '+%Y%m%d_%H%M%S')
IPA_NAME="${IPA_BASE_NAME}_${BUILD_NUMBER}_${BUILD_NAME}_${TIMESTAMP}.ipa"

echo "原始 IPA 文件名: ${ORIGINAL_IPA_NAME}"
echo "唯一 IPA 文件名: ${IPA_NAME}"

# 重命名 IPA 文件以避免冲突
UNIQUE_IPA_FILE="${WORKSPACE}/${IPA_NAME}"
cp "${IPA_FILE}" "${UNIQUE_IPA_FILE}"
echo "IPA 文件已复制到: ${UNIQUE_IPA_FILE}"

S3_URI="s3://${BUCKET}/${PREFIX}/${IPA_NAME}"

echo "原始 IPA 文件: ${IPA_FILE}"
echo "唯一 IPA 文件: ${UNIQUE_IPA_FILE}"
echo "文件大小: $(du -h "${UNIQUE_IPA_FILE}" | cut -f1)"

echo "========== 上传 IPA 到 S3 =========="

# 上传 IPA 到 S3
echo "上传: ${IPA_NAME} -> ${S3_URI} (region=${REGION})"
aws s3 cp "${UNIQUE_IPA_FILE}" "${S3_URI}" --region "${REGION}"

# 生成下载链接
PUBLIC_URL="https://down.jucoin.online/${PREFIX}/${IPA_NAME}"
SIGNED_URL="$(aws s3 presign "${S3_URI}" --expires-in "${EXPIRES_IN:-604800}" --region "${REGION}")"

echo "PUBLIC_URL=${PUBLIC_URL}"
echo "SIGNED_URL=${SIGNED_URL}"

# 设置 plist 相关变量（为后续的 iOS 可安装 plist 做准备）
PLIST_NAME="${IPA_NAME%.ipa}.plist"
PLIST_URL="https://down.jucoin.online/${PREFIX}/${PLIST_NAME}"
echo "原始 plist 链接: ${PLIST_URL}"


# 为 iOS 设备生成可安装的 plist 内容
echo "========== 生成 iOS 可安装 plist =========="

# 创建 iOS 可安装的 plist 文件（使用直接 IPA 链接，不使用预签名 URL）
IOS_PLIST_NAME="${IPA_NAME%.ipa}_ios_install.plist"
IOS_PLIST_TMP="${WORKSPACE}/${IOS_PLIST_NAME}"

# 使用 Python 生成 iOS 可安装的 plist
if command -v python3 &> /dev/null; then
    echo "使用 Python3 生成 iOS 可安装 plist..."
    
    cat > "${IOS_PLIST_TMP}" << 'PYTHON_SCRIPT'
#!/usr/bin/env python3
import plistlib
import sys

# 获取命令行参数
if len(sys.argv) != 4:
    print("Usage: python3 script.py <ipa_url> <build_name> <output_file>")
    sys.exit(1)

ipa_url = sys.argv[1]
build_name = sys.argv[2]
output_file = sys.argv[3]

# 创建 iOS 可安装的 plist 数据结构
plist_data = {
    'items': [{
        'assets': [
            {
                'kind': 'software-package',
                'url': ipa_url
            },
            {
                'kind': 'display-image',
                'url': 'https://jucoin-apk-s3.s3.ap-southeast-1.amazonaws.com/public-test/app/app_icon.png',
                'needs-shine': False
            },
            {
                'kind': 'full-size-image',
                'url': 'https://jucoin-apk-s3.s3.ap-southeast-1.amazonaws.com/public-test/app/app_icon.png',
                'needs-shine': False
            }
        ],
        'metadata': {
            'bundle-identifier': 'com.aiden',
            'bundle-version': build_name,
            'kind': 'software',
            'platform-identifier': 'com.apple.platform.iphoneos',
            'title': 'JU App'
        }
    }]
}

# 写入 plist 文件
with open(output_file, 'wb') as f:
    plistlib.dump(plist_data, f)

print(f"iOS 可安装 plist 文件已生成: {output_file}")
PYTHON_SCRIPT

    # 使用直接 IPA 链接生成 plist（不使用预签名 URL）
    python3 "${IOS_PLIST_TMP}" "${PUBLIC_URL}" "${BUILD_NAME}" "${IOS_PLIST_TMP}.tmp"
    if [[ $? -eq 0 ]]; then
        mv "${IOS_PLIST_TMP}.tmp" "${IOS_PLIST_TMP}"
        echo "✅ iOS 可安装 plist 生成成功"
    else
        echo "⚠️ Python3 生成失败，使用备用方法..."
        # 备用方法
        cat > "${IOS_PLIST_TMP}" << 'EOF'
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
                    <string>PLACEHOLDER_IPA_URL</string>
                </dict>
                <dict>
                    <key>kind</key>
                    <string>display-image</string>
                    <string>https://jucoin-apk-s3.s3.ap-southeast-1.amazonaws.com/public-test/app/app_icon.png</string>
                    <key>needs-shine</key>
                    <false/>
                </dict>
                <dict>
                    <key>kind</key>
                    <string>full-size-image</string>
                    <string>https://jucoin-apk-s3.s3.ap-southeast-1.amazonaws.com/public-test/app/app_icon.png</string>
                    <key>needs-shine</key>
                    <false/>
                </dict>
            </array>
            <key>metadata</key>
            <dict>
                <key>bundle-identifier</key>
                <string>com.aiden</string>
                <key>bundle-version</key>
                <string>PLACEHOLDER_BUILD_NAME</string>
                <key>kind</key>
                <string>software</string>
                <key>platform-identifier</key>
                <string>com.apple.platform.iphoneos</string>
                <key>title</key>
                <string>JU App</string>
            </dict>
        </dict>
    </array>
</dict>
</plist>
EOF
        
        # 替换占位符（使用直接 IPA 链接）
        sed -i '' "s|PLACEHOLDER_IPA_URL|${PUBLIC_URL}|g" "${IOS_PLIST_TMP}"
        sed -i '' "s|PLACEHOLDER_BUILD_NAME|${BUILD_NAME}|g" "${IOS_PLIST_TMP}"
        echo "✅ 使用备用方法生成 iOS 可安装 plist 成功"
    fi
else
    echo "⚠️ Python3 不可用，使用备用方法..."
    # 使用相同的备用方法
    cat > "${IOS_PLIST_TMP}" << 'EOF'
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
                    <string>PLACEHOLDER_IPA_URL</string>
                </dict>
                <dict>
                    <key>kind</key>
                    <string>display-image</string>
                    <string>https://jucoin-apk-s3.s3.ap-southeast-1.amazonaws.com/public-test/app/app_icon.png</string>
                    <key>needs-shine</key>
                    <false/>
                </dict>
                <dict>
                    <key>kind</key>
                    <string>full-size-image</string>
                    <string>https://jucoin-apk-s3.s3.ap-southeast-1.amazonaws.com/public-test/app/app_icon.png</string>
                    <key>needs-shine</key>
                    <false/>
                </dict>
            </array>
            <key>metadata</key>
            <dict>
                <key>bundle-identifier</key>
                <string>com.aiden</string>
                <key>bundle-version</key>
                <string>PLACEHOLDER_BUILD_NAME</string>
                <key>kind</key>
                <string>software</string>
                <key>platform-identifier</key>
                <string>com.apple.platform.iphoneos</string>
                <key>title</key>
                <string>JU App</string>
            </dict>
        </dict>
    </array>
</dict>
</plist>
EOF
    
    # 替换占位符（使用直接 IPA 链接）
    sed -i '' "s|PLACEHOLDER_IPA_URL|${PUBLIC_URL}|g" "${IOS_PLIST_TMP}"
    sed -i '' "s|PLACEHOLDER_BUILD_NAME|${BUILD_NAME}|g" "${IOS_PLIST_TMP}"
    echo "✅ 使用备用方法生成 iOS 可安装 plist 成功"
fi

# 验证 iOS 可安装 plist 文件格式
echo "验证 iOS 可安装 plist 文件格式..."
if command -v plutil &> /dev/null; then
    if plutil -lint "${IOS_PLIST_TMP}" >/dev/null 2>&1; then
        echo "✅ iOS 可安装 plist 文件格式正确"
    else
        echo "❌ iOS 可安装 plist 文件格式错误"
        plutil -lint "${IOS_PLIST_TMP}" || true
    fi
else
    echo "⚠️ plutil 不可用，跳过格式验证"
fi

# 上传 iOS 可安装 plist 到 S3
echo "上传 iOS 可安装 plist 到 S3..."
IOS_PLIST_S3_KEY="${PREFIX}/${IOS_PLIST_NAME}"
IOS_PLIST_S3_URI="s3://${BUCKET}/${IOS_PLIST_S3_KEY}"

if aws s3 cp "${IOS_PLIST_TMP}" "${IOS_PLIST_S3_URI}" --region "${REGION}" --content-type "application/xml"; then
    echo "✅ iOS 可安装 plist 文件上传成功"
else
    echo "❌ iOS 可安装 plist 文件上传失败"
    aws s3 cp "${IOS_PLIST_TMP}" "${IOS_PLIST_S3_URI}" --region "${REGION}" --content-type "application/xml" 2>&1 || true
fi

# 生成 iOS 可安装 plist 的公共访问链接
IOS_PLIST_URL="https://down.jucoin.online/${PREFIX}/${IOS_PLIST_NAME}"
echo "iOS 可安装 plist 文件已上传: ${IOS_PLIST_URL}"

# 生成 iOS 安装链接（使用 itms-services 协议）
IOS_INSTALL_URL="itms-services://?action=download-manifest&url=${IOS_PLIST_URL}"
echo "iOS 安装链接: ${IOS_INSTALL_URL}"

# 设置二维码内容：优先使用 iOS 安装链接
QR_CONTENT="${IOS_INSTALL_URL:-${IOS_PLIST_URL:-${PLIST_URL:-${SIGNED_URL}}}}"
echo "二维码内容: ${QR_CONTENT}"
echo "二维码类型: ${QR_CONTENT%%://*}"

# 生成二维码 PNG - 改为原来的1/3大小并居中
echo "========== 生成二维码 =========="
QR_SIZE="${QR_SIZE:-67}"
QR_MARGIN="${QR_MARGIN:-2}"
QR_TMP="${WORKSPACE}/ipa_qr_${BUILD_NUMBER}.png"

echo "生成二维码: ${QR_CONTENT} (size=${QR_SIZE}, margin=${QR_MARGIN})"

curl -fsSLG \
  --data-urlencode "data=${QR_CONTENT}" \
  --data "size=${QR_SIZE}x${QR_SIZE}" \
  --data "margin=${QR_MARGIN}" \
  "https://api.qrserver.com/v1/create-qr-code/" \
  -o "${QR_TMP}"

if [[ ! -s "${QR_TMP}" ]]; then
  echo "❌ 二维码生成失败"
  exit 1
fi

echo "✅ 二维码生成成功:"
echo "  • 文件路径: ${QR_TMP}"
echo "  • 文件大小: $(ls -lh "${QR_TMP}" | awk '{print $5}')"
echo "  • 文件类型: $(file "${QR_TMP}" | cut -d: -f2-)"

# 上传二维码到 S3
QR_S3_KEY="${PREFIX}/qrcode/${IPA_NAME%.ipa}_${BUILD_NUMBER}.png"
QR_S3_URI="s3://${BUCKET}/${QR_S3_KEY}"
aws s3 cp "${QR_TMP}" "${QR_S3_URI}" --region "${REGION}"

# 生成二维码的签名外链
QR_URL="$(aws s3 presign "${QR_S3_URI}" --expires-in "${EXPIRES_IN:-604800}" --region "${REGION}")"
echo "二维码已上传: ${QR_URL}"

# 输出所有可用的下载方式
echo "========== 📱 下载方式汇总 =========="
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "🔗 iOS 安装链接: ${IOS_INSTALL_URL}"
echo "📦 IPA 直接下载: ${SIGNED_URL}"
echo "📋 plist 文件: ${IOS_PLIST_URL}"
echo "🖼️ 二维码图片: ${QR_URL}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo ""
echo "💡 iOS 设备安装说明："
echo "  1. 📱 扫描二维码（推荐方式）"
echo "  2. 🔗 点击安装链接"
echo "  3. ⚙️ 在设置中信任开发者证书"
echo ""
echo "🔧 开发者信息："
echo "  • 二维码内容: ${QR_CONTENT}"
echo "  • 二维码类型: ${QR_CONTENT%%://*}"
echo "  • 二维码尺寸: ${QR_SIZE}x${QR_SIZE}px (优化为1/3大小)"
echo ""

echo "========== 发送 Lark 通知 =========="

WEBHOOK_URL="https://open.larksuite.com/open-apis/bot/v2/hook/58ed0984-c40c-40b5-8f58-fb6a5e423295"

# Jenkins 环境变量
JOB_NAME=${JOB_NAME:-""}
BUILD_NUMBER=${BUILD_NUMBER:-""}
EXECUTOR_NAME=${EXECUTOR_NAME:-""}
BUILD_URL=${BUILD_URL:-""}

# 获取仓库信息
pushd "$WORKSPACE" >/dev/null
FLUTTER_BRANCH=${FLUTTER_BRANCH:-$(git rev-parse --abbrev-ref HEAD)}
FLUTTER_COMMIT_ID=$(git rev-parse --short=8 HEAD)
FLUTTER_COMMIT_MESSAGE=$(git log -1 --pretty=%B | head -n 1)
popd >/dev/null

# Lark 应用凭证
LARK_APP_ID="cli_a814c5be1a79d02f"
LARK_APP_SECRET="L1B4z9xunlDbFG9MIfxgec2IQVLF2c2f"

# Jenkins 可填写参数
LARK_AT_EMAILS="${LARK_AT_EMAILS:-}"
REMARK="${REMARK:-}"

# 获取 Lark 访问令牌
TENANT_TOKEN=""
if [[ -n "${LARK_APP_ID}" && -n "${LARK_APP_SECRET}" ]]; then
  _token_resp=$(curl -sS -X POST "https://open.larksuite.com/open-apis/auth/v3/tenant_access_token/internal" \
    -H "Content-Type: application/json" \
    -d "{\"app_id\":\"${LARK_APP_ID}\",\"app_secret\":\"${LARK_APP_SECRET}\"}")
  TENANT_TOKEN=$(echo "$_token_resp" | jq -r '.tenant_access_token // empty')
fi

# 处理邮箱@功能
AT_MD=""
if [[ -n "${LARK_AT_EMAILS}" && -n "${TENANT_TOKEN}" ]]; then
  EMAILS_JSON=$(printf '%s' "$LARK_AT_EMAILS" | tr ',' '\n' | sed '/^$/d' | jq -R -s 'split("\n")')
  _user_resp=$(curl -sS -X POST 'https://open.larksuite.com/open-apis/contact/v3/users/batch_get_id' \
    -H "Authorization: Bearer ${TENANT_TOKEN}" \
    -H "Content-Type: application/json" \
    -d "$(jq -n --argjson emails "$EMAILS_JSON" '{emails:$emails}')")
  while IFS= read -r oid; do
    [[ -n "$oid" ]] && AT_MD+="<at id=${oid}></at> "
  done < <(echo "$_user_resp" | jq -r '.data.user_list[]?.user_id // empty')
fi

# 上传二维码图片到 Lark
LARK_IMG_KEY=""
if [[ -n "${TENANT_TOKEN}" ]]; then
  echo "正在上传二维码图片到 Lark..."
  echo "二维码文件信息:"
  echo "  • 文件路径: ${QR_TMP}"
  echo "  • 文件存在: $([ -f "${QR_TMP}" ] && echo "✅ 是" || echo "❌ 否")"
  echo "  • 文件大小: $([ -f "${QR_TMP}" ] && ls -lh "${QR_TMP}" | awk '{print $5}' || echo "未知")"
  
  _img_resp=$(curl -sS -X POST "https://open.larksuite.com/open-apis/im/v1/images" \
    -H "Authorization: Bearer ${TENANT_TOKEN}" \
    -F "image_type=message" \
    -F "image=@${QR_TMP}")
  
  echo "Lark图片上传响应: $_img_resp"
  LARK_IMG_KEY=$(echo "$_img_resp" | jq -r '.data.image_key // empty')
  
  if [[ -n "${LARK_IMG_KEY}" ]]; then
    echo "✅ 二维码图片上传成功，Lark图片Key: ${LARK_IMG_KEY}"
  else
    echo "⚠️ 二维码图片上传失败，将使用链接方式显示"
    echo "响应详情: $_img_resp"
    echo "错误信息: $(echo "$_img_resp" | jq -r '.msg // empty' 2>/dev/null || echo '未知错误')"
  fi
else
  echo "⚠️ 未配置TENANT_TOKEN，跳过二维码图片上传"
  echo "TENANT_TOKEN状态: $([ -n "${TENANT_TOKEN}" ] && echo "已设置" || echo "未设置")"
fi

echo "最终LARK_IMG_KEY值: '${LARK_IMG_KEY}'"

# 计算构建耗时（在Lark通知之前计算）
BUILD_END_TIME=$(date +%s)
BUILD_DURATION=$((BUILD_END_TIME - BUILD_START_TIME))
BUILD_DURATION_MINUTES=$((BUILD_DURATION / 60))
BUILD_DURATION_SECONDS=$((BUILD_DURATION % 60))
BUILD_DURATION_READABLE="${BUILD_DURATION_MINUTES}分${BUILD_DURATION_SECONDS}秒"

# ===================== 卡片 JSON（column_set 压缩展示二维码） =====================
CARD_JSON=$(
  jq -n \
    --arg job "$JOB_NAME" \
    --arg buildNum "$BUILD_NUMBER" \
    --arg appVersion "${BUILD_NAME}.${DISPLAY_BUILD_SEQUENCE}(${BUILD_NUMBER})" \
    --arg executor "$EXECUTOR_NAME" \
    --arg buildUrl "$BUILD_URL" \
    --arg flutterBranch "$FLUTTER_BRANCH" \
    --arg flutterCommit "$FLUTTER_COMMIT_ID" \
    --arg flutterMsg "$FLUTTER_COMMIT_MESSAGE" \
    --arg signedUrl "$SIGNED_URL" \
    --arg qrUrl "$QR_URL" \
    --arg atMd "${AT_MD:-}" \
    --arg remark "${REMARK:-}" \
    --arg imgKey "${LARK_IMG_KEY:-}" \
    --arg buildDuration "$BUILD_DURATION_READABLE" \
    '
      [
        {
          tag: "div",
          text: {
            tag: "lark_md",
            content: ("**🚀 构建成功**  \n版本: `"+$appVersion+"`  \n任务: `"+$job+"` #"+$buildNum+"  \n触发人: `"+$executor+"`  \n⏱️ 耗时: "+$buildDuration+"  \n[🔗 构建链接]("+$buildUrl+")")
          }
        },
        { tag: "hr" },
        {
          tag: "div",
          text: {
            tag: "lark_md",
            content: ("**Flutter**  \n分支: `"+$flutterBranch+"`  \nCommit: `"+$flutterCommit+"`  \nMessage: "+$flutterMsg)
          }
        },
        { tag: "hr" },
        {
          tag: "div",
          text: {
            tag: "lark_md",
            content: ("[🔗 下载链接]("+$signedUrl+")\n\n[🔗 二维码]("+$qrUrl+")\n")
          }
        }
      ] as $base
      |
      (if ($imgKey|length) > 0
        then $base + [
          {
            tag: "column_set",
            flex_mode: "none",
            columns: [
              { tag: "column", width: "weighted", weight: 2, elements: [] },
              {
                tag: "column",
                width: "weighted",
                weight: 1,
                elements: [
                  { tag: "img", img_key: $imgKey, alt: { tag: "plain_text", content: "二维码" } }
                ]
              },
              { tag: "column", width: "weighted", weight: 2, elements: [] }
            ]
          }
        ]
        else $base
       end) as $withImg
      |
      (if ($atMd|length) > 0
        then $withImg + [ { tag: "div", text: { tag: "lark_md", content: $atMd } } ]
        else $withImg
       end) as $withAt
      |
      (if ($remark|length) > 0
        then $withAt + [ { tag: "div", text: { tag: "lark_md", content: ("**备注**  \n"+$remark) } } ]
        else $withAt
       end) as $elements
      |
      {
        msg_type: "interactive",
        card: {
          config: { wide_screen_mode: true },
          elements: $elements,
          header: {
            template: "green",
            title: { tag: "plain_text", content: "Jenkins 构建信息" }
          }
        }
      }
    '
)

# 发送通知
echo "正在发送Lark通知..."
echo "二维码状态检查:"
echo "  • LARK_IMG_KEY: '${LARK_IMG_KEY}'"
echo "  • 二维码文件: ${QR_TMP}"
echo "  • 二维码URL: ${QR_URL}"
echo "  • TENANT_TOKEN: $([ -n "${TENANT_TOKEN}" ] && echo "已设置" || echo "未设置")"

echo "通知内容预览:"
echo "$CARD_JSON" | jq '.' 2>/dev/null || echo "$CARD_JSON"

resp=$(curl -sS -X POST "$WEBHOOK_URL" \
  -H "Content-Type: application/json" \
  -d "$CARD_JSON")

echo "Lark通知发送响应:"
echo "$resp"

# 验证发送结果
code=$(echo "$resp" | jq -r '.code // empty' 2>/dev/null || true)
if [[ -n "${code:-}" && "$code" != "0" ]]; then
  echo "发送失败，code=$code，响应：$resp" >&2
  exit 1
fi

# 计算构建耗时
BUILD_END_TIME=$(date +%s)
BUILD_DURATION=$((BUILD_END_TIME - BUILD_START_TIME))
BUILD_DURATION_MINUTES=$((BUILD_DURATION / 60))
BUILD_DURATION_SECONDS=$((BUILD_DURATION % 60))

echo "========== 🎉 iOS 构建完成 =========="
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "📱 应用信息:"
echo "  • 文件名称: ${IPA_NAME}"
echo "  • 构建编号: ${BUILD_NUMBER}"
echo "  • 开始时间: ${BUILD_START_READABLE}"
echo "  • 完成时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo "  • 总计耗时: ${BUILD_DURATION_MINUTES}分${BUILD_DURATION_SECONDS}秒 (${BUILD_DURATION}秒)"
echo ""
echo "🔗 下载链接:"
echo "  • iOS 安装: ${IOS_INSTALL_URL}"
echo "  • 二维码: ${QR_URL}"
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
echo "✅ 构建流程已成功完成！"

# 清理临时文件
echo "========== 🧹 清理临时文件 =========="
if [[ -f "${UNIQUE_IPA_FILE}" ]]; then
    echo "清理临时 IPA 文件: ${UNIQUE_IPA_FILE}"
    rm -f "${UNIQUE_IPA_FILE}"
    echo "✅ 临时文件清理完成"
else
    echo "⚠️ 临时 IPA 文件不存在，跳过清理"
fi

# 显示最终文件信息
echo "========== 📋 最终文件信息 =========="
echo "⏱️  构建耗时: ${BUILD_DURATION_MINUTES}分${BUILD_DURATION_SECONDS}秒 (${BUILD_DURATION}秒)"
echo "🕐 开始时间: ${BUILD_START_READABLE}"
echo "🕐 完成时间: $(date '+%Y-%m-%d %H:%M:%S')"
echo ""
echo "📁 文件信息:"
echo "S3 存储位置: ${S3_URI}"
echo "公共访问链接: ${PUBLIC_URL}"
echo "预签名下载链接: ${SIGNED_URL}"
echo "iOS 安装链接: ${IOS_INSTALL_URL}"
echo "二维码图片: ${QR_URL}"
