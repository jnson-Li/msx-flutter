这是一个非常自动化的需求，完全可以通过编写一个 Shell 脚本来实现。

但是，要实现“先禁用、后上传”，你需要**做一次（且仅需一次）Xcode 的配置修改**，让 Xcode 里的脚本能够“听懂”外部命令的指挥。

以下是完整的解决方案，分为 **准备工作** 和 **自动化脚本** 两部分。

---

### 第一步：准备工作（一次性修改 Xcode）

我们需要修改 Xcode 中的 Run Script，让它支持通过环境变量跳过执行。

1.  打开 `ios/Runner.xcworkspace`。
2.  进入 **Build Phases** -> 找到 **Crashlytics** 的 Run Script（通常是 `"${PODS_ROOT}/FirebaseCrashlytics/run"`）。
3.  将其修改为以下逻辑（**复制并替换原有脚本**）：

```bash
# 检查是否存在环境变量 SKIP_CRASHLYTICS
if [ "$SKIP_CRASHLYTICS" = "true" ]; then
  echo "⚠️检测到 SKIP_CRASHLYTICS 变量，跳过 Crashlytics 自动上传..."
  exit 0
fi

# 原有的脚本命令 (确保路径对)
"${PODS_ROOT}/FirebaseCrashlytics/run"
```

**原理**：这样修改后，正常点击 Xcode 的 Run 按钮时，脚本照常执行；但我们在命令行构建时，只要传入 `SKIP_CRASHLYTICS=true`，它就会乖乖跳过，从而避免报错。

---

### 第二步：编写自动化脚本

在你的 Flutter 项目根目录下创建一个文件，比如叫 `build_and_upload.sh`。

**前提条件**：
你需要安装 `flutterfire` CLI 工具来处理 Dart 混淆文件的上传。
```bash
dart pub global activate flutterfire_cli
```

**脚本内容（build_and_upload.sh）：**

```bash
#!/bin/bash

# ================= 配置区域 =================
# 输出的调试信息目录
DEBUG_INFO_PATH="./debug_info"
# GoogleService-Info.plist 的路径
PLIST_PATH="ios/Runner/GoogleService-Info.plist"
# 你的 iOS Bundle ID (如果不填，flutterfire 可能会提示选择)
BUNDLE_ID="com.your.company.app"
# ===========================================

echo "🚀 开始构建 IPA (Obfuscated)..."

# 1. 设置环境变量跳过 Xcode 中的 Crashlytics 脚本，并执行构建
export SKIP_CRASHLYTICS=true
flutter build ipa --release --obfuscate --split-debug-info=$DEBUG_INFO_PATH

# 检查构建是否成功
if [ $? -ne 0 ]; then
    echo "❌ 构建失败，终止脚本。"
    exit 1
fi

echo "✅ 构建成功！准备上传符号文件..."

# 定义相关路径
ARCHIVE_PATH="build/ios/archive/Runner.xcarchive"
DSYM_PATH="$ARCHIVE_PATH/dSYMs/Runner.app.dSYM"
UPLOAD_TOOL_PATH="./ios/Pods/FirebaseCrashlytics/upload-symbols"

# 检查 upload-symbols 工具是否存在
if [ ! -f "$UPLOAD_TOOL_PATH" ]; then
    echo "⚠️ 找不到 Firebase upload-symbols 工具，尝试在 Pods 目录搜索..."
    UPLOAD_TOOL_PATH=$(find ios/Pods -name upload-symbols | head -n 1)
fi

# 2. 上传 iOS 原生 dSYM (解决原生层崩溃符号化)
if [ -d "$DSYM_PATH" ]; then
    echo "📤 正在上传 iOS 原生 dSYM..."
    $UPLOAD_TOOL_PATH -gsp $PLIST_PATH -p ios "$DSYM_PATH"
    echo "✅ iOS dSYM 上传完成。"
else
    echo "⚠️ 未找到 dSYM 文件: $DSYM_PATH"
fi

# 3. 上传 Flutter 混淆符号 (解决 Dart 层崩溃符号化)
# 注意：这需要 flutterfire_cli
echo "📤 正在上传 Flutter 混淆符号 (Dart symbols)..."

# 检查 flutterfire 是否安装
if ! command -v flutterfire &> /dev/null; then
    echo "❌ 未找到 flutterfire 命令。请运行: dart pub global activate flutterfire_cli"
    exit 1
fi

# 执行上传
flutterfire upload-crashlytics-symbols \
  --upload-symbols-script-path="$UPLOAD_TOOL_PATH" \
  --debug-symbols-path="$DEBUG_INFO_PATH" \
  --ios-bundle-id="$BUNDLE_ID" \
  --platform=ios

echo "🎉 所有步骤完成！IPA 已生成且符号表已上传。"
```

---

### 第三步：如何使用
#
#1.  **保存脚本**：将上面的代码保存为 `build_and_upload.sh`。
#2.  **赋予权限**：在终端运行 `chmod +x build_and_upload.sh`。
#3.  **运行**：
#    ```bash
#    ./build_and_upload.sh
#    ```
#
#### 脚本实现了什么？
#
#1.  **自动规避报错**：通过 `export SKIP_CRASHLYTICS=true`，让 Xcode 在构建阶段**不执行**上传脚本，从而绕过“不支持混淆上传”的报错。
#2.  **自动定位 dSYM**：构建完成后，自动去 `build/ios/archive/...` 下面找刚生成的原生 dSYM 文件。
#3.  **自动定位 upload-symbols**：自动去 `ios/Pods` 目录里找 Firebase 提供的上传工具。
#4.  **双重上传**：
#    *   调用 Firebase 原生工具上传 `dSYM`（解决 iOS 系统层堆栈）。
#    *   调用 `flutterfire` 上传 `debug_info`（解决 Dart 业务层堆栈）。
#
#这样你就拥有了一个一键发布的流程，既享受了代码混淆的安全性，又保证了线上监控的可读性。