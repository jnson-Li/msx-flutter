# Dart 多 Isolate 调试暂停问题说明

## 1. 问题概述

使用 VS Code 或 Android Studio 启动 Flutter Debug 时，App 可能停留在启动阶段，调试面板中出现一个或多个类似调用栈：

```text
WorkerImpl._anotherIsolate
因 ENTRY 已暂停
```

调试器暂停的是具体 isolate。点击一次全局“继续”不一定能恢复其他仍处于暂停状态的 isolate，需要查看线程/调用栈列表，逐个确认暂停状态。

这通常不是 App 崩溃，也不是 CocoaPods、Android 模拟器或 VM Service 地址错误，而是 Dart 调试器处理 isolate 入口暂停状态时的行为。VS Code 和 Android Studio 都通过 Dart VM Service 调试 Flutter；暂停现象可能在两者中出现，但具体表现会随 IDE、插件版本和启动配置变化。

## 2. 工程中的触发位置

工程启动时在 `lib/main.dart` 初始化 `worker_manager`：

```dart
await workerManager.init(isolatesCount: kDebugMode ? 1 : 4);
```

`worker_manager` 会通过 `Isolate.spawn` 创建后台 isolate。非 Debug 模式使用 4 个 worker；如果本地分支仍显示其他数量，请以 `lib/main.dart` 为准。多个 worker 同时启动时，调试器需要处理多个新 isolate 的入口状态，更容易出现多个 `ENTRY 已暂停`。

这些 worker 主要用于行情数据、深度数据、市场数据和计算任务，例如：

- `lib/msx_k_line/msx_stock/msx_controller/msx_stock_k_line_controller.dart`
- `lib/msx_market/msx_module/msx_spot/msx_controller/msx_spot_quota_list_controller.dart`
- `lib/msx_home/msx_model/msx_top_market_repository.dart`
- `lib/msx_apis/msx_k_line/msx_depth_repository.dart`

## 3. 为什么 App 看起来像暂停

启动流程会等待 worker 池初始化完成：

```dart
await workerManager.init(...);
```

如果部分 worker 在调试器中停留在入口，主 isolate 可能一直等待 worker 的通信端口完成初始化，后续启动逻辑无法继续执行，因此表现为：

- 启动画面不消失；
- App 没有进入首页；
- 顶部继续按钮无法一次恢复所有 worker；
- 调试窗口显示多个 `WorkerImpl._anotherIsolate`。

`worker_manager` 本身使用的是 `paused: false`，因此代码没有主动要求 worker 暂停。暂停主要发生在 VS Code Dart 调试器连接和配置新 isolate 断点的阶段。

## 4. 当前解决方案

当前代码已调整为：

```dart
await workerManager.init(
  isolatesCount: kDebugMode ? 1 : 4,
);
```

策略如下：

| 运行模式 | Worker 数量 | 目的 |
|---|---:|---|
| Debug（VS Code / Android Studio） | 1 | 减少同时创建的 isolate，降低调试器逐个暂停的影响 |
| Profile / Release | 4 | 保留非 Debug 模式的 Worker 并发配置 |

该方案只影响 Debug 模式，不改变正式包的 worker 并发能力。


## 5. 修改后如何生效

由于 worker 池在 `main()` 启动阶段初始化，不能只执行 Hot Reload。需要：

1. 停止当前 IDE 调试会话；
2. 重新启动目标设备上的 Debug App；
3. 确认断点窗口不再出现大量 `WorkerImpl._anotherIsolate`；
4. App 正常进入首页后，再验证 Hot Reload。

如果旧的 App 进程仍在运行，建议先停止 VS Code 调试，再重新启动 App，确保旧 isolate 已被销毁。

## 6. 如何判断是不是这个问题

满足以下特征时，通常可以判断为多 isolate 调试暂停问题：

1. 调试面板中出现多个 `WorkerImpl._anotherIsolate`；
2. 状态显示“因 ENTRY 已暂停”；
3. `main` isolate 没有明显 Dart 异常堆栈；
4. 终端没有 CocoaPods、编译或链接错误；
5. 将 Debug worker 数量改为 1 后，App 可以正常启动。

## 7. 新人排查步骤

1. 先看 Debug 窗口的线程/调用栈列表。如果看到 `WorkerImpl._anotherIsolate`、`Paused on Entry` 或“因 ENTRY 已暂停”，选择对应 isolate 并点击继续；不同 IDE 的按钮和文案可能不同。
2. 如果暂停的是命中断点或异常的主 isolate，按正常调试流程检查断点和异常，不要把所有暂停都当作 Worker 问题。
3. 若启动期间有多个 Worker 同时暂停，停止调试会话后重新启动。当前工程 Debug 模式把 Worker 数量限制为 1；Profile/Release 使用 4 个。
4. 若仍无法判断，把调试窗口中的暂停 isolate 名称和启动日志发给项目维护者，并注明 IDE、Dart/Flutter 插件和 Flutter SDK 版本。

## 8. 不建议的处理方式

不建议直接删除 `worker_manager`，也不建议把所有 worker 计算改回主 isolate，因为这会增加 UI 卡顿风险，尤其是行情深度、K 线和市场数据计算场景。

不要在 `launch.json` 或 Android Studio 的 Flutter 运行参数中添加 `--dart-flags=--no-pause-isolates-on-start`。项目锁定的 Flutter 3.38.10 引擎只允许传入一组安全 VM flags，该参数不在允许列表中，会导致启动失败并出现 `Encountered disallowed Dart VM flag`。升级 IDE 或重复 Attach 也不能使这个不允许的 flag 生效。VM Service URI 只负责调试连接地址，不控制 isolate 是否暂停。

## 9. 后续升级建议

如果后续升级 VS Code、Android Studio、Dart/Flutter 插件或 Flutter SDK 后该问题消失，可以重新评估 Debug worker 数量。但恢复前需要确认：

- 启动时不再逐个暂停 worker；
- App 能稳定通过启动阶段；
- Hot Reload 和断点调试正常；
- 长时间运行没有 isolate 泄漏或任务调度异常。

Dart Code 官方将“多 isolate 场景下错误显示 Paused on Entry”列为已知上游问题：
<https://dartcode.org/upstream-issues/>

## 10. 相关文件

- [lib/main.dart](../lib/main.dart)
- [VS Code 模拟器 VM Service 自动关联](10-VSCode模拟器VM服务自动关联.md)
- [iOS 开发与运行](ios/01-iOS开发与运行.md)
