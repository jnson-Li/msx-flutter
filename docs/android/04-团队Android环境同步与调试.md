# 团队 Android 环境同步与调试

本文用于新成员首次拉取工程后，配置与当前工程一致的 Android 调试环境。

## 1. 版本基线

当前工程的 Android 调试基线如下：

| 项目 | 版本/配置 |
| --- | --- |
| Flutter | 由 FVM 管理，当前工程使用 Flutter 3.38.10 / Dart 3.10.9 |
| Java | JDK 17 |
| Gradle | Wrapper 8.14 |
| Android Gradle Plugin | 8.11.1 |
| compileSdk | 36 |
| Android SDK Platform | Android API 36 |
| Android Build Tools | 36.1.0 |
| Android NDK | 28.2.13676358 |
| 模拟器 ABI | `google_apis/arm64-v8a` |
| Debug flavor | `MSXTest` |
| 测试环境 | `MSXEnv=test` |

不要因为 Flutter 提示 Gradle/AGP 将来需要升级，就直接升级当前工程版本。当前 AGP 8.11.1 与 Gradle 8.14 可以正常构建。

## 2. 安装 FVM 和 Flutter

安装 FVM 后，在工程根目录执行：

```bash
fvm install 3.38.10
fvm use 3.38.10
fvm flutter --version
```

后续 Flutter、Dart 命令统一使用 `fvm`：

```bash
fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
```

## 3. 配置 JDK 17

Android Studio 中设置：

`Settings/Preferences` → `Build, Execution, Deployment` → `Build Tools` → `Gradle` → `Gradle JDK`

选择 JDK 17。

命令行调试可以设置：

```bash
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
export PATH="$JAVA_HOME/bin:$PATH"
java -version
```

如果本机没有 JDK 17，请先通过 Android Studio 的 JDK 管理功能安装，或安装一个 JDK 17 发行版。

macOS 推荐在 Gradle JDK 设置中选择 `Download JDK`，版本选择 17、供应商选择 Eclipse Temurin；也可以使用 Homebrew：

```bash
brew install --cask temurin@17
```

安装后执行：

```bash
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
export PATH="$JAVA_HOME/bin:$PATH"
java -version
```

不要把个人机器的 `org.gradle.java.home=/Users/...` 写入工程文件；该路径只对单台电脑有效。

## 4. 配置 Android SDK

在 Android Studio 的 SDK Manager 中安装：

- Android SDK Platform 36
- Android SDK Build-Tools 36.1.0
- Android SDK Platform-Tools
- Android Emulator
- Android SDK Command-line Tools（最新版本）
- NDK (Side by side) 28.2.13676358

也可以使用命令行安装。先确认 SDK 路径：

```bash
echo "$ANDROID_HOME"
echo "$ANDROID_SDK_ROOT"
```

macOS 默认路径通常为 `$HOME/Library/Android/sdk`，然后执行：

```bash
SDKMANAGER="$HOME/Library/Android/sdk/cmdline-tools/latest/bin/sdkmanager"

"$SDKMANAGER" "platform-tools" "emulator" "platforms;android-36" \
  "build-tools;36.1.0" "ndk;28.2.13676358" \
  "system-images;android-36;google_apis;arm64-v8a"
```

工程的 `android/local.properties` 由本机生成，不要提交到 Git。内容应指向本机的 Flutter SDK 和 Android SDK，例如：

```properties
flutter.sdk=/你的路径/fvm/versions/3.38.10
sdk.dir=/你的路径/Library/Android/sdk
```

## 5. 配置 GitHub Packages 认证

工程依赖 Trust Wallet 的 GitHub Packages：

```text
com.trustwallet:wallet-core:4.3.6
```

需要 GitHub Token 才能下载。Token 至少需要：

- `read:packages`
- 如果仓库为私有仓库，同时需要对应仓库访问权限

建议每位成员使用自己的 Token，不要把 Token 提交到工程或写入 `android/gradle.properties`。

当前工程支持通过环境变量读取认证信息：

```bash
export GITHUB_USER="你的GitHub用户名"
export GITHUB_TOKEN="你的GitHub Token"
```

检查变量是否存在时不要打印 Token：

```bash
test -n "$GITHUB_USER" && echo "GITHUB_USER 已设置"
test -n "$GITHUB_TOKEN" && echo "GITHUB_TOKEN 已设置"
```

如果希望每次打开终端自动生效，可以加入 `~/.zshrc`，然后重新加载：

```bash
source ~/.zshrc
```

不要执行 `echo $GITHUB_TOKEN`，也不要把 Token 放进截图、日志或提交记录。

## 6. 首次拉取后的初始化

在工程根目录执行：

```bash
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
export PATH="$JAVA_HOME/bin:$PATH"
export GITHUB_USER="你的GitHub用户名"
export GITHUB_TOKEN="你的GitHub Token"

fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
```

先验证 Gradle 和 NDK：

```bash
cd android
./gradlew --version
./gradlew :app:printNdkVersion
cd ..
```

预期看到：

