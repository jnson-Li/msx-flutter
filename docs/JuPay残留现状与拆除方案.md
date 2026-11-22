# JuPay 残留现状与拆除方案

## 旧网关和旧汇款收尾结果

移除旧网关确认与结果页、旧汇款控制器及接口、旧支付首页控制器、扫码分支、付款密码弹窗和关联组件，共 **40 个 Dart 文件和 15 个专用资源**。资源合计 29,282 字节。15 个文件在迁移前后的路径均已改为验证不打包，资源常量和映射已重新生成。

保留 INR 及共用配置的 5 个 Dart 文件、订单和金额模型测试依赖的 4 个 Dart 文件，并移除旧网关页面测试和 INR 专属测试。文件内容核对确认 9 个保留源码文件及两个模型测试未修改，存留源码中没有对本轮删除文件的导入。

相对 `fix/base_version`，按 `assets/` 和 `fonts/` 的文件内容一对一匹配，重合率从 **43.41%（622 / 1,433）降至 42.81%（607 / 1,418）**，距离 40% 还有约 2.81 个百分点。

重建测试资产包后，**108 项定向测试通过**，覆盖资源打包、映射、订单及金额模型、公共金额校验、路由、H5 扫码、提币扫码、XCard 和现行全球速汇。Dart 静态分析通过，留下 5 条既有风格提示。未构建正式安装包或执行真机验证。

## KRW、Savo 和 VND 下线结果

本轮移除了 33 个旧 Dart 文件、10 个专用图片及 11 个语言包中的 54 个专用文案键。关闭了旧网关余额不足时跳转到 Savo 入金的按钮，页面仍提示余额不足。图片常量、迁移映射和本地化产物均已按源文件重新生成。

| 业务 | 下线前 | 下线后 |
| --- | --- | --- |
| KRW 韩元入金 | 旧确认单、选卡与绑卡、银行卡验证、付款详情、取消及申诉附件逻辑还在源码中。 | 移除页面、旧路由、专用接口及支持文件。 |
| Savo 法币入金 | 旧页面可在模块内发起币种及渠道查询、买入报价和银行卡接口调用。 | 移除页面、旧跳转、买入报价和入金专用接口。币种与渠道配置模型仍供 INR、旧汇款使用，已移至共用位置。 |
| VND 越南盾入金 | 旧确认单、VietQR 支付页和订单状态逻辑留在代码中。 | 移除页面、控制器、二维码支付说明和旧路由。 |
| INR 印度卢比与旧汇款 | INR 报价和下单继承 KRW 控制器，旧汇款引用 Savo 目录的模型。 | INR 使用独立的报价和下单接口封装，旧汇款使用共用数据模型。币种设置及钱包中显示 KRW、VND 的通用图标仍有现行业务引用。 |

对照 `fix/base_version`，图片与字体重合率从 **43.80%（632 / 1,443）降至 43.41%（622 / 1,433）**。10 个资源合计 7,399 字节，剩余 15 个旧支付图标仍由网关、旧汇款及其他旧支付组件引用。

114 项定向测试通过，覆盖地区支付资源退役、网关余额不足提示、INR 报价及其金额精度、本地化、路由、普通扫码、币种设置、XCard 充卡和现有国际汇款。静态检查未发现删除文件仍被导入，旧支付范围内仍有既有分析告警和风格提示。未打正式安装包或调用真实支付渠道验证。

## 一期执行结果

本轮删除原一期清单的 **53 个 Dart 文件（14,699 行）**和仅由这些文件使用的 **28 个资源（87,905 字节）**。资源常量和迁移映射已重新生成。对照 `fix/base_version`，资源重合率从 **44.87%（660 / 1,471）降至 43.80%（632 / 1,443）**。余下 25 个资源仍有一期以外的旧支付调用方。

