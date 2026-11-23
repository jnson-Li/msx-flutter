# C2C 与法币交易下线及支付模块拆除方案

后续清理已移除 C2C、快捷买币和旧 JuCard 链接的专用首页回退。冷启动使用普通未匹配路由处理，运行中收到旧内部链接时保留当前页面。下文保留业务下线各阶段的历史安排。

- 基线为 `origin/main_qa` 的 `b1d5c832`，实施分支为 `codex/remove-c2c-fiat-pay`。
- C2C／法币交易、JuPay 和旧 JuCard 的客户端入口已下线。首阶段验证见第 6 节，JuPay 和旧 JuCard 的增量见第 7、8 节。
- 已知业务前提为 C2C/P2P 无需保留，法币交易已关闭。客户端需要撤下残留入口、停止调用相关服务，并处理旧链接。

## 1. 下线范围与保留能力

| 场景 | 基线行为 | 计划行为 |
| --- | --- | --- |
| C2C/P2P 场外交易 | 渠道配置可以露出部分入口，理财补币、旧链接和内部路由仍有独立调用 | 下线广告、买卖、商家、收款方式、价格提醒、订单、聊天、申诉、分享链接和口令；新版本不再进入交易流程或发起相关请求 |
| 交易页「法币」 | `hindLegalTender == false` 时追加 Tab，点击进入 P2P | 移除 Tab 及其专用跳转；旧渠道配置也无法恢复入口 |
| 第三方快捷买币 | 复用 P2P 首页和订单页；主菜单多处已隐藏，旧链接仍可达 | 方案按法币买卖一并下线，覆盖第三方报价、选币、下单、渠道跳转和订单入口；评审时单独核对是否仍有独立投放或存量订单回跳。若须保留，先迁出第三方页面和订单入口再删除 P2P |
| 资产充值、理财补币 | 数字货币充值与 C2C/买币可能出现在同一界面 | 保留数字货币充值及已有站内交易入口，去掉 C2C/法币买币选项及分隔间距 |
| 资金账户和常规划转 | 默认展示的「资金账户」使用 `MSXWalletNewFundingPage`；JuPay 账户另由 `showFunds` 控制 | 保留默认资金账户、资金记录及其现有划转规则。JuPay 账户和现货双向划转按后续支付拆除范围处理 |
| 币种显示 | 资产估值仍使用辅助币种和汇率；KYC 等页面仍使用国家信息 | 保留估值、法币符号、计价币切换、国家码及通用实名认证。清理按业务调用方判断，不按 `fiat`、`country` 等词批量删除 |

首阶段落地 C2C/P2P 和法币交易下线。若最终目标为删除整个 `lib/msx_pay/`，还需确认 JuPay、JuCard、扫码支付、地区支付通道和汇款的退役范围，见第 4 节。

## 2. 首阶段改动清单

