# Android 开发与运行

Android flavor 统一使用 `MSXTest`、`MSXTestPlay`、`MSXPro`、`MSXProPlay`（分别替代旧 `JuTest`、`JuTestGp`、`JuPro`、`JuProGp`）。构建参数和源集目录同步改名；测试包仍为 `com.aiden`，正式包仍为 `com.msx.exapp`，证书、签名策略及 Firebase/Huawei 客户端配置内容保持不变。旧 flavor 参数不再作为构建入口，历史文档中的旧命令执行时需替换名称。


## 1. 环境要求

团队成员首次配置 Android 环境，请先阅读[团队 Android 环境同步与调试](04-团队Android环境同步与调试.md)。本文主要说明日常运行入口。

- Android Studio
- Android SDK、Platform Tools 和 Emulator
- JDK 版本以 `android/gradle` 配置及 CI 要求为准
- FVM 管理的 Flutter

确认 Flutter 和 Android 设备：

```bash
fvm flutter doctor -v
fvm flutter devices
adb devices
```

## 2. Android 首次初始化

项目通过 FVM 锁定 Flutter 3.38.10（见根目录 `.fvmrc`）。若本机尚缺 FVM 本地链接（如不存在 `.fvm/flutter_sdk`），先在工程根目录执行：

```bash
fvm use 3.38.10
fvm flutter --version
```

确认输出版本为 Flutter 3.38.10，再在工程根目录执行：

```bash
fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
```

打开 Android Studio 时，打开工程根目录或 `android/`，不要把 `build/` 目录当作工程目录。

## 3. 命令行运行模拟器

先启动模拟器并确认设备 ID：

```bash
emulator -list-avds
emulator -avd MSX_API_36 -no-snapshot -no-boot-anim
adb wait-for-device
adb devices
```

设备通常显示为 `emulator-5554 device`。在工程根目录运行：

```bash
fvm flutter run \
  -d emulator-5554 \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

如果只有一个 Flutter 设备在线，可以省略 `-d`：

```bash
fvm flutter run --flavor MSXTest --dart-define=MSXEnv=test
```

## 4. 命令行运行真机

USB 连接手机，打开开发者选项和 USB 调试，在手机上允许当前电脑调试，然后确认设备 ID：

```bash
adb devices
fvm flutter devices
```

使用列表中的真机 ID 运行，例如：

```bash
fvm flutter run \
  -d <真机-device-id> \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

Android 11 及以上也可以在同一局域网中使用无线调试：

```bash
adb pair <手机IP>:<配对端口>
adb connect <手机IP>:<调试端口>
adb devices
fvm flutter run \
  -d <手机IP>:<调试端口> \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

项目定义了多个 Android flavor。直接执行 `fvm flutter run` 时，Gradle 会生成带 flavor 名称的 APK，但 Flutter 会寻找不存在的 `app-debug.apk`，并报告 `Gradle build failed to produce an .apk file`。日常 Debug 必须使用 `MSXTest`，同时显式指定测试环境。

只构建 Debug APK：

```bash
fvm flutter build apk \
  --debug \
  --flavor MSXTest \
  --dart-define=MSXEnv=test
```

## 5. Android Studio 调试

在 Android Studio 中选择目标设备和 Flutter Run Configuration，确认运行入口为 Flutter 工程根目录。修改原生 Gradle 代码时，再进入 `android/` 模块进行同步和构建。

遇到 Gradle、JDK、Manifest、签名或 Android SDK 错误时，查看 [Android 工程结构](02-Android工程结构.md) 和 [Android 构建与故障排查](03-Android构建与故障排查.md)。