| 业务 | 一期完成后的行为 |
| --- | --- |
| 旧 JuPay 深链与 H5 | 主 App 移除旧路径专用拦截、跳回首页和 `msxPayFunction` 回调。旧支付地址走通用未匹配路径处理，普通 H5 扫码和现有路由仍走各自入口。 |
| 历史账单 | 移除 `JU_PAY` 的专用账户名。旧记录若仍由服务端返回，金额、时间和记录行保留，无法识别的账户方向显示 `--`，避免误标成现货。 |
| 划转 | 移除旧账户枚举、钱包入口、旧充值弹窗中的快捷动作和按 `JU_PAY` 字符串判断的拦截。提交时按当前账户枚举统一校验，未知账户不会提交。 |
| 旧支付测试 | 删除旧扫码及 KRW 申诉附件测试文件，移除 Savo 和旧汇款控制器的专属换算用例。公共余额校验、手续费预览、旧订单与金额模型测试继续覆盖仍保留的代码。 |

定向验证通过 **166 项**，包含路由、H5 普通扫码、划转、历史账单、公共金额、旧支付模型、XCard、独立国际汇款和资产打包。逐项确认累计 224 个已删资源未打包、25 个保留资源仍可加载，剩余源码和测试没有引入一期删除文件。资源映射检查及 diff 检查通过。Dart 静态分析报告 8 条既有告警或提示，未发现新诊断。未构建正式安装包或跑真机。

以下保留执行前的分析、测算和一期文件清单，供核对删除范围。

## 执行前的现状

基于当前分支 `codex/webview-devtool-internal` 的 `fa6a2f8a`。**一期可以成组删除 53 个 Dart 文件**，合计 **14,699 行**，其中 **13,741 行**是相对最早 `main` 保留的旧行。用相同 Git 口径模拟删除后，手写 Dart 保留率从 **64.00% 降到 63.26%**，下降 **0.74 个百分点**。

这 53 个文件在当前主 App Dart 源码和测试中均没有来自删除组之外的导入、导出或 `part` 依赖。同目录另外 38 个文件仍有静态引用，其中 36 个来自旧支付源码，2 个只由测试保留。**旧支付源码有内部调用链，当前主 App 没有查到进入这条链的生产入口。** 分两期处理可以先移除确定的残留，再单独处理地区支付、网关和测试的退役边界。

## 已核对的调用链