| 模块 | 代码位置与现状 | 拆除细节 |
| --- | --- | --- |
| 首页、现货资产、资产充值 | `lib/msx_home/msx_new/msx_dialog/msx_add_founds_dialog.dart` 由首页余额卡、现货资产和通用充值入口调用；`lib/msx_biz/msx_main/msx_wallet_main/msx_widgets/msx_trade_coins_page.dart` 由 `MSXWalletsRouters.addFounds` 构建 | 移除普通充值的 C2C 选项，保留链上充值、登录和创建密码校验。两处 `type == "1"` 分支要按实际调用区分，其中首页弹窗该分支是从现货转入 JuPay。JuPay 保留期间，保留有调用的划转选项及对应文案 |
| 交易主页面 | `lib/msx_spot_trade/msx_main_trade_page.dart` 动态组装现货、合约、RWA、股票、链上、事件交易和「法币」 | 移除法币项和专用点击逻辑，核查 `MSXJCTabController` 的普通/特殊 Tab 回调及页面列表，避免隐藏部分市场后最后一个正常 Tab 仍触发 P2P 或索引错位 |
| 理财 | `lib/msx_biz/msx_finance/msx_dialog/msx_finance_add_balance_dialog.dart`；理财宝和鲨鱼鳍余额不足时可进入 | 删去调用 `pushP2pTrading` 的「买币」行，保留充值和现货交易，并回归带入币种、弹窗关闭和页面返回 |
| 钱包及个人中心 | `msx_wallet_functions_widget.dart`、`msx_wallet_functions_widget_v2.dart`、`msx_wallet_spot_controller.dart`、`msx_home_purchase_dialog.dart`、`msx_personal_center_page.dart` | 清理旧买币弹窗及调用点、已注释的买币菜单项及分发分支；同时检查资产总览、币币、股票、链上和理财页复用的充值/划转按钮，保留有效路径 |
| 场外交易主体 | `lib/msx_pay/msx_p2p/`，包含用户端及商家端页面、广告、收款方式、订单、聊天、申诉、价格提醒、市场选择、模型与 Repository | 入口及跨模块依赖迁出后删除。同步撤掉 P2P 首页的 `juc2c` 剪贴板口令读取和广告解析，其他业务的剪贴板处理照常 |
| 第三方买币 | `lib/msx_pay/msx_third_pay/`、`lib/msx_apis/msx_third_pay/msx_pay_repository.dart`；`pushThirdParty` 目前进入 `MSXP2pRouters`，第三方支付渠道和下单页面也会回到 P2P 订单列表 | 与快捷买币旧链接、订单 Tab 一起下线。若评审要求保留独立订单查询，先迁出路由、模型和订单筛选，检查历史订单回调再删 P2P |
| 资金历史 | `lib/msx_spot_funds_history/` 和 `lib/msx_apis/msx_spot_funds_history/`；默认 Tab 已隐藏 `OTCBuy`，仍保留买币历史页面、订单筛选和 API 引用 | 清理 P2P／第三方买币历史视图和专用请求。旧 `index=OTCBuy` 保持回退到首个可见 Tab；核对不展示充提的入口能回到首个有效 Tab。充值、提现、划转、现货/RWA 成交、理财和 Launchpad 记录继续可用 |
| 启动、渠道和缓存 | `lib/main.dart`、`msx_p2p_market_config_repository.dart`、`msx_config_prefs.dart`、`msx_channel_config_model.dart` | 移除启动时的 P2P 市场配置预取、缓存读写和专用请求。停止使用 `hideC2C` 控制客户端入口；`hindLegalTender` 仍被 JuPay 首页和 KRW 控制器读取，待对应通道迁移或退役后再删。升级时可忽略历史 `p2pMarketConfig`，如需迁移只清理专用键 |
| WebSocket | `lib/msx_apis/web_socket/p2p_chat_socket_manager.dart`、`web_socket_manager.dart`、`web_socket_manager_v2.dart` | 清理专用聊天客户端及仅服务 OTC 的登录、发消息和分发逻辑。核对引用后撤销专用订阅、重连和监听；保留行情、私有订单和其他业务共用的连接管理 |
| 公共依赖 | `MSXPdfScreen` 位于 P2P 目录，`msx_routers_host.dart` 用它打开通用 Android PDF；JuCard 和 KRW 申诉复用 P2P 文件校验，Savo、汇款和第三方买币引用 `msx_p2p_keys.dart` | 先迁出仍有调用的 PDF 组件、文件检查和共用常量，保持文件类型、大小限制、PDF 打开和错误行为。按常量实际用途区分共用协议值和 P2P 专属键 |

### 旧链接及外部入口

