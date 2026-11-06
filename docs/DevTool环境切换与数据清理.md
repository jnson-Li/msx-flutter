# DevTool 环境切换与数据清理

> 渠道命名说明：旧测试渠道名及涉及的历史命令已统一为当前 `MSXTest` / `MSXTestPlay`；同一命令中的正式渠道名使用 `MSXPro` / `MSXProPlay`。历史验证结论仍对应当时执行，本次仅更新文档，未重新执行更名后的构建命令。

## 背景与范围

旧实现选择环境后立即改 `jcEnv`，只用 SnackBar 提示重启。HTTP 线路、WebSocket、账号缓存和原生客服可能仍处于旧环境。此次将移动端切换改为“确认、暂停、保存、清理、完整重启后启用”，适用于 Android 和 iOS 的内部包／Debug 包。

本次增加了原生桥接与构建配置，首次使用必须停止调试并重新编译安装；仅热重载旧二进制不能获得新桥接。

## 修改前后

| 场景 | 修改前 | 修改后 |
| --- | --- | --- |
| 选择目标环境 | 立即改全局变量并保存 | DevTool 顶层确认框说明退出账号和清理范围；取消不做更改 |
| 确认切换 | 仍能继续操作业务 | 用无业务路由的页面替换业务树，清理成功 2 秒后自动退出，用户重新打开 |
| HTTP | 旧请求和新环境标记可能混用 | 关闭已注册的 MSXRequest 客户端、独立 Dio；拒绝后续请求及迟到响应 |
| WebSocket | 原有连接及自动重连继续运行 | 停止已有的两套通用 WebSocket 实现，禁用本进程重连、发送及消息分发 |
| 登录与缓存 | 重启后可能恢复旧环境用户与配置 | 明确清理业务键和原生登录状态；在下一进程读取账号前再次清理 |
| Debug 参数优先级 | 显式 `MSXEnv=test` 会覆盖手动选择 | 新构建首次启动使用包参数，同一构建后续启动恢复 DevTool 保存值，原生与 Flutter 一致 |
| 原生客服工作区 | 固定为构建时选择 | 冷启动按已保存环境选择；auto 下 develop/test 用测试，pre/prd 用正式；显式独立 workspace 覆盖继续有效 |
| Flutter 热重启 | 可能误以为已切换 | 原生进程标识未变化时保持阻断，不恢复业务 |
| 清理失败 | 无统一处理 | 保留事务并显示失败，允许重试；启动清理不成功时不初始化业务 |

## 事务和恢复规则

1. 将来源、目标、原生进程标识、包身份写入 `msx_pending_environment_switch` 并同步落盘。
2. 停用当前进程的业务传输，再通过原生桥接保存目标环境。`jcEnv` 在当前进程中保持原值。
3. 清理下述账号／业务缓存和客服会话。成功后显示重新打开说明，等待 2 秒，再通过原生桥接结束 App 进程。清理失败不退出，允许重试；原生仅允许可切换的内部包执行退出。
4. App 自动退出后，用户重新打开 App。原生在 SDK 初始化前选定环境；Flutter 在业务初始化和账号恢复前再次执行清理。
5. 清理成功后记录 `msx_active_environment`，删除 pending 标记，继续初始化线路、用户和业务模块。
6. 同进程热重启仍停留在阻断页。若上次在原生持久化前失败、仍允许切换且仍是同一构建，下次启动会补写原生目标并要求再完整重启；新构建忽略旧构建的切换目标，避免它覆盖新包参数。

Debug 包身份由应用 ID、编译环境和 Debug 构建标识组成。VS Code 的 preLaunchTask 使用被 Git 忽略的 `.msx_debug_build_sequence` 每次分配新的 `MSX_LOCAL_BUILD_SEQUENCE`，不再修改打包计数 `.msx_local_build_sequence`。覆盖安装后即回到新包默认环境；该规则不修改 `CURRENT_PROJECT_VERSION` 或 Android versionCode。未传序号的原生构建入口会生成独立标识。非 Debug 内部包按版本号、构建号和编译环境识别新包。正式商店用途固定 prd，原生拒绝切换请求，不使用内部包遗留的手动覆盖。

