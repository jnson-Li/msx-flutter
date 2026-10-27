# MSX 工程新人手册

这是一套基于当前代码库反向整理的工程文档，目标是帮助新成员在第一次接触项目时快速回答三个问题：

1. 项目从哪里启动，初始化了什么？
2. 一个业务页面通常如何找到路由、状态、接口和组件？
3. 通用环境如何安装，iOS/Android 分别如何运行和排查问题？

## 推荐阅读顺序

| 顺序 | 文档 | 适合回答的问题 |
| --- | --- | --- |
| 1 | [工程概览](01-工程概览.md) | App 启动和代码分层是什么样？ |
| 2 | [业务模块](02-业务模块.md) | 每个业务域在哪里？ |
| 3 | [路由与数据流](03-路由与数据流.md) | 页面之间如何跳转，数据如何流动？ |
| 4 | [通用开发规范](04-通用开发规范.md) | 新功能应该怎么加、怎么验证？ |
| 5 | [通用环境与依赖](05-通用环境与依赖.md) | Flutter、依赖和生成代码如何准备？ |
| 6 | [iOS 开发与运行](ios/01-iOS开发与运行.md) | iOS 模拟器和 Xcode 如何调试？ |
| 7 | [Android 开发与运行](android/01-Android开发与运行.md) | Android Studio 和模拟器如何调试？ |
| 8 | [技术架构与框架](07-技术架构与框架.md) | 项目整体采用了哪些架构和技术？ |

## 专项问题说明

- [客户端分支开发与合并操作手册](客户端分支开发与合并操作手册.md)：main、main_qa 与 feature/fix 分支的开发、同步、MR、发布及紧急修复流程，适用于禁止 force push 的团队。

- [合约币本位与 U 本位小数精度现状盘点](合约币本位与U本位小数精度现状盘点.md)：按输入单位和业务场景整理精度来源、币本位/U 本位差异及待统一点。

- [Dart 多 Isolate 调试暂停问题说明](11-Dart多Isolate调试暂停问题说明.md)：VS Code 与 Android Studio 调试时 Worker isolate 暂停的判断方法、处理步骤，以及不支持的 VM flag。
- [VS Code 模拟器 VM Service 自动关联](10-VSCode模拟器VM服务自动关联.md)：模拟器调试时动态同步 Flutter VM Service URI。
- [WebSocket 订阅协议与风险分析](12-WebSocket订阅协议与风险分析.md)：WebSocket 连接、行情 Topic、价格订阅关系和跨业务冲突风险。
- [Husky 团队安装与使用说明](13-Husky团队安装与使用说明.md)：Git 提交前格式化新增 Dart 文件并执行 Flutter 静态分析。
- [埋点上报现状与统计报警方案](14-埋点上报现状与统计报警方案.md)：Firebase、神策、自建日志、离线重试现状，以及自选币对路由异常的统计报警闭环设计。
- [用户流水日志与后台远程拉取方案](15-用户流水日志与后台远程拉取方案.md)：用户操作流水采集、存储和上传现状，以及客服后台发起日志采集所需的客户端、服务端和安全方案。
- [合约账号切换数据隔离前后对比说明](合约账号切换数据隔离前后对比说明.md)：记录合约账号切换时私有状态清理、旧请求拦截及 WebSocket 订阅隔离的修改前后行为与回归验证。
- [合约平仓状态同步流程与一致性治理方案](合约平仓状态同步流程与一致性治理方案.md)：说明 WS 与 HTTP 的同步顺序、仓位消失后重现的路径、诊断日志及版本一致性根治方案。

## 工程快照

- 工程名称：`msx`
- Flutter：使用 FVM 管理，项目锁定 Flutter 3.38.10（见根目录 `.fvmrc`）
- iOS 原生 Target：`MSX`
- iOS 工程：`ios/MSX.xcodeproj`
- CocoaPods 工作区：`ios/MSX.xcworkspace`
- iOS 最低版本：15.0
- iOS 依赖管理：CocoaPods；项目级已关闭 Flutter Swift Package Manager 集成
- Android 工程：`android/`
- Android 构建：Gradle；具体 JDK/Gradle/AGP 版本以工程配置和 CI 为准
- Dart 入口：[lib/main.dart](../lib/main.dart)
- 路由配置：[lib/msx_router/routes_config.yaml](../lib/msx_router/routes_config.yaml)
- 本地化源文件：[lib/l10n](../lib/l10n)
- 生成的本地化文件：`lib/l10n/generated/`（被忽略，不应手改）

## 平台文档入口

- [iOS 文档](ios/01-iOS开发与运行.md)：Xcode、CocoaPods、workspace、原生桥接和 iOS 构建排障。
- [Android 文档](android/01-Android开发与运行.md)：Android Studio、Gradle、模拟器和 Android 构建排障。
- [团队 Android 环境同步与调试](android/04-团队Android环境同步与调试.md)：统一 JDK、SDK、NDK、GitHub Packages 认证、模拟器和 VS Code 启动方式。

通用文档只描述 Flutter 和业务层能力；平台文档负责各自的 IDE、原生工程、依赖管理和打包问题。

## 文档边界

文档中的模块说明以目录、类名、启动代码和路由配置为依据。部分目录历史上经历过重命名，个别业务实现仍有旧命名（例如 `wallest`、`untils`），新人定位代码时应以实际路径为准。

如果文档和代码行为不一致，以代码和运行结果为准，并在修改功能时同步更新本文档。
