# Web3 钱包与安全钱包、金库停用前后对比

后续清理已从 App 路由表撤下独立 Web3 钱包和安全钱包、金库的旧链接重定向。旧地址按普通未匹配路由处理。下文记录首次停用时的行为与验证。

## 背景与范围

2026-11-06 确认独立 Web3 钱包及安全钱包、金库全部停用。本次删除这些功能的专属客户端实现，同时保留现货、合约、支付、KYC 和普通身份认证仍使用的公共组件。

该停用不等于停止普通交易所钱包的充值、提现、资产列表或资金历史。先前进行的质押赚币清理是另一项独立变更，不属于本说明的 Web3 停用范围。

## 行为前后对比

| 场景 | 修改前 | 修改后 |
| --- | --- | --- |
| Web3 创建、导入、备份、转账、Swap、DApp、WalletConnect | 页面与服务仍在项目中，部分普通入口被隐藏 | 专属页面、Controller、服务、签名插件及相关依赖移除 |
| 安全钱包、金库 | 现货资产页及币种详情仍有信息、余额查询和入口代码 | 专属信息查询、余额查询、入口和业务页面移除 |
| 旧钱包或金库链接 | 路由可加载业务页面，部分页面依赖钱包状态或 extra 参数 | 兼容路由直接回到首页，不读取原钱包状态 |
| App 启动 | 初始化钱包专属 SQLite 数据库 | 不再初始化钱包数据库 |
| 普通生物识别启用提示 | 提示组件混在私钥/助记词提示组件中 | 迁出为独立公共组件，只保留生物识别启用提示 |
| 支付、KYC、合约等公共组件 | 依赖 Web3 目录中的基础类、扩展和组件 | 引用迁出的公共实现，原有行为保持 |
| RPC 调试代理 | 通过本地 wallet_core 插件提供的基础类接入 | 独立 Dio 客户端，保留代理、网络采集及错误传播能力 |

示例：`/web3WalletContainer`、`/web3WalletEntry/import` 及 `/wallet/spot/safety_wallet/withdraw` 的旧链接都会回到 `/`，即使没有钱包、地址或 extra 参数也不重新打开已退役功能。

## 数据边界

- 不执行删除设备钱包数据库、清空安全存储或清除私钥、助记词的操作。
- 不把已有钱包数据迁移到其他账户或服务；客户端停用后无法通过原页面管理这些数据。
- 不修改服务端账户、资产、链上余额或历史记录。
- `sqflite` 等仍被日志队列使用的公共依赖继续保留。
- 原有图片及 ARB 文案未按名称批量删除；部分资源仍被公共组件复用，进一步清理需单独核对引用并按生成流程处理。

## 主要模块

- `lib/msx_web3_wallet/`、`lib/msx_biz/msx_web3_assets/`：专属实现已移除。
- `library/wallet_core/`：移除插件跟踪源码与对应协议生成代码，停止双端插件注册。
- `lib/msx_router/msx_retired_web3_routes.dart`：独立钱包旧链接兼容壳，仅提供返回首页的重定向。
- `lib/msx_biz/msx_main/msx_index.dart`：安全钱包、金库旧路径同样回到首页。
- `lib/main.dart`、首页模式组件、现货资产页面及 Controller：移除钱包初始化、入口和专属请求。
- `lib/msx_common/msx_base/`、`lib/msx_common/msx_utils/`、`lib/msx_extension/`、`lib/msx_widgets/msx_shared/`：接收仍有非钱包调用方的公共实现。
- `pubspec.yaml`、`pubspec.lock`、`ios/Podfile.lock` 及插件注册文件：通过依赖工具同步删除 wallet_core、WalletConnect、Solana 等钱包独占依赖；保留其他业务所需依赖。CocoaPods 同时重算了部分本地插件 podspec 校验值，没有借此升级其他 Pod 版本。

## 测试与验证

钱包专属的链交易集成测试、Swap Controller 测试，以及仅测试旧钱包格式化器的测试随对应功能退役；这些实现已经没有非钱包生产调用方，公共金额工具的回归仍保留。公共金额测试保留原有精度断言，改为使用明确的协议精度夹具，不再为测试加载已退役钱包链配置；资源清单与资源加载断言继续保留，移除的是原地址簿序列化专属场景。

新增退役路由测试覆盖所有独立钱包旧路径与金库旧路径，分别验证无参数和携带旧查询参数时返回首页。新增生物识别提示测试覆盖确认和取消操作。

实际执行：