```text
Gradle 8.14
Daemon JVM: JDK 17
NdkVersion: 28.2.13676358
```

## 7. 创建并启动 API 36 模拟器

查看模拟器：

```bash
emulator -list-avds
```

如果团队约定使用 `MSX_API_36`：

```bash
emulator -avd MSX_API_36 -no-snapshot -no-boot-anim
adb wait-for-device
adb devices
```

设备应显示为 `emulator-5554 device`。Apple Silicon Mac 必须使用 `arm64-v8a` 镜像；不要选择 `x86_64` 镜像。

## 8. 命令行启动模拟器 Debug

推荐先用命令行验证环境：

```bash
fvm flutter run \
  -d emulator-5554 \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

如果只有一个 Flutter 设备在线，可以省略 `-d emulator-5554`，但必须保留 flavor 和环境参数：

```bash
fvm flutter run --flavor MSXTest --dart-define=MSXEnv=test
```

项目包含 `MSXTest`、`MSXTestPlay`、`MSXPro` 和 `MSXProPlay` 等多个 flavor。直接执行 `fvm flutter run` 会生成多个带 flavor 名称的 APK，而 Flutter 会寻找不存在的 `app-debug.apk`，最终报告 `Gradle build failed to produce an .apk file`。

## 9. 命令行启动真机 Debug

使用 USB 连接 Android 真机，启用开发者选项和 USB 调试，并在手机上允许当前电脑调试：

```bash
adb devices
fvm flutter devices
```

设备状态为 `device` 后，使用列表中的设备 ID 运行：

```bash
fvm flutter run \
  -d <真机-device-id> \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

Android 11 及以上可在开发者选项中开启无线调试，然后执行：

```bash
adb pair <手机IP>:<配对端口>
adb connect <手机IP>:<调试端口>
adb devices
fvm flutter run \
  -d <手机IP>:<调试端口> \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

如果只需要验证 APK 构建：

```bash
fvm flutter build apk \
  --debug \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

## 10. VS Code 启动

1. 使用 VS Code 打开工程根目录，不要只打开 `android/`。
2. 确认 Flutter 扩展使用 FVM 的 Flutter SDK。
3. 选择设备 `MSX API 36` 或 `emulator-5554`。
4. 在 Run and Debug 中选择 `MSX · Android · Debug` 或 `MSX · Android · Emulator · 指定设备`。
5. 确认终端中已经设置 `JAVA_HOME`、`GITHUB_USER` 和 `GITHUB_TOKEN`。

如果启动后停在启动页，且 Debug 窗口显示 `WorkerImpl._anotherIsolate` 或 `Paused on Entry`，按 [Dart 多 Isolate 调试暂停问题说明](../11-Dart多Isolate调试暂停问题说明.md) 检查具体暂停的 isolate。不要添加 `--dart-flags=--no-pause-isolates-on-start`，该参数会被项目 Flutter 引擎拒绝并导致启动失败。

如果 VS Code 从 Finder 启动，可能无法继承终端环境。推荐从已设置环境变量的终端启动：

```bash
code /你的路径/flutter_jc
```

## 11. 常见问题

### 11.1 一直显示 `Running Gradle task 'assembleMSXTestDebug'`

先看 VS Code 的终端输出。最常见原因是 GitHub Packages 返回：

```text
Received status code 401 from server: Unauthorized
```

重新设置 `GITHUB_USER` 和 `GITHUB_TOKEN`，然后执行：

```bash
cd android
./gradlew --stop
cd ..
fvm flutter clean
fvm flutter pub get
```

### 11.2 提示 `jni requires Android NDK 28.2.13676358`

确认 NDK 已安装：

```bash
ls "$HOME/Library/Android/sdk/ndk/28.2.13676358/source.properties"
```

再执行：

```bash
cd android
./gradlew :app:printNdkVersion
```

### 11.3 提示 SDK XML version 不匹配

更新 Command-line Tools，并确保 Android Studio 和命令行使用同一个 SDK 路径：

```bash
SDKMANAGER="$HOME/Library/Android/sdk/cmdline-tools/latest/bin/sdkmanager"
"$SDKMANAGER" --update
```

### 11.4 编译成功但没有启动 App

确认模拟器在线：

```bash
adb devices
```

确认运行的是 `MSXTest` flavor，而不是没有 flavor 的普通 Debug：

```bash
fvm flutter run -d emulator-5554 --flavor MSXTest --dart-define=MSXEnv=test
```

## 12. 日常拉取代码后的最小操作

非首次运行通常只需要：

```bash
export JAVA_HOME="$(/usr/libexec/java_home -v 17)"
export PATH="$JAVA_HOME/bin:$PATH"
export GITHUB_USER="你的GitHub用户名"
export GITHUB_TOKEN="你的GitHub Token"

fvm flutter pub get
fvm flutter run -d emulator-5554 --flavor MSXTest --dart-define=MSXEnv=test
```

只有在 Flutter SDK 版本变化、Android SDK/NDK 版本变化或依赖缓存异常时，才需要重新执行完整初始化。
