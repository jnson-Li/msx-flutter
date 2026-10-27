# iOS 工程结构

| 路径 | 说明 |
| --- | --- |
| `ios/MSX.xcodeproj` | 自定义 iOS 工程，Target/Scheme 主要是 `MSX` |
| `ios/MSX.xcworkspace` | CocoaPods 生成的工作区，Xcode 调试必须打开 |
| `ios/Podfile` | Pod 源、插件安装和 post-install 设置 |
| `ios/Pods` | CocoaPods 生成目录，不应手改或提交 |
| `ios/Runner/GeneratedPluginRegistrant.*` | Flutter 生成的插件注册文件 |
| `ios/MSX/MSX-Bridging-Header.h` | Swift/Objective-C 桥接头 |
| `ios/Flutter` | Flutter 生成的 xcconfig、Framework 信息和临时构建资源 |

## 原生边界

- iOS 工程实际 Target 是 `MSX`，不是标准 Flutter 的 `Runner`。
- Flutter 插件注册文件仍位于 `ios/Runner/`。
- Pigeon 生成代码位于 `pigeon/` 和 `lib/msx_apis/pigeon/`。
- 第三方 SDK、风控、Firebase、支付、登录和视频能力主要由 CocoaPods/原生代码承载。

## 依赖管理约定

当前项目统一使用 CocoaPods，已在 `pubspec.yaml` 中关闭 Flutter Swift Package Manager 集成。修改 Pod 或 Xcode 配置后，应使用 workspace 重新构建。
