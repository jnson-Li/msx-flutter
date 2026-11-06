# Fastlane 团队环境安装与双端打包说明

本文用于指导团队成员在 `flutter_jc` 项目中安装 Fastlane 环境，并分别打包 iOS IPA、Android 内部分发 APK 和 Google Play AAB。

## 发版打包

以下命令均在项目根目录执行，目标环境为 `prd`。

### iOS Store

```bash
bundle exec fastlane ios_store netenv:prd
```

本地执行会使用 `Store` scheme 和 `Release-Store` 配置构建真正的商店 IPA，并在 macOS 上打开产物目录；不会自动上传 TestFlight。需要上传内测 `Release` 时，在 GitLab CI 的 `ios_store_testflight` 手动任务执行，任务只在 `main` 分支和 tag 流水线显示，构建后上传 TestFlight，不加入外部分组。

产物目录：`build/ios/ipa/`。

### Android 正式包

```bash
bundle exec fastlane android_store netenv:prd
```

使用 `MSXProPlay` flavor 和 Release 构建**无签名 AAB**，包名为 `com.msx.exapp`，强制开启 R8、资源压缩和 Dart 混淆。也可继续执行 `bundle exec fastlane android netenv:prd`，两种命令进入同一 Store 构建分支。本地成功后打开成套产物目录，不自动上传 Google Play、FIR 或发送 Lark 通知。

产物与符号目录：`artifacts/android-store/MSXProPlay/<构建号及唯一后缀>/`，包体为 `MSXPro-<版本号>.aab`。原始 AAB 也会保留在 `build/app/outputs/bundle/`。

生产环境的**正式签名 APK**使用独立入口：

```bash
bundle exec fastlane android_apk
```

APK 使用已接入的 Expo JKS，产物与符号位于 `artifacts/android-apk/MSXProPlay/<构建号及唯一后缀>/`，包体为 `MSXPro-<版本号>.apk`。两个入口均关闭 DevTool。AAB 拒绝 `unsigned:false`，APK 拒绝 `unsigned:true`，不会因安装了签名文件而把 AAB 改成签名包。

## 快速开始：常用 6 个打包命令

以下命令均在项目根目录执行。首次使用前，请完成 `fvm install`、依赖安装、iOS `pod install`，并在项目外配置 `FIR_API_TOKEN` 或 App Store Connect 凭据。

### Android：构建并上传 FIR

```bash
# 测试环境：MSXTest internal，arm64-v8a，上传 FIR
bundle exec fastlane android_test_release_fir netenv:test upload_fir:true

# 预发环境：MSXTest release，arm64-v8a，上传 FIR
bundle exec fastlane android_test_release_fir netenv:pre upload_fir:true
```

### iOS：构建 Release Ad Hoc 并上传 FIR

```bash
# 测试环境
bundle exec fastlane ios_test_release_fir netenv:test

# 预发环境
bundle exec fastlane ios_test_release_fir netenv:pre
```

### iOS：Ad Hoc 构建并上传 TestFlight

```bash
# 测试环境
bundle exec fastlane ios netenv:test upload_testflight:true

# 预发环境
bundle exec fastlane ios netenv:pre upload_testflight:true
```

规则说明：

- Android 使用 `android_test_release_fir` lane，默认开启 `split_per_abi:true`；只有显式传入 `upload_fir:true` 才上传 FIR。
- iOS `ios` lane 未指定 `upload_testflight:true` 时，默认上传 FIR；指定 `upload_testflight:true` 后上传 TestFlight，不上传 FIR。
- 六个本地命令在 macOS 上完成后会自动打开安装包目录。
- Android 只生成/上传 `arm64-v8a` 架构产物；iOS 真机包使用 `arm64` 架构。
- Android 产物目录通常为 `build/app/outputs/apk/MSXTest/internal/` 或 `build/app/outputs/flutter-apk/`；iOS 产物目录为 `build/ios/ipa/`。
- 测试环境和预发环境由 `netenv:test`、`netenv:pre` 控制，不要省略环境参数。

### FIR Token 配置

本地 FIR 上传从项目外的私密文件读取 Token：

