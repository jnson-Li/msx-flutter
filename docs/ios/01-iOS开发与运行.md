# iOS 开发与运行

## 1. 环境要求

- macOS
- Xcode
- iOS 15+ Simulator Runtime
- CocoaPods
- FVM 管理的 Flutter

确认环境：

```bash
pod --version
xcodebuild -version
xcrun simctl list devices available
```

## 2. iOS 首次运行初始化

项目通过 FVM 锁定 Flutter 3.38.10（见根目录 `.fvmrc`）。若本机尚缺 FVM 本地链接（如不存在 `.fvm/flutter_sdk`），先在工程根目录执行：

```bash
fvm use 3.38.10
fvm flutter --version
```

确认输出版本为 Flutter 3.38.10，再在工程根目录执行：

```bash
fvm flutter precache --ios
fvm dart run rive_native:setup --verbose --platform ios
cd ios
pod install
cd ..
```

`fvm flutter precache --ios` 用于下载或补齐 Flutter iOS 引擎和相关工具缓存。通常在以下情况执行：

- 第一次在本机进行 iOS 开发；
- 通过 FVM 切换或新增 Flutter SDK 版本后；
- 构建时报 Flutter iOS engine、artifact 或 framework 缺失；
- 执行 `fvm flutter doctor` 时提示 iOS 工具链缓存不完整。

缓存已经存在且 Flutter 版本没有变化时，不需要每次运行。`rive_native` 必须从 Flutter 工程根目录初始化；CocoaPods 负责安装 Flutter 插件和 iOS 原生依赖。

## 3. 非首次运行：拉取代码后的日常命令

每次拉取代码后，在工程根目录执行以下命令：

```bash
fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
```

如果本次代码变更涉及 `pubspec.yaml`、`pubspec.lock`、`ios/Podfile`、`ios/Podfile.lock` 或 Flutter 插件依赖，再执行：

```bash
cd ios
pod install
cd ..
```

以下命令不需要每次拉代码都执行：

- `fvm flutter precache --ios`：仅在首次使用、切换 Flutter 版本或 iOS 引擎缓存缺失时执行。
- `fvm dart run rive_native:setup --verbose --platform ios`：仅在首次初始化、升级相关依赖或出现 `rive_native` setup marker 缺失时执行。
- `fvm flutter clean`：只在生成文件、Pods 或 Xcode 缓存异常时执行，不作为日常命令。

## 4. 命令行运行模拟器

查看设备：

```bash
fvm flutter devices
xcrun simctl list devices available
```

启动模拟器后运行：

```bash
sh tool/flutter_run.sh -d <device-id>
```

VS Code 的 `MSX · iOS · Debug` 和 `Debug Lite` 只生成本地展示序号，不更新 Xcode 的 `CURRENT_PROJECT_VERSION`，也不覆盖最近打包的构建号记录。`sh tool/flutter_run.sh` 同样遵循此规则。原生构建号只在本地打包或 CI 打包时自动更新。

使用 VS Code Debug 启动后如果 App 停在启动页，并且调试窗口出现多个 Worker isolate 暂停，请查看 [Dart 多 Isolate 调试暂停问题说明](../11-Dart多Isolate调试暂停问题说明.md)。

## 5. 用 Xcode 调试

必须打开 CocoaPods workspace：

```bash
open ios/MSX.xcworkspace
```

在 Xcode 中选择：

- Scheme：`MSX`
- Destination：任意 iOS 15+ 模拟器
- Configuration：Debug

Xcode 日常 Debug 运行直接使用工程中现有的 `CURRENT_PROJECT_VERSION`，不需要先更新构建号。本地打包可使用项目 Fastlane lane 或 `rps buildIos`，CI 打包继续由对应脚本生成构建号。

不要直接打开 `ios/MSX.xcodeproj`，否则 Pods 中的 Flutter 和第三方依赖不会被完整加载。

## 6. iOS 构建验证

```bash
fvm flutter build ios --simulator --debug
```

最终应看到：

```text
✓ Built build/ios/iphonesimulator/MSX.app
```

遇到 CocoaPods、Bridging Header 或 Flutter Module 错误时，查看 [iOS 构建与故障排查](03-iOS构建与故障排查.md)。
