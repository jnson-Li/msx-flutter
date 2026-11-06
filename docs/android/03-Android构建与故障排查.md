# Android 构建与故障排查

## 1. Gradle/JDK 不兼容

先检查：

```bash
java -version
cd android
./gradlew --version
cd ..
```

JDK、Gradle Wrapper 和 Android Gradle Plugin 必须匹配。不要只升级本机 JDK；应先查看 `android/gradle`、工程构建脚本和 CI 使用的版本。

## 2. Flutter 插件或生成文件异常

在工程根目录执行：

```bash
fvm flutter clean
fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
```

然后重新运行或构建。不要手工修改 `build/`、`.dart_tool/` 等生成目录。

## 3. Android SDK/设备问题

```bash
fvm flutter doctor -v
adb devices
fvm flutter devices
```

确认 Android SDK 路径、模拟器状态、USB 调试授权和设备 ABI。设备未出现在 `flutter devices` 时，先解决 ADB 或 Emulator 问题。

## 4. APK 构建验证

```bash
fvm flutter build apk --debug
```

如果修改了 Android 原生代码，再补充：

```bash
cd android
./gradlew app:assembleDebug
cd ..
```

重点记录错误发生在依赖解析、资源合并、Kotlin/Java 编译、Manifest 合并还是签名阶段，不要只截取最后一行错误。

## 5. 正式无签名 AAB 与正式签名 APK

两个入口都使用生产环境、正式包名 `com.msx.exapp`、Release 和关闭 DevTool 的正式用途，签名策略按格式固定：

```bash
# 正式 AAB：无签名，交给发布负责人后续签名
bundle exec fastlane android netenv:prd

# 正式 APK：使用本机配置的正式发布签名
bundle exec fastlane android_apk
```

默认使用 `MSXProPlay`，也支持 `flavor:MSXPro`。两者都开启 Dart 混淆、R8 和资源压缩，并成套归档包体、Dart 符号和 R8 mapping。

| 产物 | 目录 | 文件名 | 凭据 |
| --- | --- | --- | --- |
| 无签名 AAB | `artifacts/android-store/<flavor>/<构建号-随机目录>/` | `MSXPro-<版本号>.aab`，元数据 `signed:false` | 不读取 `android/key.properties`，无需 JKS 和密码 |
| 正式签名 APK | `artifacts/android-apk/<flavor>/<构建号-随机目录>/` | `MSXPro-<版本号>.apk`，元数据 `signed:true` | 使用 `android/key.properties` 及其 JKS，环境变量可覆盖；缺失或无效时失败 |

`android_store` 也是无签名 AAB 入口，但保留工作区检查和源码同步要求。AAB 无需再传 `unsigned:true`，传 `unsigned:false` 会被拒绝；`android_apk` 固定为生产 Release 签名 APK，拒绝 `unsigned:true`、其他环境及其他格式。通用入口也支持 `android netenv:prd format:apk`，效果与 `android_apk` 相同。每次构建临时设置并在结束后恢复签名开关，避免无签名变量影响后续 APK。

`distribution:internal` 生成的是可切环境的内测 APK，不能替代这里的正式 APK。

### 华为推送停用与 Firebase 配置

华为推送已停用，已移除 AGConnect 插件、HMS Push、EngageLab 华为通道依赖、专属权限及两份 `agconnect-services.json`，不再需要华为配置或 CI 变量。EngageLab 与 Google FCM 保留。

Firebase 的五份 `google-services.json` 已恢复原始 Git 内容，继续保存在 `android/app/` 和 `android/app/src/MSXPro/`、`MSXProPlay/`、`MSXTest/`、`MSXTestPlay/` 中，由现有 Google Services 插件直接读取。无需同事准备用户目录下的 Firebase JSON，也不配置 Firebase File 变量；此前新增的本地化脚本与 CI 要求已撤回。只有 JKS 签名文件继续采用下节的用户目录方案。

恢复 Firebase 原始存储后的验证：5 个相关测试文件共 75 项通过，修改文件静态分析无问题。四个渠道的实际 Google Services 配置处理和测试包合并 Manifest 任务通过；五份 JSON 的工作区及暂存内容均与原始 Git 版本逐字节一致。未执行完整 APK/AAB 构建或真机推送。