```bash
mkdir -p ~/.config/msx-fastlane
chmod 700 ~/.config/msx-fastlane
touch ~/.config/msx-fastlane/appstore-connect.env
chmod 600 ~/.config/msx-fastlane/appstore-connect.env
```

写入以下内容，不要提交到 Git：

```dotenv
FIR_API_TOKEN=你的FIR_API_TOKEN
```

### 指定版本号和构建号

iOS 和 Android 都支持追加构建参数，默认构建号统一为 10 位 Unix 秒级时间戳。第四段展示序号独立于原生构建号；本地 `ios_store` 不生成第四段，仅显示三段版本号和括号内的原生构建号。

```bash
build_name:1.10.1 build_number:1791871506
```

例如：

```bash
bundle exec fastlane ios netenv:test build_name:1.10.1 build_number:1791871506
bundle exec fastlane android netenv:test build_type:internal build_name:1.10.1 build_number:1791871506
```

### 上传到 S3（可选）

构建成功后，如需上传 S3，在命令末尾增加 `upload_s3:true`：

```bash
bundle exec fastlane ios netenv:test upload_s3:true
bundle exec fastlane android netenv:pre build_type:internal upload_s3:true
```

### iOS CI TestFlight 上传凭据

CI 上传和本地 `ios_store` 均需要配置 `APP_STORE_CONNECT_KEY_ID`、`APP_STORE_CONNECT_ISSUER_ID` 和 `APP_STORE_CONNECT_API_KEY_BASE64`。本地可放在现有私密环境文件中，不写入仓库。本地 Store（含 development 验证模式）在编译前查询正式应用最近上传的 iOS TestFlight 构建，不限定营销版本；本次构建号必须严格大于远端，否则退出。查询失败、凭据缺失或远端构建号无效同样退出；无历史包按 0 处理。本地仍只生成 IPA，不自动上传。CI 默认使用当前 Unix 秒级时间戳，不预查远端，上传时由 App Store Connect 最终校验；同秒构建、时钟异常和显式覆盖仍可能冲突。

## 1. 适用范围

- Flutter：已安装，项目版本为 3.38.10，由 FVM 管理
- Dart：随 Flutter 3.38.10 使用
- Ruby：已安装
- CocoaPods：已安装
- Android：JDK 17、Android SDK、项目自带 Gradle Wrapper
- iOS：macOS、Xcode、CocoaPods、有效的 Apple Developer 签名证书和描述文件
- Fastlane：通过项目 `Gemfile` 和 `bundle exec` 运行，避免团队成员使用不同版本

所有命令均应在项目根目录执行：

```bash
cd /path/to/flutter_jc
```

请将 `/path/to/flutter_jc` 替换为本机项目根目录，不要直接复制本机绝对路径到团队文档或提交记录中。

## 2. 环境检查

### 2.1 检查基础工具

项目已要求预先安装 Ruby、Flutter 和 CocoaPods。请先确认命令可用：

```bash
ruby -v
flutter --version
pod --version
```

项目实际 Flutter 版本由 FVM 控制，后续项目命令统一使用 FVM 版本。

确认 FVM：

```bash
dart pub global activate fvm
fvm --version
```

确认 Xcode 命令行工具：

```bash
xcodebuild -version
```

Android 环境需要确认：

```bash
java -version
adb version
```

Java 主版本必须为 17。若使用 Android Studio，可在其 SDK Manager 中安装项目所需的 Android SDK 和构建工具。

### 2.2 检查项目锁定的 Flutter SDK

项目根目录的 `.fvmrc` 已指定 Flutter 3.38.10：

```bash
fvm install
fvm use 3.38.10
fvm flutter --version
```

输出版本应为 Flutter 3.38.10。之后项目内 Flutter、Dart 命令统一使用 `fvm flutter` 或 `fvm dart`。

## 3. Fastlane 安装与项目初始化

### 3.1 安装项目 Ruby 依赖和 Fastlane

项目 `Gemfile` 已声明 Fastlane 和 CocoaPods 依赖，在项目根目录执行：

期待 Ruby 3.3.x（项目当前锁定 3.3.6）和 Bundler 2.6.9。