1. 核对 `msx_Routers.dart` 的 `MSXP2pRouters.routersList` 和第三方路由表，以及 `msx_uri_routers.dart`、`msx_routers_host.dart`、`msx_redirect_route_handler.dart`、原生路由及通用 WebView 跳转。下线范围包括 `/p2p/*`、`/otc/chat`、`/p2p-trading/detail`、`/quick-buy/p2p-trading`、`/quick-buy/third-party-payment` 和 `/quick-buy/order`。
2. 优先复用 `MSXUnavailableRoutes` 的旧链接回首页行为。核对 `msxpro://app.com`、历史 `jcappinternal://jcapp.com`、相对路由及带参数链接，拦截应在交易页面创建和发起请求之前执行。资金记录的 `index=OTCBuy` 使用其自身 Tab 回退。外部 HTTPS 链接和其他有效内部路由继续按原分发。
3. 从 `lib/msx_router/routes_config.yaml` 清理对外暴露的已退役路由，按仓库流程同步生成的路径、参数、导航、路由测试页及 `App路由清单.md`。协调 H5、推送、运营位、订单通知和广告分享停止投放旧链接；客户端保留兼容兜底，以覆盖已发出的链接。
4. 盘点法币交易专用资源、ARB 文案、埋点、分享模板及依赖。共享图标和服务端错误码需要核对剩余调用与下发契约；`OTC_JU_PAY_*` 等有协议键测试约束，不能按前缀整体清理。修改源配置后重新生成资源和本地化代码。

## 3. 首阶段实施顺序

1. 固化现有入口及旧链接回归测试，梳理第三方订单回跳和外部投放。先移除用户入口、收口旧链接并停止 P2P 初始化。
2. 迁出 PDF 等保留能力，拆掉 P2P 和第三方买币的互相引用。删场外交易页面、Repository、配置缓存、聊天和历史视图，复查启动、登录退出和路由正常。
3. 清理确定无调用的文案、图标、路由配置、埋点和依赖，生成对应产物并更新路由清单。按功能拆分提交，使入口、路由及其直接依赖能一起验证。

## 4. 支付目录的原始依赖盘点

| 目录或能力 | 仍需处理的调用 | 退役或迁出条件 |
| --- | --- | --- |
| `msx_pay/msx_pay`、`msx_pay/msx_web`、`msx_pay/msx_gateway` | `/ju_pay_home`、扫码及网关回调、公共 WebView 的 `msxPayFunction`、`MSXPayService.start/close`、首页登录/退出和资产刷新 | 确认扫码、收付款、订单、退款和 H5 合同的处置，移除专用路由、桥方法和生命周期调用。普通扫码、App 路由和公共 WebView 的登录处理照常 |
| `msx_pay/msx_card` | `/jucard/landing`、`/jucard/authorization`、卡服务及国家限制；`/xcard` 和 `/xcard/main` 的 URI 分发会切换到主界面卡片 Tab | 按实际 builder 和 Repository 确认旧 JuCard 路由、卡片余额、交易记录和授权回调的去向。将主界面卡片 Tab、`lib/msx_biz/msx_xcard/` 和 `/global-transfer` 作为保留能力核对，确认其依赖后再拆旧卡。保留公共国家码查询，仅解除旧卡专属限制依赖 |
| `msx_pay/msx_krw`、`msx_pay/msx_vnd`、`msx_pay/msx_aeon`、`msx_pay/msx_savo`、`msx_pay/msx_deposit`、汇款及活动子目录 | 渠道充值、银行绑定、申诉、扫码、汇款以及 `/ju_pay_home/savo_buy` 等入口；启动支付服务时创建 Aeon 和 KRW 控制器 | 逐个确认入口、SDK、API、订单及回调。在对应服务退役后删除专用 Repository、模型和资源，避免删掉共用充值、活动或原生依赖 |
| JuPay 资产与划转 | 已移除旧钱包资金页及其控制器。其余涉及资产页与总览、`MSXWalletTabHelper`、`msx_transfer_main.dart`、币种选择、`msx_apis/msx_pay/` | 余额及历史访问方案落实后，统一处理资产 Tab、总览、账户选择、余额查询和提交校验。旧链接带入 JuPay 账户时显示不可用或返回安全页面，避免替换成另一账户后继续提交。保持其余账户的服务端枚举值及默认划转规则 |
| 公共工具 | 事件交易订单原先依赖支付目录的时间格式化工具，现已迁至 `msx_extension/msx_timestamp_format_extension.dart`；其他目录下可能仍有支付常量、数据模型和组件引用 | 迁移事件订单时间格式化并保持日期、时区和空值显示。检查 `msx_constants`、`msx_discover`、`msx_event`、`msx_widgets` 的调用方；仅在保留功能与支付目录解除依赖后删除目录 |