```bash
fvm flutter pub get --offline
bundle exec pod install --project-directory=ios
fvm flutter test test/msx_wallets/msx_retired_web3_routes_test.dart test/msx_common/msx_exact_money_test.dart test/msx_common/msx_rpc_proxy_test.dart test/tool/msx_resource_paths_test.dart test/msx_finance/msx_retired_pledge_entry_test.dart test/msx_security_center/msx_security_fa_item_check_page_test.dart test/msx_login/msx_local_auth_lifecycle_policy_test.dart test/msx_login/msx_biometric_enable_dialog_test.dart test/msx_spot_funds_history/msx_spot_funds_history_main_tabs_test.dart test/msx_biz/msx_main/msx_common/msx_wallet_tab_helper_test.dart --reporter expanded
fvm dart analyze lib test
git diff --check
```

最终上述 10 个定向测试文件共 40 项通过，其中包含此前质押清理的 5 项测试。测试覆盖退役路由、共用金额与 RPC、资源加载、生物识别提示、身份验证、资产 Tab 及资金历史。未执行本地全量单测。

全源码及测试静态分析未发现 error，但仓库仍有风格与维护性告警，不能称为全量 analyze 无告警通过。最终关键文件的定向分析仅报告普通认证管理器已有的空构造函数样式 info。

依赖更新和 Pod 安装成功，生成的插件注册及锁文件不再包含 wallet_core。Pod 安装仍提示工程使用自定义 Profile 基础配置；本次不调整已有签名配置。尚未执行 Android/iOS 安装包构建及模拟器、真机复测。

## 2026-11-06 恢复到最新主干

本次从最新 `origin/main_qa`（`d4839784`）创建 `codex/restore-wallet-retirement`，恢复历史提交 `6363c7e9`；当前业务分支仅包含质押清理 `488ec8db` 与钱包停用 `6363c7e9`；AI 同步规则 `f522dff3` 由独立规则分支和 MR 恢复。域名盘点的两处冲突按最终退役状态整合，保留主干已更新的 MSX 包名与渠道说明。

重新执行上述离线依赖解析、Pod 安装及 10 个定向测试文件，40 项测试通过。恢复的 16 个新增或迁入 Dart 文件格式检查无变化，新增单测文件均不超过 1000 行。重新分析 `lib test` 未发现 error，但仍报告 warning 和 info（共 2994 项），不能称为全量静态分析无告警。迁出的公共组件仅保留布局尺寸使用的浮点值，本次未新增资金运算；公共金额精度和 RPC 回归通过。未运行全量单测及双端安装包构建。

## 2026-11-07 补齐 Android 原生依赖清理

`main_qa` 中的 `3f0ffa40` 删除了钱包 Flutter 插件，但遗漏了宿主 App 单独声明的 `com.trustwallet:wallet-core:4.2.15`、专属 Maven 仓库及混淆规则。旧插件另有 `4.3.6` 依赖；删除插件后更高版本不再参与解析，宿主残留的 `4.2.15` 仍会被请求。打包机日志确认 `mergeMSXTestInternalNativeLibs` 因下载该版本 POM 时收到 GitHub Packages 的 `401 Unauthorized` 而失败，同时还有 Google Maven 连接超时。此前是否命中过更高版本缓存、此次凭据为何被拒绝，尚无打包机证据。

本次删除宿主中的废弃原生依赖、钱包专属 GitHub 仓库及凭据读取、Trust Wallet 混淆规则。Android 原生源码没有该 SDK 的剩余引用，其他业务仍使用的依赖和仓库保持原样。普通交易所资产、充值、提现等功能不因此重新接入或停用；Android 不再为已退役钱包下载 AAR，也不再需要该仓库的 GitHub Token。通用环境和 Android 环境文档已同步。

新增 `test/tool/android_retired_wallet_dependencies_test.dart`（65 行），检查 Flutter 依赖及锁文件、Android Gradle 声明、仓库与凭据设置、原生源码和混淆规则，防止只删插件却保留宿主依赖的情况再次发生。

实际验证：

```bash
fvm dart format test/tool/android_retired_wallet_dependencies_test.dart
fvm flutter test test/tool/android_retired_wallet_dependencies_test.dart test/tool/android_package_config_test.dart test/msx_wallets/msx_retired_web3_routes_test.dart --reporter expanded
fvm dart analyze test/tool/android_retired_wallet_dependencies_test.dart
(cd android && ./gradlew --offline :app:dependencyInsight --configuration MSXTestInternalRuntimeClasspath --dependency wallet-core --console=plain)
git diff --check
```

3 个定向测试文件共 14 项通过，新增测试静态分析无问题。Gradle 检查成功，失败变体的运行时依赖中没有匹配的 `wallet-core`。未执行本地全量单测或完整 APK 打包；打包机需同步修复后重跑原任务，Google Maven 的网络连通性仍需由该环境确认。