```bash
rbenv install 3.3.6
rbenv local 3.3.6
gem install bundler -v 2.6.9 --no-document
bundle config set path vendor/bundle
bundle _2.6.9_ install
bundle exec fastlane --version
```

项目根目录的 `.ruby-version` 用于让 rbenv 自动选择 Ruby 3.3.6；`Gemfile.lock` 的 `BUNDLED WITH` 与 CI 统一为 2.6.9。不要使用系统 Ruby 或 Ruby 4.x 直接执行项目打包命令。

以后不要直接使用全局 `fastlane`，统一使用：

```bash
bundle exec fastlane <platform> <options>
```

原因：`bundle exec` 会按照项目 `Gemfile` 和 `Gemfile.lock` 选择项目声明的 Fastlane、插件及 Ruby Gem 版本，避免使用每个人电脑上不同的全局 Fastlane 版本。这样可以减少本地与 CI 的行为差异，也能避免插件版本不兼容、参数解析差异和 CocoaPods/Ruby 环境串用等问题。

如果 CocoaPods 报 Ruby 版本不一致，先确认 Bundler 使用的 Ruby：

```bash
which ruby
ruby -v
which pod
bundle exec pod --version
```

再在当前 Ruby 环境中重新执行：

```bash
bundle install
cd ios && pod install
```

### 3.2 通用项目初始化

首次拉取代码或依赖变更后执行：

```bash
fvm flutter pub get
```

iOS 首次构建前执行：

```bash
cd ios && pod install
```

检查 Fastlane 配置是否可以加载：

```bash
bundle exec fastlane lanes
```

当前主要 lane：

| Lane | 用途 |
|---|---|
| `ios` | 构建 iOS IPA，默认 Profile + Ad Hoc；未指定 `upload_testflight:true` 时默认上传 FIR |
| `ios_store` | 本地构建 iOS Store IPA；CI 构建后上传 TestFlight |
| `android` | 正式默认输出无签名 AAB，`format:apk` 输出正式签名 APK；内部包仍输出 APK |
| `android_store` | 正式无签名 AAB 快捷入口，保留源码同步、优化和符号归档 |
| `android_apk` | 生产 Release 正式签名 APK，优化并归档符号 |
| `android_test_release_fir` | 构建测试/预发 arm64-v8a 包；FIR 上传需显式传 `upload_fir:true` |

网络环境参数支持：`develop`、`test`、`pre`、`prd`。`ios` 和 `android` 未传入时默认使用 `test`，`ios_store` 未传入时默认使用 `prd`；团队打包时建议始终显式指定 `netenv`。

## 4. iOS 打包

### 4.1 签名准备

iOS 打包必须在 macOS 上完成。打包电脑需要具备：

1. 已登录有权限的 Apple Developer 账号。
2. Team ID：开发 / Ad Hoc / CI TestFlight 使用内测团队 `36QCPL8SQX`；本地 `Release-Store` 提审使用独立商店团队 `T976SHD946`。
3. Bundle ID：内测和 CI TestFlight 使用 `com.dac.msx`；本地 Store 提审使用 `com.msxfintech.msxex`。两者使用各自团队的 App Store Connect 描述文件，不能用 Ad Hoc 描述文件替代。
4. Apple Distribution 证书。
5. 与项目匹配的 Ad Hoc 描述文件 `com.dac.msx AdHoc.mobileprovision`（内部 Name 为 `com.dac.msx AdHoc`，需包含 Associated Domains 权限）。
6. 描述文件包含待安装测试设备的 UDID。

证书和描述文件由项目负责人或 iOS 管理员统一分发。不要把证书私钥、Provisioning Profile、Apple API Key 或密码提交到 Git。

检查本机签名身份：

```bash
security find-identity -v -p codesigning
```

如果没有有效的 Apple Distribution 身份，Fastlane 不能替代证书配置，需要先在 Xcode 或 Apple Developer 后台完成签名配置。

### 4.2 默认测试环境 Ad Hoc 打包并上传 FIR

```bash
bundle exec fastlane ios netenv:test
```

