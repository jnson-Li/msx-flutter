fastlane documentation
----

## Sentry 打包配置

本地和 CI 的 Fastlane iOS、TestFlight、FIR、Android APK/AAB 及 Gradle 内部包入口，自动读取仓库中的 `config/sentry.build.json`，不读取开发机的 `config/sentry.local.json`。DSN 是可随客户端分发的采集地址，不提供项目管理权限；管理 Token 不得写入该文件。

构建依据实际业务环境 `MSXEnv` 标记：`develop → development`、`test → qa`、`pre → preproduction`、`prd → production`，不因 TestFlight/FIR 渠道改变业务环境标签。Fastlane 为 `pre`、`prd` 注入 DSN 和默认性能采样率 `1.0`（100%），其他环境的非 Debug 包注入空 DSN 和零采样率。App 启动后仅在实际环境为 `pre`、`prd` 时初始化 Sentry。

使用 VS Code 或 Flutter 直接调试时，`pre` 和 `prd` 的 Debug 包默认读取随包分发的 `config/sentry.build.json`。Fastlane 为 `develop` 和 `test` 的 Debug 包省略 DSN 和采样率，使其切换到 `pre` 或 `prd` 并重启后可读取默认 DSN。Fastlane 的 `SENTRY_ENABLED=false` 或直接传入空 `--dart-define=SENTRY_DSN=` 均可关闭上报。

`SENTRY_RELEASE` 自动生成 `msx@版本号+构建号`，优先使用本次构建参数。iOS 缺省版本读取 pubspec；Android 缺省版本与 Gradle 一致，读取 `android/config.gradle`。现有 Android 正式包版本解析结果会随构建参数传入，不使用调试展示序号作为构建号。

可通过本地环境变量或 GitLab CI/CD Variables 覆盖 `SENTRY_DSN` 和 `SENTRY_TRACES_SAMPLE_RATE`；`SENTRY_ENABLED=false` 可在后续构建中关闭上报；`true` 不能绕过开发/测试环境限制。非法环境、DSN、采样或缺失配置会明确报错，不静默生成配置错误的包。上述变量都不需要才能执行默认打包，也不需要配置 `SENTRY_AUTH_TOKEN`。

绕过 Fastlane 直接用 `fvm flutter build` 构建非 Debug 包时，需要自行传入 Sentry Dart defines。编译参数修改后需要重新构建安装。正式混淆包的 Sentry 符号文件上传需另行配置。

# Installation

Make sure you have the latest version of the Xcode command line tools installed:

```sh
xcode-select --install
```