iOS 主应用的 Debug 配置必须包含 Swift 编译条件 `$(inherited) DEBUG`。仅配置 Objective-C 的 `DEBUG=1` 不会启用 Swift 的 `#if DEBUG`。此前缺少该条件时，原生错误地使用非 Debug 包身份，即使调试构建序号变化也会恢复旧环境；现已补齐主应用配置。回归测试 `test/tool/ios_debug_environment_test.dart` 使用实际主应用编译条件编译原生环境决策代码，覆盖新 Debug 构建恢复包环境、同一构建保留手动选择、非法缓存回退及禁止切换场景。

不调用业务后端的 Token 撤销接口，本次是本地退出和会话清理；接口参数及数据协议未修改。

## 启动参数与环境切换优先级

### Debug 调试时，只需记住两件事

| 你做了什么 | 打开后使用哪个环境 |
| --- | --- |
| 在 DevTool 切换环境，然后关闭再打开 App | 保留你刚选择的环境 |
| 在 VS Code 重新 Debug 构建，并覆盖安装 App | 首次启动使用新包指定的环境，之前保存的环境不生效 |
| 重复覆盖安装完全相同的包（构建标识没变） | 仍使用之前保存的环境 |

**覆盖安装新构建时，以新包为准。** 例如，之前在 DevTool 保存了 pre，新包指定 test，覆盖安装后首次进入 test。之后再用 DevTool 切到 pre，日常关闭再打开仍会保留 pre，直到下次覆盖安装新构建。

例如，VS Code 启动配置写的是 `MSXEnv=test`：

1. 按 F5 构建安装，App 进入 **test**。
2. 在 DevTool 选择 **pre**，确认后 App 清理数据并退出。
3. 从桌面重新打开，仍是 **pre**；以后关闭再打开也保持 pre。
4. 再次按 F5 构建并覆盖安装，App 回到 **test**。

因此不需要移除 `MSXEnv=test`，也可以使用 DevTool 切换。该参数决定重新构建安装后的起始环境，日常重开 App 则保留你的选择。

### 其他包和参数

- 商店包（`MSX_PACKAGE_PURPOSE=store`）：固定 prd，不能切换。
- 其他不允许切换的正式包：使用打包时指定的环境。
- 允许切换的内部 Release 包：同一包保留选择；版本号、构建号或包内环境变化后，使用新包指定的环境。
- 没有保存过选择：使用包内环境。`MSXEnv` 优先于兼容参数 `MCMEnv`；两个参数都不提供时默认 prd。
- 环境名称：`develop` 开发、`test` 测试、`pre` 预发、`prd` 生产配置。实际线路以 `msx_line_switch_env.dart` 为准。

判定依据是构建身份，不是启动次数。热重载／普通热重启不是新构建；Attach 不应重置保存值。重复安装完全相同的现成产物、复用相同构建序号的缓存产物仍视为同一构建。VS Code 标准 Debug 入口每次运行 preLaunchTask 分配新序号；手动复用序号的自定义入口须自行确保新构建标识变化。

`ENABLE_DEVTOOL=true` 控制内部调试入口，不覆盖 `store` 限制，也不改变环境参数优先级。`INTERCOM_WORKSPACE` 只覆盖客服工作区；`auto` 时按最终业务环境映射，`test` / `production` 时显式指定，不能据此推断业务 API 环境。推送渠道由构建用途选择，不随 DevTool 切换。

优先级实现入口：`msx_dev_tool_sp.dart`（Dart 解析说明）、`MSXEnvironmentBootstrap` / `MsxEnvironmentBootstrap`（SDK 初始化前解析）。iOS 由 `generate_push_config.rb` 生成参数元数据，Android 由 `build.gradle.kts` 生成 BuildConfig。

### 构建标识存在哪里