`ios` 未指定 `upload_testflight:true` 时，构建完成后默认调用 `scripts/upload_fir.sh` 上传 FIR；在本地 macOS 上还会自动打开 `build/ios/ipa` 目录。只构建不上传时显式关闭：

```bash
bundle exec fastlane ios netenv:test upload_fir:false
```

该命令等价于以下构建意图：

```bash
fvm flutter build ipa \
  --profile \
  --export-options-plist=ios/ExportOptionsDev.plist \
  --dart-define=MSXEnv=test \
  --dart-define=ENABLE_DEVTOOL=true
```

### 4.3 iOS Store 发布包

本地使用 `Store` scheme 和 `Release-Store` 配置生成 IPA，不上传 TestFlight：

```bash
bundle exec fastlane ios_store netenv:prd
```

本地关于页显示如 `1.10.1(1792775250)`，不读取或递增 `.msx_local_build_sequence`。构建前仍检查工作区是否干净并拉取当前分支的 upstream；Xcode 构建号在构建期间临时写入，成功或失败均恢复原工程，因此重复执行本地 Store 打包不会再因展示计数和 Xcode 构建号留下改动。既有的其他工作区改动仍需先处理。Ad Hoc 和 CI 展示规则保持原状。

CI 通过 `ios_store_testflight` 手动任务构建并上传内测应用 TestFlight：使用内测 `Release`、`ios/ExportOptionsTestFlight.plist`、Team `36QCPL8SQX` 和 Bundle ID `com.dac.msx`，DevTool 默认开启，也可通过 `enable_devtool:true/false` 覆盖。TestFlight 使用 App Store Connect 上传方式，但包用途仍为 internal。CI 从 `IOS_TESTFLIGHT_PROFILE_BASE64` 解码 TestFlight 专用描述文件到 `testflight-profile.plist`；分发证书和 App Store Connect API Key 也必须匹配这套内测身份。签名检查只处理 `Release`。

本地 `ios_store` 继续使用 `Store` scheme / `Release-Store`、`ios/ExportOptionsAppStore.plist`、Team `T976SHD946` 和 Bundle ID `com.msxfintech.msxex`，生成独立商店提审 IPA。CI TestFlight 不修改这一配置。

需要在本机用开发签名验证 Store 配置的编译、归档与开发 IPA 导出时，执行：

```bash
bundle exec fastlane ios_store netenv:prd signing_mode:development
```

该模式保持 `--release`、`Store` scheme、生产业务配置及 Store Bundle ID，临时将导出方式切换为 `debugging`，从本机动态匹配相同 Team 和 App ID 的开发描述文件，以及带私钥的开发证书。开发描述文件必须未过期且包含测试设备；其他 App ID 的描述文件不能替代。导出后成功或失败都会恢复工程签名设置，源 Store 导出配置不变，非 Store 构建配置不受影响。

开发验证 IPA 仅可用于对应已注册设备，不能上传 App Store 或 TestFlight；CI 会拒绝此模式。不传 `signing_mode` 或指定 `signing_mode:distribution` 时，继续使用正式分发签名流程。该命令不会自动创建或下载 Apple 签名材料。

### 4.4 生产环境内测包上传 TestFlight

GitLab CI 的 `ios_store_testflight` 手动任务使用内测团队和 `Release` 构建生产环境内测包，再上传 TestFlight；该任务在 `main` 分支和 tag 流水线显示，不加入外部分组。CI 需要配置 App Store Connect API 凭据。真正的 Store 发布包只由本地 `bundle exec fastlane ios_store netenv:prd` 使用 `Release-Store` 构建，不在此任务中生成。

### 4.5 外部测试分组 TestFlight 打包

GitLab CI 提供独立任务 `ios_test_adhoc_testflight_public`。该任务沿用 Ad Hoc 签名，上传后等待 App Store Connect 处理完成，并自动加入外部测试分组“外部测试分组”，同时通知该分组测试人员。

使用前需要：

- App Store Connect 中已创建名称完全一致的外部测试分组：`外部测试分组`。
- CI 已配置 `APP_STORE_CONNECT_KEY_ID`、`APP_STORE_CONNECT_ISSUER_ID` 和 `APP_STORE_CONNECT_API_KEY_BASE64`。
- 该 Build 已满足 Apple 外部测试审核要求；自动加入分组不会绕过 Beta App Review。