For _fastlane_ installation instructions, see [Installing _fastlane_](https://docs.fastlane.tools/#installing-fastlane)

# Available Actions

### ios_signing

```sh
[bundle exec] fastlane ios_signing
```

更新本机 iOS Ad Hoc 证书和 Provisioning Profile

### ios_appstore_signing

```sh
[bundle exec] fastlane ios_appstore_signing
```

更新本机 iOS App Store 证书和 Provisioning Profile（首次配置或证书变更时执行）

### ios

```sh
[bundle exec] fastlane ios
```

打包 iOS IPA；内测 `Release` 上传 TestFlight 时使用内测团队的 App Store Connect 描述文件，FIR 内测使用 Ad Hoc 签名。

TestFlight 使用内测 `Release` 和 `ios/ExportOptionsTestFlight.plist`，App Store Connect Profile 需匹配内测应用 `com.dac.msx` 和 Team `36QCPL8SQX`；不能使用另一团队的 Profile，也不能用 Ad Hoc Profile 替代。`Release` 支持 `netenv` 环境切换，DevTool 默认开启，可通过 `enable_devtool:true/false` 覆盖。`IOS_DISTRIBUTION_CERTIFICATE_BASE64` 中的分发证书须属于该团队，并包含在此 Profile 中。将 Apple Developer 下载的 `.mobileprovision` 转成单行 Base64：

```sh
base64 < MSXFlutterTestFlight.mobileprovision | tr -d '\n'
```

把结果保存到 GitLab CI/CD Variables 的 `IOS_TESTFLIGHT_PROFILE_BASE64`。不要将 Profile 或 Base64 内容提交到仓库。该变量只供 TestFlight CI job 使用；独立 Store 身份使用 `Release-Store` 和 `ExportOptionsAppStore.plist`，不传入 TestFlight 签名校验。

只有 `ios_store` 使用独立的 `Release-Store` 和 `ios/ExportOptionsAppStore.plist` 生成真正的商店发布包，对应商店团队 `T976SHD946` / `com.msxfintech.msxex`；该配置固定关闭 DevTool，与 CI TestFlight 签名分开维护。

### ios_test_release_fir

```sh
[bundle exec] fastlane ios_test_release_fir
```

构建 iOS 测试 Release Ad Hoc 包并上传 FIR

### ios_store

```sh
[bundle exec] fastlane ios_store
```

构建 iOS Store IPA（CI 自动上传 TestFlight）

Store 本地打包及 CI 上传 TestFlight 均不发送 Lark 通知。

本地执行时先检查工作区干净并快进到当前分支的 upstream。本地 Store 不分配第四段展示序号、不读写 `.msx_local_build_sequence`，关于页显示 `1.10.1(秒级时间戳)`。Xcode 构建号只在构建期间临时写入，成功或失败均恢复原工程。CI 使用流水线检出的固定提交，保留原有展示序号和构建号写入方式。

`ios_store` 固定启用 Flutter Dart 混淆（`--obfuscate`），每次构建在 `artifacts/ios-store/<构建号>-<唯一后缀>/` 保存独立交付目录，包括 `MSXPro.ipa`、`dart/*.symbols`、含原生和 Flutter dSYM 的 `MSX.xcarchive`，以及记录版本号、构建号、源码提交、签名模式和 IPA SHA-256 的 `build-info.json`。本地成功后打开此目录；缺少或为空的必要包体/符号会阻止交付及 CI 上传。重复使用构建号也不会覆盖旧符号，清理 `build/` 不影响此目录；该目录被 Git 忽略，发布时须连同符号备份到团队制品存储。开发签名验证同样开启混淆，但仍禁止上传 TestFlight。

混淆的 `Release-Store` 真机包除既有原生符号上传外，还会同步验证并上传 `App.framework.dSYM`，失败会中止构建；显式设置 `SKIP_CRASHLYTICS=true` 时仍跳过上传，归档的符号可以后续补传。混淆只处理 Dart 编译符号，不改变 Swift/Objective-C 名称或加密资源。使用对应构建及架构的 Dart 符号还原文本堆栈，例如 `fvm flutter symbolize -i crash.txt -d artifacts/ios-store/<本次构建目录>/dart/app.ios-arm64.symbols`。普通 `ios` 内测入口不受影响；CI 中名称为 `ios_store_testflight` 的既有任务仍调用普通 `ios` lane，不在本次开启范围内。

### android

```sh
[bundle exec] fastlane android
```

打包 Android：Store 输出混淆 AAB，internal 输出 APK

### android_store

```sh
[bundle exec] fastlane android_store
```

构建 Google Play Store AAB，强制优化并保留 Dart/R8 符号

本地执行时会先将当前分支快进到其 Git upstream 的最新提交；工作区有未提交改动或分支未配置 upstream 时会停止。CI 使用流水线检出的固定提交，不额外拉取。

### android_test_release_fir

```sh
[bundle exec] fastlane android_test_release_fir
```

构建 Android 测试/预发 arm64-v8a 包；FIR 上传必须显式传 upload_fir:true

----

本文件随仓库维护。Fastfile 已关闭任务结束时自动生成 README；需要主动重新生成时执行 `bundle exec fastlane docs`，并检查团队补充说明是否保留。

More information about _fastlane_ can be found on [fastlane.tools](https://fastlane.tools).

The documentation of _fastlane_ can be found on [docs.fastlane.tools](https://docs.fastlane.tools).

本地 `ios_store` 使用当前 Unix 秒级时间戳作为默认构建号，直接生成 IPA，无需 App Store Connect API 凭据。本机没有能访问正式应用的 API Key 时无法查询 TestFlight 构建号，本地打包照常执行。可选本地环境文件仍可提供普通构建变量，本地不会据此生成上传令牌。不同秒生成的默认构建号通常不同，同秒构建、时钟回拨或手动指定同一构建号仍可能冲突。CI 仍使用 App Store Connect API 凭据上传，构建号由上传时最终校验。
Android 交付文件名：内部分发（含测试、预发）为 `MSXPro-test.apk`，位于 `ci-artifacts/android/<flavor>/<build_type>/`；正式 APK 为 `MSXPro-<版本号>.apk`，正式 AAB 为 `MSXPro-<版本号>.aab`，沿用按构建隔离的 `artifacts/android-apk/`、`artifacts/android-store/` 归档目录。原始构建产物保留工具默认名称；签名策略不变，归档 `build-info.json` 记录签名状态。

正式包文件名中的版本号优先使用 `build_name` 参数，否则读取 `android/config.gradle` 的 `versionName`，并将同一值传给构建与归档。例如 `MSXPro-1.10.1.apk`、`MSXPro-1.10.1.aab`；不追加构建号，构建号仍记录在隔离的归档目录与 `build-info.json` 中。