| 业务 | 当前调用链与保留要求 |
| --- | --- |
| 旧 JuPay 深链和扫码 | GoRouter 全局重定向、URI 分发和原生路由都通过 `MSXUnavailableRoutes` 拦截 `/ju_pay_home` 及子路径、`/scanPayOrder`，统一回首页。旧 H5 的 `msxPayFunction` 按原协议返回 `error`。普通扫码走独立桥接方法。保留拦截和回调协议。 [旧链接拦截](../lib/msx_router/msx_unavailable_routes.dart#L71) · [全局重定向](../lib/msx_router/msx_redirect_route_handler.dart#L33) · [H5 桥接](../lib/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart#L312) |
| XCard 和国际汇款 | 底部「钱包」直接挂载 `MSXXcardMainPage`。开卡、绑卡、支付设置和交易详情走独立 XCard 路由。充卡 Controller 使用 `MSXXCardRepository`，`/global-transfer` 使用独立的 `MSXGlobalTransferRepository`。未发现 XCard 生产链路引用 JuPay 支付目录或支付 API 目录。XCard 有少量沿用 `msx_pay_*` 的本地化键，不能按前缀批量删除。 [钱包入口](../lib/msx_biz/msx_main/msx_main_page.dart#L315) · [充卡 Controller](../lib/msx_biz/msx_xcard/msx_controller/msx_xcard_recharge_controller.dart#L19) · [XCard 与汇款路由](../lib/msx_Routers.dart#L1268) · [仍在用的文案](../lib/msx_biz/msx_xcard/msx_ui/msx_widget/msx_xcard_cashback_records_widget.dart#L157) |
| 旧网关支付 | 网关确认页依赖 `MSXPayHomeController`、密码和充值弹窗、扫码及资产模型、价格计算工具。网关详情页依赖转账模型、交易子类型、详情行与旧路由常量。确认和完成仍走 `/ju_pay_home/...`。这些直接或间接依赖保留在一期之外。 [网关确认页](../lib/msx_pay/msx_gateway/msx_pay_gateway_confirm_pay_page.dart#L12) · [网关详情页](../lib/msx_pay/msx_gateway/msx_pay_gateway_transfer_info_page.dart#L5) |
| 旧 KRW、VND 和 Savo | KRW 绑卡和申诉用支付 KYC、订单模型与参数、银行卡格式工具及旧路由。VND 用订单模型、参数、路由和 `MSXPayService`。Savo 用 Sumsub、绑邮箱、通用支付参数和旧确认单、历史跳转。保留这些模块的静态依赖，等确认地区渠道和存量订单归属后再整组处理。 [KRW 控制器](../lib/msx_pay/msx_krw/msx_controller/msx_pay_krw_controller.dart#L10) · [VND 控制器](../lib/msx_pay/msx_vnd/msx_controller/msx_pay_vnd_controller.dart#L7) · [Savo 控制器](../lib/msx_pay/msx_savo/msx_controller/msx_cexpay_savo_deposit_controller.dart#L7) |
| 历史账单与划转 | 账单用 `transferDirectionAccount` 解析 `JU_PAY`，划转账户枚举和资产总览模型仍兼容此字段。当前划转 Repository 会拒绝转入或转出 `JU_PAY`。这些兼容分支都在删除目录之外。旧 JuPay 自带的订单、转账记录 UI 已没有入口，现有资产账单走独立模型。 [历史账单账户映射](../lib/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart#L184) · [资产总览模型](../lib/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart#L57) · [划转提交校验](../lib/msx_apis/msx_transfer/msx_transfer_repository.dart#L171) |

## 一期保留的 38 个文件

以下路径均相对于 `lib/msx_pay/msx_pay/`。按主要引用来源列出，每个文件只出现一次。标为「旧源码」的依赖来自当前仓库里的产品实现文件，主 App 的生产可达性见上一节。

| 主要引用来源 | 文件 |
| --- | --- |
| 旧网关页面及其 Controller 依赖（15） | `msx_constants/msx_pay_sub_tx_type.dart`、`msx_home/msx_dialog/msx_cexpay_pay_password_dialog.dart`、`msx_home/msx_dialog/msx_cexpay_quick_function_more_dialog.dart`、`msx_home/msx_dialog/msx_cexpay_recharge_dialog.dart`、`msx_home/msx_model/msx_cexpay_transfer_by_model.dart`、`msx_home/msx_model/msx_pay_enter_amount_page_args.dart`、`msx_home/msx_model/msx_pay_feature_item.dart`、`msx_home/msx_pay_home_controller.dart`、`msx_home/msx_subview/msx_pay_home_child_base_controller.dart`、`msx_home/msx_transfer/msx_arg/msx_pay_transfer_arg.dart`、`msx_home/msx_transfer/msx_widget/msx_pay_transfer_info_row.dart`、`msx_routers/msx_pay_routers.dart`、`msx_tool/msx_cexpay_qr_parse_tool.dart`、`msx_tool/msx_price_calculator_tool.dart`、`msx_widget/msx_adaptive_row_text_widget.dart` |
| 旧地区支付或共用支付组件（9） | `msx_cert/msx_cexpay_kyc_person_tool.dart`、`msx_cert/msx_cexpay_kyc_sumsub_tool.dart`、`msx_cert/msx_cexpay_user_bind_email_tool.dart`、`msx_home/msx_common/msx_cexpay_commons.dart`、`msx_home/msx_order/msx_arg/msx_pay_order_arg.dart`、`msx_service/msx_pay_service.dart`、`msx_tool/msx_bank_number_string_extension.dart`、`msx_tool/msx_tools.dart`、`msx_widget/msx_pay_alert.dart` |
| 旧支付及汇款 Repository（12，部分也被网关和测试直接引用） | `msx_home/msx_model/msx_pay_asset_overview_model.dart`、`msx_home/msx_model/msx_pay_balance_model.dart`、`msx_home/msx_model/msx_pay_card_model.dart`、`msx_home/msx_model/msx_pay_order_model.dart`、`msx_home/msx_model/msx_pay_payment_limit_model.dart`、`msx_home/msx_model/msx_pay_payment_order_detail_model.dart`、`msx_home/msx_model/msx_pay_payment_order_model.dart`、`msx_home/msx_model/msx_pay_qr_result_model.dart`、`msx_home/msx_model/msx_pay_receive_qr_code_model.dart`、`msx_home/msx_model/msx_pay_setting_password.dart`、`msx_home/msx_model/msx_pay_transaction.dart`、`msx_remittance/msx_model/msx_cexpay_remittance_model.dart` |
| 仅由测试保留（2） | `msx_remittance/msx_controller/msx_cexpay_remittance_controller.dart`、`msx_remittance/msx_common/msx_cexpay_commons_params.dart`。前者由支付金额精度测试直接导入，后者由前者导入。 [金额精度测试](../test/msx_common/msx_payment_money_precision_test.dart#L4) |

个别旧地区页面用字符串跳转至一期名单里的旧订单页。例如 VND 完成后跳转旧订单详情，Savo 跳转旧订单列表。对应路径当前已被主路由拦截，也没有注册页面构建器，所以这些字符串不构成当前 App 的可达入口。若业务计划重新启用原地区支付链路，需要先迁移这些入口和回跳，再重新评估这部分旧页面。 [VND 完成跳转](../lib/msx_pay/msx_vnd/msx_controller/msx_pay_vnd_controller.dart#L90) · [Savo 历史入口](../lib/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_deposit_page.dart#L66)

## 实施顺序和验收

1. **一期只删下方 53 个文件。** 将它们视为一个删除集合，组内源码互相引用的文件一起移除。保留上述 38 个文件、目录外的 KRW/VND/Savo/INR、网关和支付 Repository。保留旧深链拦截、H5 回调和历史协议枚举。
2. **一期验证退役入口和现行业务。** 用锁定的 Flutter SDK 定向验证旧支付深链回首页、旧 H5 回 `error`、普通扫码照常、带 `JU_PAY` 的划转被拒，以及历史账单仍识别 `JU_PAY`。复跑 XCard 充卡与支付设置、独立汇款、网关和地区支付已有的定向测试。用 App 的正式入口做冷启动和运行中打开旧链接复验。
3. **二期取决于业务确认。** 在生产渠道和存量订单、申诉、退款、旧版兼容路径核实后，再决定是否整组退役 `lib/msx_pay/` 与 `lib/msx_apis/msx_pay/`。这两个目录的静态分析未发现主 App 生产入边，但有 **5 个现有测试文件**从目录外导入其中实现，涉及旧扫码、支付订单、金额精度和文件校验。整组退役前，要逐条判断哪些断言随功能退役归档，哪些应迁到还在使用的实现。源代码可达性无法证明服务端已经停止使用。 [旧扫码测试](../test/msx_pay/msx_pay_home_scan_test.dart#L117) · [文件校验测试](../test/msx_pay/msx_payment_attachment_test.dart#L9)

## 剩余 53 个资源与旧源码的下线边界

在 `feature/remove_old_biz` 复核了 `lib/msx_pay/` 和 `lib/msx_apis/msx_pay/` 共 132 个 Dart 文件的包路径、相对路径导入和导出，以及主 App 的路由注册。未发现来自主 App 生产源码的入边，只有下面五个测试文件直接导入旧实现。53 个资源的直接调用和深色派生均位于旧支付目录。当前客户端具备整组下线条件，发布前仍需确认旧版本、服务端渠道和存量订单处理。 [53 个现存资源的源码场景](剩余旧资源逐项复查与清理测算.md#保留的-55-个旧支付资源及源码场景)

| 范围 | 可随源码移除的资源 | 涉及业务 |
| --- | ---: | --- |
| 一期列出的 53 个 Dart 文件 | 28 | 旧 JuPay 首页快捷操作、个人中心入口、旧订单和流水列表图标、绑卡编辑、旧支付设置、旧收款和转账页面、部分旧汇款页面。当前复核仍无名单外的 Dart 导入。 |
| 一期之外的旧支付代码 | 25 | 网关确认和结果、KRW 银行卡与入金订单、VND 确认、Savo 入金、旧汇款记录和结果，以及这些业务共享的状态、下拉、提示和数字键盘图标。需等所有调用方同步退出。 |

| 下线审查项 | 影响与保留内容 |
| --- | --- |
| 旧支付和网关 | 确认旧扫码支付、转账、收款码、支付密码及网关确认和结果可退役。当前 App 已拦截旧深链，保留回首页规则、旧 H5 `msxPayFunction` 的错误回调和普通扫码协议。 [网关路由](../lib/msx_pay/msx_pay/msx_routers/msx_pay_routers.dart#L34) · [旧路由拦截](../lib/msx_router/msx_unavailable_routes.dart#L71) · [H5 兼容](../lib/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart#L312) |
| 地区支付与旧汇款 | 确认 KRW 绑卡、入金、历史订单和申诉，VND 确认、Savo 入金与 KYC，以及旧汇款渠道、收款账户、订单和退款的存量处理。代码复查只能确认当前客户端没有生产入口。 [KRW 申诉](../lib/msx_pay/msx_krw/msx_appeal/msx_pay_krw_appeal_page.dart#L67) · [VND 回跳](../lib/msx_pay/msx_vnd/msx_controller/msx_pay_vnd_controller.dart#L90) · [Savo 记录](../lib/msx_pay/msx_savo/msx_pages/msx_cexpay_savo_deposit_page.dart#L64) |
| XCard 与现有国际汇款 | 底部钱包、XCard 充卡和支付设置、现有 `/global-transfer` 走独立链路。作为退役边界回归，保留独立路由、服务和测试。 [钱包入口](../lib/msx_biz/msx_main/msx_main_page.dart#L315) · [国际汇款路由](../lib/msx_Routers.dart#L1329) |
| 现有资产、历史账单与划转 | 保留钱包总览读取 `JU_PAY`、历史账单账户识别、划转拒绝旧账户，以及现存协议字段和文案键。旧 JuPay 的订单 UI 可随其模块退出。 [账单映射](../lib/msx_spot_funds_history/msx_enum/msx_spot_funds_history_enum.dart#L194) · [划转限制](../lib/msx_apis/msx_transfer/msx_transfer_repository.dart#L171) |

### 直接受影响的五个测试文件

| 测试文件 | 覆盖场景及下线时的处理 |
| --- | --- |
| [msx_pay_home_scan_test.dart](../test/msx_pay/msx_pay_home_scan_test.dart#L117) | 测旧支付扫码的取消、无效码、Aeon 码拒绝、普通支付及网关分流、晚到响应。旧控制器与解析器退役时处理这些断言，保留主 App 与 H5 的独立扫码和兼容测试。 |
| [msx_pay_order_model_test.dart](../test/msx_pay/msx_pay_order_model_test.dart#L79) | 测旧订单状态、金额和方式解析、详情刷新与倒计时。仍有存量客户端读取旧订单模型时保留；模型退役后归档对应断言。 |
| [msx_pay_amount_models_test.dart](../test/msx_pay/msx_pay_amount_models_test.dart#L23) | 测旧余额、限额、手续费和订单金额的精确序列化及缺失字段处理。与旧模型一起处理，继续保留现行业务自己的金额回归。 |
| [msx_payment_money_precision_test.dart](../test/msx_common/msx_payment_money_precision_test.dart#L11) | 混合覆盖公共支付校验、手续费预览和旧 Savo、旧汇款控制器的十进制换算。整组退役时保留前两项公共断言，仅处理末尾的旧控制器用例。 |
| [msx_payment_attachment_test.dart](../test/msx_pay/msx_payment_attachment_test.dart#L9) | 测旧附件格式与大小上限。虽然用例名称仍写「卡申请」，当前源码只在 KRW 申诉发现该工具的外部调用，未发现 XCard 依赖。随 KRW 申诉和旧校验工具处理。 |

资产迁移测试仍将部分保留资源断言为可加载。随源码移除资源时，应把对应旧路径和迁移后路径移入缺席断言，并更新资源常量和映射。下线后定向复跑主路由拦截、H5 兼容和普通扫码、`JU_PAY` 历史兼容及划转校验、XCard 充卡与支付设置、独立汇款下单和历史，确认现有链路仍按原契约工作。 [资产断言](../test/tool/msx_resource_paths_test.dart) · [旧路由](../test/msx_router/msx_unavailable_routes_test.dart) · [H5 桥接](../test/msx_single_webview/msx_webview_bridge_test.dart) · [资产协议](../test/msx_upgrade/msx_protocol_field_compatibility_test.dart) · [划转契约](../test/msx_transfer/msx_transfer_account_contract_coverage_test.dart) · [XCard 充卡](../test/msx_biz/msx_xcard/msx_xcard_recharge_test.dart) · [XCard 支付设置](../test/msx_biz/msx_xcard/msx_xcard_pay_setting_test.dart) · [现有汇款](../test/msx_biz/msx_xcard/msx_global_transfer_repository_test.dart) · [现有汇款记录](../test/msx_biz/msx_xcard/msx_global_transfer_records_test.dart)

## 保留率测算

| 情景 | 删除文件 | 删除的当前行 | 删除的保留行 | 删除后的保留行 / 当前行 | 保留率 |
| --- | ---: | ---: | ---: | ---: | ---: |
| 当前分支 | 0 | 0 | 0 | 382,159 / 597,130 | **64.00%** |
| 一期，按清单删除 JuPay 核心残留 | 53 | 14,699 | 13,741 | 368,418 / 582,431 | **63.26%** |
| 二期备选，整套旧支付目录内只删没有目录外测试依赖的文件，含一期 | 87 | 21,488 | 20,102 | 362,057 / 575,642 | **62.90%** |
| 整套旧支付代码均退役的测算上限，含一期 | 132 | 28,143 | 26,388 | 355,771 / 568,987 | **62.53%** |

基线为最早的 `main` 提交 `ed01d060`。与前次一致，统计 `lib/` 下手写 Dart，排除 `lib/generated/`、`lib/l10n/generated/` 及 `*.g.dart`、`*.freezed.dart`、`*.gen.dart`、`*.gr.dart`。用项目锁定的 Dart Analyzer 解析 `lib/` 和 `test/` 的 import、export、part 及条件导入，沿静态引用取传递闭包。测算使用临时 Git 索引及对象目录从 `HEAD` 模拟移除文件，再运行 `git diff --numstat -z -M -w --no-textconv ed01d060 <模拟树> -- lib`。保留行等于模拟树的当前总行数减 diff 新增行。主工作区源码没有删除，未执行删后构建或运行时回归。

## 一期可删除文件清单

下列路径均相对于 `lib/msx_pay/msx_pay/`。

### 旧首页、绑卡和个人中心（13 个）

- `msx_home/msx_card/msx_pay_card_management_controller.dart`
- `msx_home/msx_card/msx_pay_card_management_page.dart`
- `msx_home/msx_navigation/msx_pay_home_navigation_bar.dart`
- `msx_home/msx_navigation/msx_pay_home_navigation_controller.dart`
- `msx_home/msx_subview/msx_balance/msx_pay_home_balance_view.dart`
- `msx_home/msx_subview/msx_banner/msx_pay_home_banner_controller.dart`
- `msx_home/msx_subview/msx_banner/msx_pay_home_banner_view.dart`
- `msx_home/msx_subview/msx_quickAction/msx_pay_quick_action_view.dart`
- `msx_home/msx_subview/msx_transaction/msx_pay_transaction_snapshot_controller.dart`
- `msx_home/msx_subview/msx_transaction/msx_pay_transaction_snapshot_view.dart`
- `msx_user/msx_model/msx_user_center_feature_item.dart`
- `msx_user/msx_pay_personal_center_page.dart`
- `msx_user/msx_subview/msx_user_center_feature_section.dart`

### 旧订单中心（9 个）

- `msx_home/msx_order/msx_constant/msx_pay_order_record_status.dart`
- `msx_home/msx_order/msx_info/msx_pay_order_record_info_page.dart`
- `msx_home/msx_order/msx_info/msx_pay_order_record_krw_info_page.dart`
- `msx_home/msx_order/msx_info/msx_pay_payment_order_info_page.dart`
- `msx_home/msx_order/msx_info/msx_widget/msx_pay_order_record_info_row.dart`
- `msx_home/msx_order/msx_pay_order_record_controller.dart`
- `msx_home/msx_order/msx_pay_order_record_page.dart`
- `msx_home/msx_order/msx_subview/msx_pay_order_buy_sell_page.dart`
- `msx_home/msx_order/msx_subview/msx_pay_order_record_payment_widget.dart`

### 旧收款、设置和转账页面（16 个）

- `msx_home/msx_receive/msx_pay_qr_controller.dart`
- `msx_home/msx_receive/msx_pay_qr_page.dart`
- `msx_home/msx_receive/msx_pay_qr_setting_receive_page.dart`
- `msx_home/msx_receive/msx_widget/msx_pay_radial_wave_view.dart`
- `msx_home/msx_setting/msx_pay_confirm_pay_pwd_page.dart`
- `msx_home/msx_setting/msx_pay_limit_payment_page.dart`
- `msx_home/msx_setting/msx_pay_setting_page.dart`
- `msx_home/msx_setting/msx_pay_setting_pay_pwd_page.dart`
- `msx_home/msx_setting/msx_pay_setting_payment_order_page.dart`
- `msx_home/msx_transfer/msx_cexpay_transfer_confirm_order_page.dart`
- `msx_home/msx_transfer/msx_info/msx_pay_transfer_payment_info_page.dart`
- `msx_home/msx_transfer/msx_info/msx_pay_transfer_record_info_page.dart`
- `msx_home/msx_transfer/msx_pay_enter_amount_page.dart`
- `msx_home/msx_transfer/msx_pay_transfer_controller.dart`
- `msx_home/msx_transfer/msx_pay_transfer_page.dart`
- `msx_home/msx_transfer/msx_pay_transfer_record_page.dart`

### 独立 XCard 国际汇款之外的旧 JuPay 汇款页面（6 个）

- `msx_remittance/msx_page/msx_cexpay_remittance_add_bank.dart`
- `msx_remittance/msx_page/msx_cexpay_remittance_bank_cards.dart`
- `msx_remittance/msx_page/msx_cexpay_remittance_confirm_order.dart`
- `msx_remittance/msx_page/msx_cexpay_remittance_home.dart`
- `msx_remittance/msx_page/msx_cexpay_remittance_order_detail.dart`
- `msx_remittance/msx_page/msx_cexpay_remittance_payment_type.dart`

### 旧页面专用组件、工具和常量（9 个）

- `msx_constants/msx_pay_transaction_type.dart`
- `msx_home/msx_dialog/msx_cexpay_selected_currency_dialog.dart`
- `msx_tool/msx_amount_string_extension.dart`
- `msx_tool/msx_time_tool.dart`
- `msx_widget/msx_cexpay_order_cell_widget.dart`
- `msx_widget/msx_cexpay_transfer_user_widget.dart`
- `msx_widget/msx_cexpay_unit_amount_widget.dart`
- `msx_widget/msx_pay_payment_order_cell_widget.dart`
- `msx_widget/msx_pay_transaction_widget.dart`