在 GitLab Pipeline 页面手动启动：

```text
ios_test_adhoc_testflight_public
```

普通任务 `ios_test_adhoc_testflight` 不会自动加入外部测试分组，避免误将每个测试包发布给外部用户。

### 4.5 Ad Hoc 与 TestFlight 的选择

- 需要快速发给已登记设备安装、验证当前开发功能并上传 FIR：使用 `bundle exec fastlane ios netenv:test`。
- 只生成 Ad Hoc 包、不上传 FIR：使用 `bundle exec fastlane ios netenv:test upload_fir:false`。
- 需要沿用 Ad Hoc 签名并在构建后上传 TestFlight：使用 `bundle exec fastlane ios netenv:test upload_testflight:true`。
- 需要构建生产环境内测 Release 并由 CI 上传 TestFlight：使用 `ios_store_testflight`；真正的 Store 发布包由 `bundle exec fastlane ios_store netenv:prd` 使用 `Release-Store` 生成。
- `ios` lane 使用内测 `Release` 或 Ad Hoc `Profile`，并可通过 `netenv` 切换业务环境；`upload_testflight:true` 时改用内测 App Store Connect 描述文件上传 TestFlight，仍保持 internal 包用途。只有 `ios_store` 使用商店 App Store 导出配置和 `Release-Store`。
- 同一个 `netenv:test` 只控制 Flutter 连接的后台环境，不代表分发渠道是“测试包”或“正式包”。分发渠道由 lane、签名和导出配置决定。

产物位于：

```text
build/ios/ipa/*.ipa
```

### 4.6 指定网络环境、版本号或 Release 配置

```bash
# 预发布环境
bundle exec fastlane ios netenv:pre

# Release 配置
bundle exec fastlane ios netenv:test build_config:Release

# 指定展示版本和构建号
bundle exec fastlane ios netenv:test build_name:1.10.1 build_number:1791871506

```

`netenv` 会转换为 Flutter 的 `--dart-define=MSXEnv=...`。内测 `Release` 和 Ad Hoc 包默认开启 DevTool，可用 `enable_devtool:false` 关闭；只有 `Release-Store` 正式商店包固定关闭 DevTool。iOS 最低支持版本当前为 iOS 15，若修改原生工程配置，需同步验证 TestFlight/Ad Hoc 安装。

### 4.7 iOS Firebase 配置与初始化

Firebase SDK 已由 Flutter 的 `firebase_core`、Analytics、Crashlytics 和 Performance 插件通过 CocoaPods 接入，无需额外重复添加另一套原生 SDK。

| 安装身份 | Firebase 项目 | 配置源文件 |
| --- | --- | --- |
| 内测 `com.dac.msx`（Debug / Profile / Release） | `coinvex2026` | `ios/MSX/GoogleService-Info.plist` |
| 正式 `com.msxfintech.msxex`（Release-Store） | `msxmsx`，与 Android 正式版一致 | `ios/MSX/Firebase/Store/GoogleService-Info.plist` |

Xcode 的 `Copy Firebase Configuration` 阶段按最终 `PRODUCT_BUNDLE_IDENTIFIER` 选择配置，通过 `scripts/copy_ios_firebase_config.rb` 验证必填字段及 Bundle ID 后，复制为 App 包内唯一的 `GoogleService-Info.plist`。每次构建都会重新选择，避免切换内测和 Store 后残留上一份配置；缺失、损坏、身份不匹配及未知 Bundle ID 均明确失败，不回退到另一套 Firebase。

`lib/main.dart` 中现有的 `await Firebase.initializeApp()` 读取各平台随包配置并创建默认实例，随后设置 Crashlytics；原生 AppDelegate 无需重复 `configure()`。Firebase 应用身份不随 `netenv` 切换：CI 的生产接口内测包仍使用 `com.dac.msx` 对应配置。

下载的新正式 plist 已接入。统计和崩溃是否实际收到数据仍需真机及 Firebase 后台验证；现有 iOS dSYM 自动上传阶段处于注释状态，本次不宣称已验证崩溃符号上传，也不代表启用了 Firebase 推送或 Google 登录。