上线前由产品、服务端和运营确认各渠道的入口配置、未完成订单与申诉、退款与回调、用户余额和历史记录的访问方式。若仍需提供存量服务，可以按订单或余额只读收口，并给用户明确入口和截止条件。客户端下线后，旧客户端及服务端接口仍需按各自的支持周期处理。若新版本出现旧链接或记录访问问题，回滚对应发布或修复兼容入口；已删入口无法通过旧渠道开关恢复。

## 5. 测试与验收

| 验证点 | 预期和回归范围 |
| --- | --- |
| 渠道配置和页面 | 用旧配置显式打开 C2C/法币，以及缺省、加载失败的配置验证入口均不出现。覆盖交易 Tab 的不同组合、末尾 Tab 和横滑切换；首页、资产及理财充值选项仍可用 |
| 路由和历史 | 覆盖新旧 Scheme、相对路径、带 query 的 P2P 聊天/订单、快捷买币和订单入口。验证安全回退、不创建退役页面、不访问退役 API，并覆盖有效路由和 `OTCBuy` 回退 |
| 请求和生命周期 | mock 网络、WebSocket 和本地缓存。验证冷启动、未登录、登录、刷新及退出不再初始化 P2P 或订阅 OTC；现货和合约行情、私有订单订阅仍工作。后续移除 JuPay 服务时补相同生命周期回归 |
| 资金和共用能力 | 验证资金账户、站内划转、数字货币充提、交易/划转历史、理财补币、普通扫码和 Android PDF。保留 JuCard 时验证文件格式和大小限制；迁移事件订单时间工具时验证边界与显示 |
| 端到端 | Android 和 iOS 验证冷启动及运行中打开旧链接，检查 H5、推送和扫码的原生跳转；保留能力用对应渠道配置复测 |

实现时同步在 `test/` 补齐直接对应的行为测试。可沿用 `msx_spot_funds_history_main_tabs_test.dart`、`msx_wallet_tab_helper_test.dart`、`msx_wallet_transfer_entry_test.dart`、`msx_funding_transfer_rule_test.dart`、现有交易主页、路由和 WebView 测试的夹具。用项目锁定 SDK 执行 `fvm flutter test <相关测试文件>`、`fvm dart analyze <涉及文件>` 及适用的格式和生成一致性检查。只有影响分析显示定向验证不足时才追加本地全量，MR 按仓库现有流程执行全量。

## 6. 首阶段实际交付与验证

