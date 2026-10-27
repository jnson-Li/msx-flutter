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