本次验证：`fvm flutter test test/tool/ios_firebase_config_test.dart test/tool/android_package_config_test.dart --reporter expanded` 共 16 项通过，覆盖正式配置身份、正式/内测选择及连续切换、缺失文件不回退、身份不符不覆盖产物、损坏配置安全报错，以及 Xcode 资源阶段顺序和唯一输出。新增测试经 `fvm dart format` 和 `fvm dart analyze` 检查通过；Ruby 语法、工程 plist 及差异空白检查通过。`xcodebuild -workspace ios/MSX.xcworkspace -scheme Store -configuration Release-Store -showBuildSettings` 成功解析正式身份；在临时 App 目录执行工程中实际配置复制脚本，确认两种身份分别使用预期项目。本次未执行完整 IPA 编译或真机上报验证。

参考：[Firebase 多环境配置](https://firebase.google.com/docs/projects/multiprojects)。

### 4.8 iOS 常见问题

- `No signing certificate "iOS Distribution" found`：本机没有有效的 Apple Distribution 证书，或证书链不完整。
- `Provisioning profile ... doesn't match`：Bundle ID、Team ID、证书或描述文件不匹配。
- `CocoaPods is installed but broken`：Ruby 与 CocoaPods 安装环境不一致，使用 `bundle exec pod --version` 和 `bundle install` 修复。
- `Runner couldn't be removed because you don't have permission`：检查工程目录、`ios/Pods`、DerivedData 的文件属主和权限，避免用 root 运行 Xcode/Fastlane。
- `invalid signature`：先确认签名证书有效，再执行 `fvm flutter clean`、`cd ios && pod install` 后重新归档；不要只清理 Flutter 缓存。

## 5. Android 打包

### 5.1 构建类型和 flavor

当前 Android 支持以下 flavor：

| 网络环境 | 默认 flavor | 说明 |
|---|---|---|
| `develop` / `test` / `pre` | `MSXTest` | 测试包配置，包名 `com.aiden`；环境由 `MSXEnv` 区分 |
| `prd` Store Release | `MSXProPlay` | 无签名 AAB 或显式指定格式的正式签名 APK；包名 `com.msx.exapp` |
| `prd` 显式 `distribution:internal` | `MSXPro` | 正式身份的内测 APK，开启 DevTool；包名 `com.msx.exapp` |

支持的 `build_type`：

- `debug`：调试包，可调试，构建较快。
- `internal`：内部功能测试包，使用 Release 签名但关闭 R8 混淆和资源压缩，适合测试分发。
- `release`：Store 强制启用 R8 和资源压缩；内部 Release 的 CI 构建默认关闭，可用 `optimize:true` 开启。本地内部 Release 保留原有 R8 默认开启行为。

### 5.2 内部功能测试 APK（推荐）

```bash
bundle exec fastlane android netenv:test build_type:internal
```

Android 默认开启 `split_per_abi:true`，只生成 arm64-v8a；需要上传 FIR 时显式增加 `upload_fir:true`。本地 macOS 打包成功后会自动打开 APK 所在目录。

Android 非正式商店包启用 DevTool 网络代理并信任用户安装的 CA，可使用 Charles 抓包；正式 `prd` Release 商店包始终关闭该能力。

产物通常位于：

```text
build/app/outputs/apk/MSXTest/internal/*.apk
```

该类型用于内部测试，启动和运行行为接近 Release，但关闭代码混淆，可明显减少构建等待时间。它不等同于正式发布包，不能替代 `release` 包进行上线前最终验证。

### 5.3 Debug 和 Release APK

```bash
# 测试 flavor Debug 包
bundle exec fastlane android netenv:test build_type:debug

# 测试 flavor Release 包
bundle exec fastlane android netenv:test build_type:release

# 正式 flavor 的内部分发 Release APK
bundle exec fastlane android netenv:prd build_type:release distribution:internal
```

也可以显式指定 flavor：

```bash
bundle exec fastlane android \
  netenv:test \
  flavor:MSXTest \
  build_type:internal \
  build_name:1.10.1 \
  build_number:1791871506
```

Release 产物位于：

```text
build/app/outputs/flutter-apk/*msxtest*release*.apk
```

Debug 产物位于：

```text
build/app/outputs/flutter-apk/*msxtest*debug*.apk
```

### 正式无签名 AAB / 正式签名 APK 与符号归档

```bash
bundle exec fastlane android_store netenv:prd
# 本地工作区无需同步源码的无签名 AAB 入口
bundle exec fastlane android netenv:prd
# 正式签名 APK
bundle exec fastlane android_apk
```

Store 只接受 `prd` 环境与 `release` 构建，默认选择 `MSXProPlay`，也允许显式指定 `MSXPro`。`optimize:false` 不能关闭 Store 优化：Fastlane 强制设置 `CI_ANDROID_OPTIMIZE=true`，Release 在本地和 CI 都启用代码压缩与资源压缩。`split_per_abi` 不应用于 AAB；本次仍只构建 arm64-v8a，未扩展已有设备架构支持范围。

Dart 使用 Flutter 官方的 `--obfuscate --split-debug-info=...` 组合；只对 Store 开启。Java/Kotlin 使用 R8，原生符号配置为 `SYMBOL_TABLE`，可提取的原生符号由 Android Gradle Plugin 放入 AAB；已经剥离的第三方预编译库无法补回符号。Dart 混淆只重命名符号，不能保护客户端中的秘密或加密资源。

每次构建保留独立目录，重复构建同一版本号也不会覆盖：

```text
artifacts/android-store/<flavor>/<构建号及唯一后缀>/
  MSXPro-<版本号>.aab
  dart/app.android-arm64.symbols
  r8/mapping.txt
  build-info.json
```

`build-info.json` 记录 versionCode、flavor、架构、优化设置和 AAB 的 SHA-256。缺失 AAB、Dart SYMBOLS 或 R8 mapping 时会报告失败。仅清理目标 flavor 的旧 AAB 和旧 mapping，防止失败后拿到陈旧产物。整个归档目录应备份到团队受控的发布产物存储；此目录已被 Git 忽略，不要只保存 AAB。手工加入 CI 时应将整个目录作为受控 artifact 保留，不能只依赖 Runner 本地磁盘。

正式 AAB 固定无签名，交接后需由发布负责人使用匹配的上传密钥签名才能上传 Google Play。正式 APK 用 `android_apk` 生成，归档至 `artifacts/android-apk/`，同样保留 Dart / R8 符号和校验值。内测 APK 仍使用 `distribution:internal`，不能替代关闭 DevTool 的正式 APK。两类正式包均不自动上传。

还原 Dart 栈示例：

```bash
fvm flutter symbolize -i crash.txt -d artifacts/android-store/<flavor>/<构建目录>/dart/app.android-arm64.symbols
```

Dart SYMBOLS 与 R8 mapping 作用不同，不可相互替代。Crashlytics 的 Dart 符号上传需使用对应 Firebase App 配置另行处理；本次只归档，不自动上传符号或修改现有 Crashlytics 上传开关。

依据：[Google Play AAB 要求](https://developer.android.com/guide/app-bundle)、[Flutter Dart 混淆与符号](https://docs.flutter.dev/deployment/obfuscate)、[Android 原生调试符号](https://developer.android.com/build/include-native-symbols)。

本次验证：`fvm flutter test test/tool/android_store_build_test.dart test/tool/ci_android_environment_test.dart test/tool/build_devtool_config_test.dart` 共 39 项通过；覆盖 Store 强制优化及 Dart 参数、AAB 与符号归档、缺失文件失败、FIR 参数拒绝、内部 APK 与网络环境回归。Dart 分析、Ruby 语法和差异空白检查通过。测试使用替身和临时文件，尚未执行真实 Gradle AAB 构建或 Google Play 上传。

### 5.4 Android 签名和配置注意事项

正式 APK 已在本机接入 Expo JKS：`android/signing/expo-production.jks`，由本机 `android/key.properties` 指向；两者均被 Git 忽略。无签名 AAB 不读取这些凭据。签名密码不得写入文档、日志或提交记录；团队应通过安全渠道获取，并确保 CI 使用同一份 keystore。

本地正式签名凭据保存在被 Git 忽略的 `android/key.properties`（权限应为 `600`），可从 `android/key.properties.example` 复制后通过安全渠道填写。`MSXTest` 和 `MSXTestPlay` 测试 flavor 使用 Android 默认 debug 证书；`MSXPro` 和 `MSXProPlay` 正式 APK 使用该本机配置；环境变量可覆盖。其他电脑或 CI 需通过安全渠道配置相同凭据，不能依赖默认的历史 JKS。

CI 可通过以下环境变量覆盖本机配置，密码由 CI Secret 注入，禁止写入命令、日志和仓库：

| 环境变量 | 用途 |
| --- | --- |
| `MSX_ANDROID_KEYSTORE_PATH` | 相对 `android/` 的签名文件路径，默认 `keystore/msx.jks` |
| `MSX_ANDROID_KEY_ALIAS` | 密钥别名，默认 `MSXCoin` |
| `MSX_ANDROID_STORE_PASSWORD` | 正式 flavor 使用的 keystore 密码，必须提供 |
| `MSX_ANDROID_KEY_PASSWORD` | 正式 flavor 使用的私钥条目密码，必须提供 |

CI 构建 `MSXTest` / `MSXTestPlay` 测试包无需配置以上正式签名密码；构建 `MSXPro` / `MSXProPlay` 正式签名 APK 时，缺少配置会由 Gradle 明确报出缺失字段，不再使用源码中的明文密码。


构建前确认 JDK：

```bash
java -version
cd android
./gradlew --version
cd ..
```

如果 Gradle 首次构建时间较长，通常是下载 Gradle、Android SDK、NDK 或 Maven 依赖。依赖缓存完成后，`internal` 和后续构建会明显缩短。

## 6. 上传说明

iOS `ios` lane 未指定 `upload_testflight:true` 时默认上传 FIR；Android 需要显式传入 `upload_fir:true` 才上传 FIR。S3 上传仍需要显式传入：

```bash
bundle exec fastlane ios netenv:test upload_s3:true
bundle exec fastlane android netenv:test build_type:internal upload_s3:true
```

需要分发时使用 S3 上传或直接使用本地构建产物。

## 7. 打包前检查清单

- [ ] 当前目录是项目根目录。
- [ ] `fvm flutter --version` 为 3.38.10。
- [ ] `bundle exec fastlane --version` 可正常执行。
- [ ] 已执行 `fvm flutter pub get`。
- [ ] iOS 已执行 CocoaPods 安装，且证书/描述文件有效。
- [ ] Android 使用 JDK 17，keystore 可用。
- [ ] 已确认 `netenv`、flavor 和 build type。
- [ ] 已确认版本号和 build number 不与已发布版本冲突。
- [ ] 内部测试使用 `internal`，正式发布使用 `release`。
- [ ] 未在命令行、日志或提交中暴露密钥。

## 8. 提交问题排查

若提交代码时 Husky 阻止提交，先执行：

```bash
fvm dart format <本次修改的 Dart 文件>
fvm dart analyze <本次修改的 Dart 文件>
```

项目 pre-commit 会自动格式化并分析暂存的 Dart 文件。warning/info 会提示但不会阻止提交，真正的 analyzer error 或命令执行异常会阻止提交。

### Xcode 日常运行与脚本分发签名

主应用 Debug、Release 默认使用 Automatic 和 Apple Development，Team 为内测团队，不固定 Provisioning Profile，便于 Xcode 根据已登录账号与连接设备管理开发签名。SDK 条件下的证书类型同样为 Apple Development，避免继承项目级 Release 的分发证书设置。自动签名仍要求账号有该团队及 App ID 的权限，真机已注册且能力配置匹配。

Fastlane 本地 Ad Hoc、TestFlight、Store 打包继续匹配对应的分发证书和描述文件，归档期间临时注入 Manual，完成或失败后恢复工程原配置。CI 仍由签名脚本使用任务提供的材料覆盖所选构建配置，不依赖 Xcode 自动登录或开发证书。