- 已删除 P2P 和第三方买卖的页面、路由注册、专用 Repository、行情预取、OTC 聊天与买币历史界面。旧路由统一由 `MSXUnavailableRoutes` 回首页；旧买币记录参数仍可解析，页面选中首个可见记录。历史账单类型和服务端错误码文案继续保留。
- 已清理首页、资产、理财、交易主页面及 JuPay 中的 C2C 和快捷买卖入口。保留数字货币充值、理财补币里的交易入口、JuPay 账户及划转、Savo 入金、JuCard、地区支付与汇款。通用 PDF 已移至 WebView 模块；卡申请和 KRW 申诉改用迁出的文件校验；Savo 与汇款继续共用原有的加载占位和颜色。
- 同步移除了路由源配置、生成路由和路由清单中的 P2P 条目。旧生成器使用过时的路径与模板，按配置核对后仅同步移除了退役路由的生成内容，保留当前路由命名及测试页已有能力。未批量删除多语言键或静态资源。
- 执行 `bash tool/ensure_l10n_generated.sh`，完成本地过期多语言产物刷新。使用 Flutter 3.38.10 执行 `fvm flutter test --no-pub <相关测试文件>`，11 个文件共 64 项通过。覆盖旧路由、交易最后一个 Tab、首页及资产充值选项、理财补币、资金记录回退、钱包 Tab 和划转、附件限制、支付精度、合约 WebSocket 地址与 WebView 桥接。
- 对涉及的 Dart 文件执行 `fvm dart analyze`，无错误，仍有既有告警。新 Dart 文件已运行 `fvm dart format`，`git diff --check HEAD` 通过。
- 未执行本地全量、真机或模拟器复测。线上渠道、H5 和推送投放、存量订单及退款情况尚未核实。第 7 节记录随后实施的 JuPay 下线。

## 7. JuPay 客户端下线

| 场景 | 修改前 | 修改后 |
| --- | --- | --- |
| 启动、登录、退出 | 启动和首页登录流程初始化 JuPay 控制器 | 取消启动、登录和退出的 JuPay 服务调用，保留原有登录状态与其他页面的刷新和清理 |
| JuPay 首页、Savo 法币入金、扫码支付 | 已隐藏的首页模式仍有路由，旧链接和 H5 可唤起支付 | 取消支付页面注册，`/ju_pay_home` 及其子路径和 `/scanPayOrder` 回首页。旧 H5 支付方法回复原协议的 `error`，普通扫码及通用 WebView 功能照常 |
| 资产和划转 | JuPay 账户由旧渠道开关控制，币种查询、余额和提交支持 `JU_PAY` | 去掉 JuPay 资产 Tab、总览行和划转选项，旧渠道开关无法恢复。旧划转链接带 `JU_PAY` 回首页，仓库提交层也拒绝该账户，避免静默替换成其他转出或转入账户 |
| 交易页「去划转」 | 进入内部划转页，按交易产品决定默认方向 | 币币现货、U 本位、RWA 现货和 RWA 合约仍从 `FUND` 转入相应账户，币种为 USDT。币本位仍从币币现货转入，常规划转提交接口和账户规则照常 |
| JuCard／XCard | 旧 JuCard 主页曾经过 JuPay，旧 JuCard 充值和 XCard 余额不足时的「去划转」依赖 JuPay | JuCard 主页面和申请等入口直接进入卡模块。旧 JuCard 专用充值入口下线。XCard 仍使用原接口查询余额并充卡。渠道开放划转时，余额不足继续显示「去划转」，打开内部划转页，默认由币币现货转入资金账户 `SPOT → FUND`，币种 USDT |
| 国际汇款与历史数据 | 独立 XCard 国际汇款和 JuPay 内的旧汇款有各自入口 | 保留独立 `/global-transfer`。JuPay 内的旧汇款随 JuPay 路由退役。保留历史划转、账单和接口响应中的 `JU_PAY` 枚举与解析兼容 |

涉及启动和首页生命周期、支付与卡片路由、WebView 桥接、资产 Tab 与总览、划转页面与 Repository、JuCard 及 XCard 充卡。此次按客户端入口和请求边界下线，旧支付实现和历史模型仍留在仓库。

已使用 Flutter 3.38.10 执行 `fvm flutter test --no-pub <相关测试文件>`，11 个文件共 74 项通过。覆盖旧链接与 H5 回调、资产 Tab、常规账户及 RWA 划转规则、JuPay 提交拒绝、充值选项、XCard 余额校验、提交精度与支付设置。存量资金、待处理订单及服务端停用由对应业务侧确认。

