# 原生集成与构建排障

## 1. iOS 工程组成

| 路径 | 说明 |
| --- | --- |
| `ios/MSX.xcodeproj` | 自定义 iOS 工程，Target/Scheme 主要是 `MSX` |
| `ios/MSX.xcworkspace` | CocoaPods 生成的工作区，Xcode 调试必须打开它 |
| `ios/Podfile` | Pod 源、插件安装和 post-install 设置 |
| `ios/Pods` | CocoaPods 生成目录，不应手改或提交 |
| `ios/Runner/GeneratedPluginRegistrant.*` | Flutter 生成的插件注册文件 |
| `ios/MSX/MSX-Bridging-Header.h` | Swift/Objective-C 桥接头 |
| `ios/Flutter` | Flutter 生成的 xcconfig、Framework 信息和临时构建资源 |

项目当前统一使用 iOS 15.0。若新增 Pod 的最低版本更高，应同步检查 `Podfile`、Xcode Build Settings 和 `AppFrameworkInfo.plist`。

## 2. CocoaPods 与 Flutter SPM

本项目插件数量多，且大量插件只支持 CocoaPods，因此使用 Flutter CLI 全局配置关闭 Flutter SPM：

```bash
fvm flutter config --no-enable-swift-package-manager
```

不要在构建后把 `FlutterGeneratedPluginSwiftPackage` 手动加入 `MSX.xcodeproj`。如果 Flutter 自动生成了 SPM 引用，先确认：

```bash
fvm flutter config --list | grep swift
```

应显示：

```text
enable-swift-package-manager: false
```

## 3. 常见错误处理

### `Module 'Flutter' not found`

常见原因是 CocoaPods 与 Flutter SPM 混用，或打开了 `.xcodeproj`。

```bash
fvm flutter config --no-enable-swift-package-manager
fvm flutter clean
fvm flutter pub get
cd ios
pod install
cd ..
open ios/MSX.xcworkspace
```

### `GeneratedPluginRegistrant.h file not found`

确认文件存在于 `ios/Runner/`，并检查 `ios/MSX/MSX-Bridging-Header.h` 是否使用：

```objc
#import "../Runner/GeneratedPluginRegistrant.h"
```

如果文件不存在，重新执行 `fvm flutter pub get`。

### `Flutter.podspec ... higher minimum deployment target`

当前 Flutter 版本要求 iOS 15。检查 `ios/Podfile`、`ios/MSX.xcodeproj/project.pbxproj` 和 `ios/Flutter/AppFrameworkInfo.plist` 是否仍有 12/13 的最低版本配置。

### `lib/l10n/generated/l10n.dart` 不存在

执行：

```bash
fvm dart run tool/ensure_l10n_generated.dart --force
```

### `rive_native` 找不到 `pubspec.yaml`

不要在 `ios/` 目录执行初始化；必须在 Flutter 工程根目录执行：

```bash
fvm dart run rive_native:setup --verbose --platform ios
```

### CocoaPods 找不到某个 Pod 版本

先更新 Specs，再重试：

```bash
cd ios
pod install --repo-update
```

### CocoaPods 警告 `Runner.xcodeproj does not exist`

本项目原生工程名是 `MSX`，不是标准 Flutter 的 `Runner`。只要最后出现 `Pod installation complete`，该 Firebase 脚本提示通常不是当前构建阻断原因；如果 Crashlytics 符号上传失败，再单独修复脚本中的工程名。

## 4. 构建成功的最低验证标准

```bash
fvm flutter pub get
fvm dart run tool/ensure_l10n_generated.dart --force
fvm dart run rive_native:setup --verbose --platform ios
cd ios && pod install && cd ..
fvm flutter build ios --simulator --debug
```

最终应看到：

```text
✓ Built build/ios/iphonesimulator/MSX.app
```