### 正式签名文件的团队固定位置

每位同事将同一份正式签名文件放到自己的用户目录：

```text
~/.config/msx-fastlane/android/msx.jks
```

Gradle 会展开 `~/`，因此配置不包含个人用户名，也不依赖项目检出目录。`android/key.properties.example` 使用该路径；本机已有配置需同步修改 `storeFile`。不填写 `storeFile` 时也默认读取此位置。其他相对路径仍相对于 `android/` 解析，绝对路径继续支持。

首次配置时，将 `android/key.properties.example` 复制为未被 Git 跟踪的 `android/key.properties`，通过团队安全渠道填写真实别名、库密码和私钥密码；已有文件不要覆盖。仅放入 JKS 不会自动获得密码。JKS 和 `key.properties` 文件权限建议为 `600`；目录权限建议为 `700`。本次仅迁移原文件，不重新生成证书，不修改别名或密码。

优先级仍为环境变量高于 `key.properties`、最后使用默认路径。CI 可将证书作为受控文件配置，通过 `MSX_ANDROID_KEYSTORE_PATH` 指定路径，配合 `MSX_ANDROID_KEY_ALIAS`、`MSX_ANDROID_STORE_PASSWORD`、`MSX_ANDROID_KEY_PASSWORD`，无需修改 Runner 用户名。正式签名 APK 必须提供证书与密码；测试渠道继续使用 debug 签名，显式无签名 AAB 不要求这些凭据。

仓库不再提供 `android/keystore/msx.jks`，忽略规则禁止新加入 JKS/keystore 文件；历史 Git 记录不在本次迁移中重写。

本次路径迁移验证：`fvm flutter test test/tool/android_release_signing_lifecycle_test.dart test/tool/android_package_config_test.dart test/tool/android_store_build_test.dart test/tool/ci_android_environment_test.dart --reporter expanded` 共 96 项通过；修改的两个测试文件静态分析无问题。使用迁移后的真实本机证书执行 `android/gradlew -p android :app:validateSigningMSXProRelease --offline --console=plain` 成功，未执行完整 APK/AAB 构建或上传。


正式 APK 实包校验发现并修正过两处参数差异：Flutter CLI 的构建号原先没有进入应用读取的 Gradle 属性，导致包内 versionCode 与归档记录相差几秒；Flutter 插件在 buildType 预置的 ABI 列表也会覆盖 defaultConfig 中的 arm64 限制。Fastlane 现为单次构建同步传入版本属性并在结束后恢复，非拆分 Release 在 buildType 层明确保留 arm64，拆分包流程保持原样。

相关回归：`fvm flutter test test/tool/android_store_build_test.dart test/tool/android_release_signing_lifecycle_test.dart test/tool/ci_android_environment_test.dart --reporter expanded`，75 项通过；两份修改测试的 `fvm dart analyze`、Ruby 语法和差异空白检查通过。交付前仍需对生成 APK 核验签名、实际版本、包名、架构及完整性，不能只依赖构建命令或归档标记。

直接使用 Flutter 构建时，可为单次命令设置环境变量（仅支持 `true` / `false`）：

```bash
MSX_ANDROID_UNSIGNED_AAB=true CI_ANDROID_OPTIMIZE=true fvm flutter build appbundle \
  --release --flavor MSXProPlay --target-platform android-arm64 --obfuscate \
  --split-debug-info=artifacts/android-unsigned-symbols \
  --dart-define=MSXEnv=prd --dart-define=ENABLE_DEVTOOL=false \
  --dart-define=MSX_PACKAGE_PURPOSE=store
```

直接构建的原始 AAB 在 `build/app/outputs/bundle/` 对应 Release 目录内，不经过 Fastlane 的重命名及成套归档。不要在全局终端配置中长期设置该变量。

无签名 AAB 不能直接上传 Google Play；交接时需要使用原应用对应的上传密钥通过 `jarsigner` 签名。包名和构建号仍需在生成 AAB 前确定，本开关不修改它们，也不代表已经完成老 RN 应用的包身份迁移。