对涉及的 Dart 文件执行 `fvm dart analyze`，无错误，仍有告警。`git diff --check HEAD` 通过。使用原启动命令在 iPhone 17 模拟器重新构建、安装并启动 App，未再观察到 JuPay 初始化触发的 `kGlobalRef` 异常。此前的股票 WebSocket 初始化异常和 `/serverStatus` 响应类型异常仍可复现。未在模拟器提交真实划转或充卡。

恢复 XCard 划转按钮后，定向复测充卡、充卡精度、资金划转规则和旧路由，共 22 项通过。将默认方向调整为 `SPOT → FUND` 后，复测充卡、充卡精度和资金划转规则，共 14 项通过。交互测试验证点击按钮会关闭充卡弹窗，内部划转页收到 `SPOT → FUND` 和 `usdt`。对修改的两个 Dart 文件执行 `fvm dart analyze`，未发现问题。

## 8. 旧 JuCard 客户端下线

| 场景 | JuPay 下线后的行为 | 本次修改后 |
| --- | --- | --- |
| 旧 JuCard | 落地页、主页、开卡申请、记录、帮助和授权仍可通过独立链接打开 | 移除 App 对旧 JuCard 路由的注册和旧运营、授权跳转分支。内部 `/jucard` 及其子路径统一回首页，旧版 Scheme 也适用 |
| 新版 XCard | 登录后从底部「钱包」或 `/xcard` 进入 | 继续使用原导航、绑卡、充卡和支付设置。余额不足的去划转继续使用 `SPOT → FUND`（USDT） |
| 国际汇款 | 独立入口 `/global-transfer` | 继续使用独立路由与接口 |

本次涉及 App 路由注册、内部 URI 分发和退役路由拦截。旧卡实现及历史模型仍留在仓库。通用国家码查询和外部网页链接继续使用原规则。旧卡服务端停用、存量卡处置及授权通知下发需由业务侧另行确认。

使用项目锁定的 Flutter SDK 执行 6 个相关测试文件，共 33 项通过。覆盖旧卡链接、冷启动和运行中打开授权链接、XCard 底部入口、充卡、支付设置及独立国际汇款。涉及的 Dart 文件静态分析无错误，保留既有告警，`git diff --check HEAD` 通过。此次未执行真机或模拟器复测。


### 旧 JuCard 源码清理

确认无生产代码引用后，移除 `lib/msx_pay/msx_card/` 内剩余的 29 个 Dart 文件，涉及旧页面、控制器、请求和模型。旧深链回首页、历史账户与验证业务码继续由公共路由和协议层处理。路由回归直接检查 App 路由表，费率精度回归使用新版 XCard 充卡配置。

使用项目锁定的 Flutter SDK 运行路由、钱包协议、金额模型及 XCard 充卡和支付设置相关的 8 个定向测试文件，41 项通过。服务端停用、旧版本 App 和存量卡处置未在本次客户端验证范围内。

## 9. 旧 Aeon 支付客户端清理

| 场景 | 清理前 | 清理后 |
| --- | --- | --- |
| 旧 Aeon 二维码 | 旧支付扫码按地区码分流，并可能触发认证和 Aeon 解析请求 | 旧支付扫码显示不支持，普通扫码仍原样返回文本 |
| 其他扫码付款和订单 | JuPay、网关及旧 Aeon 分别处理；共享订单详情页位于 Aeon 目录 | JuPay 和网关保留各自分流，共享订单详情页移到支付记录目录 |

移除 Aeon 专用页面、控制器、模型和 Repository，以及旧支付服务里的 Aeon 初始化和释放逻辑。旧 Aeon 深链继续按退役支付路径回首页。

使用项目锁定的 Flutter SDK 运行 6 个定向测试文件，49 项通过。随后执行全量测试并按现有排除规则采集覆盖率，6,095 项通过，73 项按既有配置跳过，0 项失败。项目行覆盖率为 49.87%，`msx_pay` 为 16.29%（383 / 2,351 行）。服务端及渠道停用未在本次客户端验证范围内。