构建标识用于回答“保存的环境是不是这次安装的包选的”。它在构建时生成并随安装包携带，不会每次打开 App 都生成。

| 位置 | 保存内容 | 作用 |
| --- | --- | --- |
| 工程根目录 `.msx_local_build_sequence` | 本机打包递增计数 | iOS／Android 打包入口分配展示序号；默认路径可由 `MSX_BUILD_SEQUENCE_FILE` 覆盖 |
| `.dart_tool/msx_debug_build_sequence` | 本机 Debug 递增计数 | VS Code Debug 和日常 `rps run` 分配序号，不改动打包计数 |
| `.dart_tool/msx_local_build_sequence.json` | `MSX_LOCAL_BUILD_SEQUENCE` | 把本次序号传给 Flutter、iOS 和 Android 构建；随 `.dart_tool` 目录保持 Git 忽略 |
| iOS 生成的 `ios/Flutter/PushConfig.plist` | `debugBuildIdentity` | 打包进 App，原生启动时读取 |
| Android 生成的 `BuildConfig` | `MSX_DEBUG_BUILD_ID` | 编译进 App，原生启动时读取 |
| iOS App 沙盒的 UserDefaults | `msx_dev_env`、`msx_dev_env_package` | DevTool 切换时保存选择的环境，以及该选择所属的完整包身份 |
| Android App 沙盒的 SharedPreferences `msx_environment` | `environment`、`package` | 与 iOS 相同；文件位于应用私有目录 `shared_prefs/msx_environment.xml` |

完整 Debug 包身份由“应用 ID + 包内环境 + 构建标识”组成。启动时，包内身份与本地保存的身份一致，就恢复 DevTool 选择；不一致，就采用新包参数。切换未完成时，MMKV 的 `msx_pending_environment_switch` 也保存该身份，避免旧包的切换任务覆盖新包。

未传 `MSX_LOCAL_BUILD_SEQUENCE` 的构建入口，由 iOS 生成脚本／Android Gradle 为本次构建生成 UUID。Debug 使用 `.dart_tool/msx_debug_build_sequence` 独立计数，序号通过 `.dart_tool/msx_local_build_sequence.json` 传入 Flutter；因此运行 Debug 不会修改打包使用的 `.msx_local_build_sequence`。以上均不修改 `CURRENT_PROJECT_VERSION`、versionCode，也不需要同步后端；仅根目录计数文件 `.msx_local_build_sequence` 放开 Git 忽略。`.dart_tool` 下文件和 iOS 生成 plist 保持忽略。

## 清理与保留边界

### 清理

- Flutter 用户缓存 `jc-userinfo`，请求层和内存账号／风控凭据。
- 原生账号 Token、iOS 用户 ID／姓名等账号资料，以及账户本地解锁状态。
- 现货、币种、杠杆、合约 U/B、ETF、P2P、RWA 配置与汇率业务缓存。
- 应用账号的本地认证／手势开关、充值提醒列表。
- Intercom 会话、WebView Cookie；iOS 按站点记录、Android 按 origin 清理 `msx.tech`、迁移期旧站点和 `msxzcun.click` 及其子域的站点存储。

具体 MMKV allowlist 位于 `msx_environment_switch.dart` 的 `cacheKeys`。不会对键名做模糊匹配，不会调用 clearAll。新增持久化业务缓存必须先归类，再添加到该清单或实现环境命名空间。

### 保留

- 钱包数据库、私钥、助记词、Keystore、Keychain 和钱包备份。
- 独立 DApp 的 origin 本地存储；Cookie 清理可能使其需要重新登录，但不删除钱包凭据。
- 语言、主题、涨跌颜色、一般 UI 偏好、调试代理及展示构建序号。

资产、持仓、订单等内存状态随完整进程重启重建；没有声称对所有永久 Controller 做了运行中热切换。非 MSXRequest 的第三方网络、链上 RPC、推送 SDK 不在统一 HTTP 停用范围内；它们不会获得新的 `jcEnv`，业务界面已被替换。已提交到服务器／链上的操作不会被本地切换撤销。

