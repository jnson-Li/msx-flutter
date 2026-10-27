# VS Code 模拟器 VM Service 自动关联

本工程为 Debug iOS 模拟器增加了 VM Service URI 自动同步能力。Flutter 启动后读取当前 Dart VM Service 地址，通过原生 MethodChannel 传给 iOS 模拟器代码；模拟器代码更新 `.vscode/launch.json` 中的 `MSX · iOS · Attach · 当前 Flutter 进程` 配置。

## 使用方式

1. VS Code 打开仓库根目录。
2. 选择 `MSX · iOS · Debug` 或 `MSX · iOS · Debug Lite` 启动 Flutter Debug。
3. 如果 App 是从 Xcode 启动，等待 App 完全启动后运行 `MSX · iOS · Attach · 当前 Flutter 进程`。

模拟器 App 通过 MethodChannel 将运行时的 VM Service URI 传给 iOS 原生代码；原生代码直接更新 Attach 配置中的 `vmServiceUri`，包含当前调试进程的动态端口和 token。

## 注意事项

- 只在 `DEBUG + iOS Simulator` 生效，真机和 Release 不启用。
- `MSXSimulatorRepositoryPath` 使用 `$(SRCROOT)/..`，由 Xcode 构建时展开为当前仓库路径。
- 模拟器可通过 `MSXSimulatorRepositoryPath` 访问当前仓库并更新 `.vscode/launch.json`；真机不启用该链路。