## 主要代码

- `lib/msx_dev_tool/msx_environment_switch.dart`：持久化事务、启动恢复、业务键及站点清理。
- `msx_environment_switch_gate.dart`：仅当前进程有效的传输停用注册表；正常释放的 V2 Socket 注销回调，其他应用级传输随进程释放。
- `msx_environment_restart_app.dart`：准备／成功／失败阻断页，失败重试，禁止返回业务。
- `msx_dev_tool_net_env.dart`：确认操作，不再直接写运行中的环境变量；弹窗插入 Mana 顶层 Overlay，防止主导航弹窗被调试浮层遮挡。文案和语言取自主应用，取消、关闭调试页时释放弹窗与点击锁。
- `msx_dev_tool_sp.dart`、`main.dart`：在账号恢复和业务请求之前完成环境解析及清理。
- `MSXRequest`、`JCWebSocket`、`JCWebSocketV2`：统一停止业务传输。
- iOS `AppDelegate.swift`、Android `App.kt` 及各自 Flutter channel 注册处：冷启动环境、进程身份、原生账号清理和客服工作区。
- `generate_push_config.rb`、`android/app/build.gradle.kts`：携带两套公开客户端配置及内部包开关，不包含服务端管理密钥。

## 验证及尚未覆盖

以下双端完整构建结果为首版环境切换实现的验证；后续调整按文末各记录为准，不能视为已运行切换或主动退出验收。

- 新增 Dart 文件已通过 FVM 格式化。
- 相关 9 个 Dart 文件静态分析没有 error；原有 2 个 warning、9 个 info，主要为启动动画未使用字段、旧 DevTool Radio 和历史代码提示。新增 3 个 Dart 文件未产生告警。
- 多语言源文件更新 8 种语言，并执行 `bash tool/ensure_l10n_generated.sh --force`；生成器及清单更新成功，没有手工修改生成文件。
- `ruby -c scripts/generate_push_config.rb`、修改的两个 Swift 文件语法解析通过。Swift 语法解析不是完整编译或真机运行。
- `pod install --no-repo-update` 成功，仍有工程原有自定义 xcconfig 和旧 Crashlytics Runner 路径提示。
- `android/./gradlew :app:compileMSXTestDebugKotlin --offline`：成功（BUILD SUCCESSFUL），包含 Flutter Debug 编译及 Android 原生代码编译。该命令未运行单测、未安装或启动 App。
- `git diff --check`：通过。
- `lib/l10n/generated` 不属于 Git 跟踪范围，生成结果留在本地；已更新受版本管理的 ARB 和 `l10n_manifest.json`。
- iOS `xcodebuild -quiet -workspace ios/MSX.xcworkspace -scheme Runner -configuration Debug -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO SKIP_CRASHLYTICS=true build`：成功（退出码 0），未安装或启动 App；依赖与构建脚本仍有原有 warning。
- 未新增或执行单测，未完成双端实际切换／重新登录验收；静态及编译检查不能替代登录态与数据边界回归。

运行验收应覆盖：取消操作、同环境点击、并发点击、未登录／已登录、test→pre、pre→prd、完整重启、Flutter 热重启、清理失败／重试、切换中强制关闭、内部包覆盖安装、正式包忽略内部环境、客服身份与工作区、钱包及偏好保留、旧请求／Socket 迟到消息。

## 外部配置限制

当前工作区的 prd 默认地址和远程线路列表均使用预发（`msx_line_switch_env.dart`），符合项目现阶段约定。本次 Debug 优先级调整未修改线路来源；切换到 prd 采用该文件当前规则，不能据此认定它连接独立正式后端。

显式 `INTERCOM_WORKSPACE` 或 `intercomWorkspaceOverride` 仍优先于自动映射；使用强制覆盖时，应由配置者保证后端客服 JWT 对应同一 workspace。真实生产域名、SDK 后台配置和推送渠道仍需按发行配置维护。

## 主动退出调整验证（2026-10-16，历史构建记录）

- `fvm dart analyze lib/msx_dev_tool/msx_environment_switch.dart lib/msx_dev_tool/msx_environment_restart_app.dart lib/msx_dev_tool/msx_dev_tool_sp.dart lib/msx_env_config.dart`：通过，No issues found。
- `ruby -c scripts/generate_push_config.rb`、修改的 AppDelegate Swift 语法解析：通过。
- `bash tool/ensure_l10n_generated.sh --force`：成功，8 种语言确认／退出提示及清单已更新。
- `android/./gradlew :app:compileMSXTestDebugKotlin --offline`：成功，BUILD SUCCESSFUL。
- 上述 iOS 模拟器完整构建命令：当时成功，退出码 0。该历史记录不代表后续规则调整已完成运行验收。
- `git diff --check`：通过。
- 未新增或执行单测，未安装启动 App；尚需实际验证确认／取消、清理失败重试、成功后延迟退出、桌面重开、Debug 参数覆盖保存值、无参数恢复保存值、钱包保留等场景。编译结果不代表已完成这些运行验收。

## 同一 Debug 构建允许切换调整验证（2026-10-16）

- 相关 3 个 Dart 文件执行 `fvm dart analyze`：无 error／warning，保留旧 DevTool 的 7 个 info。
- `ruby -c scripts/generate_push_config.rb`、AppDelegate Swift 语法解析：通过。
- `bash tool/ensure_l10n_generated.sh --force`：成功，8 种语言已改为当前规则，删除旧锁定提示。
- `android/./gradlew :app:compileMSXTestDebugKotlin --offline`：成功，BUILD SUCCESSFUL。
- iOS 模拟器完整构建（与前述 `xcodebuild` 命令相同）：成功，退出码 0；`git diff --check` 通过。
- 未新增或执行单测，未安装启动 App。本次还需要运行验证：test 构建→DevTool 切 pre→重开保持 pre→新 test 构建覆盖→首次启动 test；旧 pending 遇到新构建、同环境覆盖、客服工作区和钱包保留也未完成运行验收。

## iOS Debug 覆盖安装修复验证（2026-10-16）

- 修复前新增原生回归测试复现失败：两个不同构建序号得到相同包身份；补齐主应用 Swift `DEBUG` 编译条件后通过。
- `fvm flutter test test/tool/ios_debug_environment_test.dart test/msx_dev_tool/msx_dev_tool_sp_test.dart test/msx_untils/msx_push_config_parser_test.dart`：34 项全部通过，包含实际 Swift 环境决策编译执行、Dart 环境优先级与 iOS 配置生成回归。
- `fvm dart format test/tool/ios_debug_environment_test.dart`、`fvm dart analyze test/tool/ios_debug_environment_test.dart`：完成，分析无问题。
- `plutil -lint ios/MSX.xcodeproj/project.pbxproj`、`git diff --check`：通过。
- 本轮未重新完整构建或在设备覆盖安装；原生决策测试隔离了 SDK 和实际账号存储，完整 App 的覆盖安装与登录态清理仍需设备验收。


## Debug 独立计数验证（2026-10-21）

- `fvm flutter test --reporter expanded test/tool/debug_build_sequence_test.dart test/msx_dev_tool/msx_dev_tool_sp_test.dart`：16 项通过。覆盖 iOS／Android 连续启动、首次计数迁移、无打包计数、非法参数／计数、并发递增及环境选择规则。
- `fvm dart analyze test/tool/debug_build_sequence_test.dart`：无问题；`ruby -c scripts/prepare_flutter_debug_build_sequence.rb`：Syntax OK。
- `test/tool/ios_debug_environment_test.dart` 已尝试执行，但当前 Xcode 工程中存在未解决的 Git 合并冲突，无法解析工程配置，未进入原生测试；本次未完成模拟器安装启动验证。
- 首次创建独立 Debug 计数时会读取打包计数作为起点，不写回该文件；若打包计数本身含冲突或非法内容，须先解决，不能静默忽略。
