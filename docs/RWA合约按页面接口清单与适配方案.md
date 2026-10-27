# RWA合约按页面接口清单与适配方案

状态：第一阶段已实施，随后按用户要求撤销币对列表、搜索和K线行情相关页面的修改，交由其他同事维护；其余范围保留。第二阶段仍待后台或产品确认。日期：2026-10-13。

实际改动、验证结果及保留限制见 [第一阶段实施说明](../docs/RWA合约第一阶段市场隔离实施说明.md)。本文的接口表、缺口及代码行号保留为实施前审计记录，不能将其中的“固定普通 U”“拟修改”描述当作实施后的状态。

## 目标与统计口径

按用户实际进入的页面整理请求和市场隔离缺口，供产品、测试、后台及客户端确认改动范围。页面保持独立入口，共享交易组件继续复用；所有与币对、交易、持仓、收藏及交易设置有关的行为应显式使用当前市场。

此前完整清单的 71 个端点是共享合约代码可生成的 RWA 路径能力集合，不是已通过联调的实际 RWA 请求数量。多个页面可共用同一端点，下面的页面条目不能相加作为接口总数。只在模拟盘分支执行的 allSymbolList、同名现货 symbolTicker 及固定普通 U 的板块 V2 分支不能作为已生效的 RWA 请求。

主页面此前的 25 个方法统计含仅在模拟盘分支直接调用的 collectionList；RWA 实际收藏读取目前走普通 U 本位链路。下面按真实页面分支列出现状和拟修改方案，不沿用“进入一次就有 25 个 RWA 请求”的解释。

完整路径前缀为 `/ex/future-u/rwa`。普通 U 本位的金额或合约语义可以复用，但市场数据、缓存与账号结果必须按市场区分。

## 页面入口与关联组件

| 页面 | 入口或主文件 | 关联组件 |
|---|---|---|
| RWA合约交易页 | [msx_rwa_futures_page.dart](../lib/msx_rwa/msx_pages/msx_rwa_futures_page.dart) | [msx_futures_page_list.dart](../lib/msx_home_futures/msx_futures_page_list.dart) |
| K线行情页 | [msx_k_line_main_page.dart](../lib/msx_k_line/msx_k_line_main_page.dart) | [msx_kline_data_repository.dart](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart)；[msx_mini_k_line_widget.dart](../lib/msx_k_line/msx_widget/msx_mini_k_line_widget.dart) |
| 币对列表页 | [msx_futures_drawer_widget.dart](../lib/msx_home_futures/msx_futures_drawer_widget.dart) | [msx_futures_drawer_quota_widget.dart](../lib/msx_home_futures/msx_futures_drawer_quota_widget.dart)；[msx_futures_drawer_search_page.dart](../lib/msx_home_futures/msx_futures_drawer_search_page.dart) |
| 新版币对弹窗搜索层 | [msx_future_drawer_page.dart](../lib/msx_market/msx_module/msx_future/msx_ui/msx_future_drawer_page.dart) | [msx_future_drawer_search_controller.dart](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart) |

## 按页面的接口清单

表中代码位置是该页面或关联组件的调用位置。接口定义及封装方法详情仍可在 [完整端点索引](../docs/RWA合约完整请求清单.md) 查找。调用采用 RWA 路径的前提是入口正确传入市场；缺口和限制在下一节逐页说明。

### 1. RWA合约交易页

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/market/public/leverage/bracket/detail` | [msx_futures_page_list.dart 1647](../lib/msx_home_futures/msx_futures_page_list.dart:1647)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/leverage/bracket/list` | [msx_futures_page_list.dart 1654](../lib/msx_home_futures/msx_futures_page_list.dart:1654)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/funding-rate` | [msx_futures_page_list.dart 1548](../lib/msx_home_futures/msx_futures_page_list.dart:1548)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/index-price` | [msx_futures_page_list.dart 2114](../lib/msx_home_futures/msx_futures_page_list.dart:2114)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/mark-price` | [msx_futures_page_list.dart 1599](../lib/msx_home_futures/msx_futures_page_list.dart:1599)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/symbol-index-price` | [msx_futures_page_list.dart 1592](../lib/msx_home_futures/msx_futures_page_list.dart:1592)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/symbol-mark-price` | [msx_futures_page_list.dart 1606](../lib/msx_home_futures/msx_futures_page_list.dart:1606)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/ticker` | [msx_futures_page_list.dart 1613](../lib/msx_home_futures/msx_futures_page_list.dart:1613)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/tickers` | [msx_futures_page_list.dart 2107](../lib/msx_home_futures/msx_futures_page_list.dart:2107)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/symbol/list` | [msx_futures_page_list.dart 1309](../lib/msx_home_futures/msx_futures_page_list.dart:1309)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/position/adl` | [msx_futures_page_list.dart 2065](../lib/msx_home_futures/msx_futures_page_list.dart:2065)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/position/leverage-mode` | [msx_futures_lever_model_provider.dart 30](../lib/msx_futures/msx_core/msx_futures_lever_model_provider.dart:30)  依赖全局市场，RWA未同步；待改 |
| GET | `/ex/future-u/rwa/trade/position/list` | [msx_futures_page_list.dart 1706](../lib/msx_home_futures/msx_futures_page_list.dart:1706)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/create-plan` | [msx_futures_page_list.dart 2441](../lib/msx_home_futures/msx_futures_page_list.dart:2441)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/create-track` | [msx_futures_page_list.dart 2495](../lib/msx_home_futures/msx_futures_page_list.dart:2495)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/profit-list` | [msx_futures_page_list.dart 1952](../lib/msx_home_futures/msx_futures_page_list.dart:1952)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/track-list` | [msx_futures_page_list.dart 2009](../lib/msx_home_futures/msx_futures_page_list.dart:2009)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/order-entrust/list` | [msx_futures_page_list.dart 1924](../lib/msx_home_futures/msx_futures_page_list.dart:1924)；[msx_futures_page_list.dart 1981](../lib/msx_home_futures/msx_futures_page_list.dart:1981)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order/create` | [msx_futures_page_list.dart 2545](../lib/msx_home_futures/msx_futures_page_list.dart:2545)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/account/info` | [msx_futures_page_list.dart 1460](../lib/msx_home_futures/msx_futures_page_list.dart:1460)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/balance/detail` | [msx_futures_page_list.dart 1637](../lib/msx_home_futures/msx_futures_page_list.dart:1637)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/balance/list` | [msx_futures_page_list.dart 2092](../lib/msx_home_futures/msx_futures_page_list.dart:2092)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/power/info` | [msx_futures_page_list.dart 1474](../lib/msx_home_futures/msx_futures_page_list.dart:1474)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/collection/list` | [msx_futures_page_list.dart 2130](../lib/msx_home_futures/msx_futures_page_list.dart:2130)；[msx_futures_header_market.dart 481](../lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart:481)  当前调用普通收藏链路；应改为表中RWA路径 |
| GET | `/ex/future-u/rwa/user/user/step-rate/getUserStepRate` | [msx_futures_page_list.dart 1538](../lib/msx_home_futures/msx_futures_page_list.dart:1538)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/welfare/future-coupon` | [msx_futures_page_list.dart 1576](../lib/msx_home_futures/msx_futures_page_list.dart:1576)  共享实现，按入口市场生成；需联调 |

现状：主页面配置、行情、余额、持仓、下单等仓库已携带当前市场；收藏读取、杠杆模式和部分共享 UI 的市场传递未完整隔离。

### 2. K线行情页和迷你K线

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/market/public/q/deal` | [msx_trade_repository.dart 182](../lib/msx_apis/msx_k_line/msx_trade_repository.dart:182)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/depth` | [msx_depth_repository.dart 467](../lib/msx_apis/msx_k_line/msx_depth_repository.dart:467)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/kline` | [msx_kline_repository.dart 393](../lib/msx_apis/msx_k_line/msx_kline_repository.dart:393)；[msx_kline_repository.dart 412](../lib/msx_apis/msx_k_line/msx_kline_repository.dart:412)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/mark-price` | [msx_ticker_repository.dart 226](../lib/msx_apis/msx_k_line/msx_ticker_repository.dart:226)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/symbol-index-price` | [msx_ticker_repository.dart 233](../lib/msx_apis/msx_k_line/msx_ticker_repository.dart:233)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/ticker` | [msx_ticker_repository.dart 221](../lib/msx_apis/msx_k_line/msx_ticker_repository.dart:221)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/position/list` | [msx_kline_data_repository.dart 699](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:699)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/profit-list` | [msx_kline_data_repository.dart 715](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:715)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/track-list` | [msx_kline_data_repository.dart 722](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:722)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/order-entrust/list` | [msx_kline_data_repository.dart 708](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:708)；[msx_mini_k_line_widget.dart 1081](../lib/msx_k_line/msx_widget/msx_mini_k_line_widget.dart:1081)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/collection/list` | [msx_k_line_main_page.dart 1117](../lib/msx_k_line/msx_k_line_main_page.dart:1117)  当前调用普通收藏链路；应改为表中RWA路径 |

现状：行情 Repository 已按 marketType 构造请求；配置读取仍从普通 U/币本位缓存取得，收藏读取走普通 U 本位。K线页的 `MSXSpotRepository().symbolTicker()` 为现货分支，不能列为 RWA 调用。

### 3. 币对列表、行情列表和搜索页

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/market/public/plate/list` | [msx_futures_drawer_quota_widget.dart 180](../lib/msx_home_futures/msx_futures_drawer_quota_widget.dart:180)；[msx_futures_quota_list.dart 141](../lib/msx_quota_futures/msx_futures_quota_list.dart:141)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/plate/v2/list` | [msx_future_quota_page_controller.dart 104](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:104)  普通分类固定 U；当前不是 RWA 请求 |
| GET | `/ex/future-u/rwa/market/public/q/mark-price` | [msx_global_var.dart 250](../lib/msx_apis/msx_global_state/msx_global_var.dart:250)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/tickers` | [msx_global_var.dart 231](../lib/msx_apis/msx_global_state/msx_global_var.dart:231)；[msx_futures_quota_repo.dart 270](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:270)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/symbol/list` | [msx_futures_drawer_widget.dart 425](../lib/msx_home_futures/msx_futures_drawer_widget.dart:425)；[msx_futures_drawer_widget.dart 432](../lib/msx_home_futures/msx_futures_drawer_widget.dart:432)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/user/user/collection/add` | [msx_futures_quota_repo.dart 578](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:578)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/user/user/collection/cancel` | [msx_futures_quota_repo.dart 581](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:581)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/collection/list` | [msx_futures_drawer_list_cell.dart 430](../lib/msx_home_futures/msx_widgets/msx_futures_drawer_list_cell.dart:430)  当前调用普通收藏链路；应改为表中RWA路径 |

现状：RWA独立列表已有专属 symbol/list、行情缓存和市场参数；搜索、收藏读取/排序/批量添加仍有普通市场依赖。板块 V2 的新版 Controller 固定 `uType`，它的普通分类不等于 RWA 分类，需要与嵌入的独立 RWA 列表区分。

### 4. 持仓列表、平仓和反手弹窗

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| POST | `/ex/future-u/rwa/trade/position/close-all` | [msx_futures_position_page.dart 365](../lib/msx_home_futures/msx_futures_position_page.dart:365)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order/create` | [msx_futures_position_page.dart 310](../lib/msx_home_futures/msx_futures_position_page.dart:310)；[msx_futures_close_pop_widget.dart 734](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart:734)；[msx_futures_close_pop_widget.dart 778](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart:778)；[msx_futures_position_page.dart 273](../lib/msx_home_futures/msx_futures_position_page.dart:273)  共享实现，按入口市场生成；需联调 |

### 5. 当前委托列表和改单弹窗

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| POST | `/ex/future-u/rwa/trade/entrust/cancel-all-plan` | [msx_futures_current_delegation_page.dart 389](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:389)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-all-profit-stop` | [msx_futures_current_delegation_page.dart 381](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:381)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-all-track` | [msx_futures_current_delegation_page.dart 396](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:396)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-profit-stop` | [msx_futures_current_cell.dart 662](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:662)；[msx_futures_current_delegation_page.dart 339](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:339)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-track` | [msx_futures_current_cell.dart 676](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:676)；[msx_futures_current_delegation_page.dart 351](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:351)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order-entrust/cancel` | [msx_futures_current_cell.dart 652](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:652)；[msx_futures_current_delegation_page.dart 328](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:328)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order/cancel-all` | [msx_futures_current_delegation_page.dart 374](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:374)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order/follow-up` | [msx_futures_current_cell.dart 724](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:724)；[msx_futures_current_delegation_page.dart 435](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:435)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order/update` | [msx_futures_order_modify_dialog.dart 724](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_modify_dialog.dart:724)  共享实现，按入口市场生成；需联调 |

### 6. 杠杆与持仓模式弹窗

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/market/public/leverage/bracket/detail` | [msx_futures_adjust_lever_dialog.dart 94](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:94)；[msx_futures_adjust_lever_page.dart 156](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:156)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/leverage/bracket/list` | [msx_futures_adjust_lever_dialog.dart 99](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:99)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/position/adjust-leverage` | [msx_futures_adjust_lever_dialog.dart 267](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:267)；[msx_futures_adjust_lever_page.dart 224](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:224)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/position/change-type` | [msx_futures_adjust_lever_dialog.dart 239](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:239)；[msx_futures_margin_type_dialog.dart 91](../lib/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart:91)；[msx_futures_adjust_lever_page.dart 218](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:218)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/position/list` | [msx_futures_adjust_lever_dialog.dart 203](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:203)；[msx_futures_margin_type_dialog.dart 106](../lib/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart:106)；[msx_futures_adjust_lever_page.dart 242](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:242)  共享实现，按入口市场生成；需联调 |

### 7. 保证金调整弹窗

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| POST | `/ex/future-u/rwa/trade/position/margin` | [msx_futures_adjust_margin_dialog.dart 638](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_adjust_margin_dialog.dart:638)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/balance/list` | [msx_futures_adjust_margin_dialog.dart 152](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_adjust_margin_dialog.dart:152)  共享实现，按入口市场生成；需联调 |

### 8. 止盈止损弹窗

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| POST | `/ex/future-u/rwa/trade/entrust/batch/cancel-profit-stop` | [msx_position_tpsl_setting_dialog.dart 388](../lib/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart:388)；[msx_position_update_tpsl_dialog.dart 669](../lib/msx_futures/msx_dialog/msx_position_update_tpsl_dialog.dart:669)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-profit-stop` | [msx_position_tpsl_setting_dialog.dart 400](../lib/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart:400)；[msx_position_update_tpsl_dialog.dart 683](../lib/msx_futures/msx_dialog/msx_position_update_tpsl_dialog.dart:683)；[msx_stopPL_settings_position_dialog.dart 185](../lib/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart:185)；[msx_tpsl_all_dialog.dart 181](../lib/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart:181)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/create-profit` | [msx_position_tpsl_setting_dialog.dart 343](../lib/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart:343)；[msx_stopPL_settings_position_dialog.dart 241](../lib/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart:241)；[msx_tpsl_all_dialog.dart 259](../lib/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart:259)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/update-profit-stop` | [msx_stopPL_settings_position_dialog.dart 213](../lib/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart:213)；[msx_tpsl_all_dialog.dart 220](../lib/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart:220)  共享实现，按入口市场生成；需联调 |

### 9. 体验金和卡券页

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| POST | `/ex/future-u/rwa/trade/order/create` | [msx_futures_coupon_order_dialog.dart 70](../lib/msx_futures/msx_coupons/msx_futures_coupon_order_dialog.dart:70)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/balance/detail` | [msx_futures_coupons_tab.dart 225](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:225)；[msx_futures_coupons_tab.dart 267](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:267)；[msx_futures_coupons_tab.dart 984](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:984)  共享实现，按入口市场生成；需联调 |

现状：部分余额查询已使用 widget.coinType，但券余额把 RWA 映射到 future-b，选券与确认下单弹窗依赖旧外层容器后回退 uType，尚不能认定整条卡券流程已支持 RWA。

### 10. 历史订单、仓位和资金流水页

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/market/public/symbol/coins` | [msx_futures_history_list.dart 915](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:915)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/position/list-history` | [msx_futures_history_list.dart 1174](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1174)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/position/position-bill-list` | [msx_copytrade_price_history_dialog.dart 49](../lib/msx_futures/msx_dialog/msx_copytrade_price_history_dialog.dart:49)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-all-plan` | [msx_futures_history_list.dart 1307](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1307)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-all-profit-stop` | [msx_futures_history_list.dart 1300](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1300)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/entrust/cancel-all-track` | [msx_futures_history_list.dart 1314](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1314)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/plan-list-history` | [msx_futures_history_list.dart 1021](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1021)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/profit-list` | [msx_futures_history_list.dart 984](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:984)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/track-list` | [msx_futures_history_list.dart 1115](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1115)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/entrust/track-list-history` | [msx_futures_history_list.dart 1090](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1090)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/order-entrust/list` | [msx_futures_history_list.dart 930](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:930)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/order/cancel-all` | [msx_futures_history_list.dart 1293](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1293)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/order/list-history` | [msx_futures_history_list.dart 930](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:930)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/order/release-margin` | [msx_futures_history_cell.dart 634](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_history_cell.dart:634)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/trade/order/trade-list` | [msx_futures_history_limit_detail.dart 815](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_limit_detail.dart:815)；[msx_futures_history_stopPL_detail.dart 424](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_stopPL_detail.dart:424)；[msx_futures_history_track_detail.dart 374](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_track_detail.dart:374)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/account/info` | [msx_futures_history_list.dart 196](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:196)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/auto-deleverage/history` | [msx_futures_history_list.dart 1069](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1069)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/balance/bills` | [msx_futures_history_list.dart 1148](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1148)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/taker-over/list` | [msx_futures_history_list.dart 1044](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1044)  共享实现，按入口市场生成；需联调 |

### 11. 交易设置页

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/trade/position/leverage-mode` | [msx_futures_settings_page.dart 1101](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1101)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/trade/position/leverage-mode` | [msx_futures_settings_page.dart 1114](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1114)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/setting/notify/funding-rate-clearing` | [msx_futures_settings_page.dart 1043](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1043)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/user/user/setting/notify/funding-rate-clearing` | [msx_futures_settings_page.dart 1056](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1056)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/setting/notify/order-execution` | [msx_futures_settings_page.dart 1072](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1072)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/user/user/setting/notify/order-execution` | [msx_futures_settings_page.dart 1085](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1085)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/setting/notify/profit-trigger` | [msx_futures_settings_page.dart 1014](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1014)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/user/user/setting/notify/profit-trigger/update` | [msx_futures_settings_page.dart 1027](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1027)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/user/user/setting/price-protection` | [msx_futures_settings_page.dart 995](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:995)  共享实现，按入口市场生成；需联调 |
| POST | `/ex/future-u/rwa/user/user/setting/price-protection` | [msx_futures_settings_page.dart 1007](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1007)  共享实现，按入口市场生成；需联调 |

### 12. 合约信息页

| HTTP | 完整路径 | 页面或组件调用位置  当前状态 |
|---|---|---|---|
| GET | `/ex/future-u/rwa/market/public/contract/risk-balance` | [msx_futures_risk_fund_list.dart 184](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_fund_list.dart:184)；[msx_futures_trading_rules_list.dart 376](../lib/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart:376)；[msx_futures_information_tab_page_risk_fund.dart 111](../lib/msx_futures/msx_information/msx_futures_information_tab_page_risk_fund.dart:111)；[msx_futures_information_tab_page_trading_rules.dart 163](../lib/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart:163)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/leverage/bracket/detail` | [msx_futures_risk_limits_list.dart 206](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_limits_list.dart:206)；[msx_futures_information_tab_page_risk_limits.dart 88](../lib/msx_futures/msx_information/msx_futures_information_tab_page_risk_limits.dart:88)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/funding-rate` | [msx_futures_trading_rules_list.dart 397](../lib/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart:397)；[msx_futures_information_tab_page_trading_rules.dart 252](../lib/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart:252)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/funding-rate-record` | [msx_futures_funding_rate_list.dart 196](../lib/msx_biz/msx_futures/msx_pages/msx_futures_funding_rate_list.dart:196)；[msx_futures_information_tab_page_fee.dart 161](../lib/msx_futures/msx_information/msx_futures_information_tab_page_fee.dart:161)  共享实现，按入口市场生成；需联调 |
| GET | `/ex/future-u/rwa/market/public/q/kline` | [msx_futures_contract_index_list.dart 192](../lib/msx_biz/msx_futures/msx_pages/msx_futures_contract_index_list.dart:192)；[msx_futures_information_tab_page_index.dart 293](../lib/msx_futures/msx_information/msx_futures_information_tab_page_index.dart:293)  共享实现，按入口市场生成；需联调 |

现状：资金费率、风险基金等信息查询可携带当前市场，但信息页及币对选择组件的交易对配置仍使用普通 U/币本位配置。

### 13. 未生效或不属于 RWA 的共享能力

- `/market/public/plate/v2/list`：[msx_future_quota_page_controller.dart](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:19) 固定普通 U；[msx_future_quota_page.dart](../lib/msx_market/msx_module/msx_future/msx_ui/msx_future_quota_page.dart:378) 的 RWA 分类另行嵌入独立列表，不能仅因位于同一弹窗就将 V2 请求改为 RWA。
- 旧信息页 allSymbolList 调用大多仅在模拟盘分支；RWA 实盘仍读普通配置，具体修复位置见方案。
- 账户开通、区域校验、协议、跟单等固定普通 U 的调用在“需后台确认”部分列出。
- `isReadRiskBook()`、`getShareTemplate()` 等无实际调用的方法，以及重复封装的未调用方法，继续保留在完整端点索引附录，不作为页面已生效请求。

## 按页面的 WebSocket 和公共请求

| 页面 | WS请求和公共查询 | 当前归属与方案 |
|---|---|---|
| RWA合约交易页 | 当前币对 trade/ticker/index/mark/funding、持仓币对行情、用户余额/仓位/订单订阅；时间/维护/广告/手续费/活动 | WS继续按当前市场创建并正确退订；公共接口保持公共路径 |
| K线行情页 | 历史K线、实时K线、盘口、成交、ticker/index/mark、登录后的持仓和订单订阅 | 同一币对的HTTP/WS使用一致市场；切换币对、退出登录和销毁时清理旧订阅 |
| 币对列表页 | tickers订阅、公开币种资料、计价单位和折合价 | RWA行情缓存独立；币种资料/法币汇率允许共用，币对配置必须隔离 |
| 持仓/委托组件 | 用户事件和持仓币对报价；成功操作后的HTTP快照刷新 | 订阅及快照结果属于同一市场、账号和订单上下文 |
| 历史/信息/设置页 | 部分用户事件或公共币种资料；以各自调用链为准 | 不能因共用基础服务而把配置/订单数据也转为普通市场 |

具体连接、subscribe/unsubscribe及公共REST调用位置见 [完整清单的WebSocket与公共请求部分](../docs/RWA合约完整请求清单.md)。RWA仍使用共享Futures WS地址；是否需要独立产品topic或地址须后台确认。用户WS使用登录凭证，不新增RWA listen-key接口。

## 实施前按页面的代码修改方案（保留对照）

以下均为拟修改内容，没有实施。共享组件的已有 Riverpod/GetX 链路保持原有状态管理，Repository 只接收市场参数，不依赖 Widget 或 Provider。

### 1. RWA合约交易页

**必须跟随 RWA 的内容：**交易对配置、行情、余额、持仓、委托、下单、收藏、杠杆模式，以及买卖按钮、数量输入、持仓/委托 Tab 对应的状态。

**拟修改：**

1. 主页配置与交易请求已使用 `widget.coinType` 的部分继续沿用；保留首次加载、返回刷新、失败返回重试和并发请求合并。
2. `MSXFuturesQuotaRepo.getOptionalList()` 增加必需的市场参数；主页的收藏请求改为传 `widget.coinType`，RWA 读取 `/ex/future-u/rwa/user/user/collection/list`，并按 RWA 配置过滤收藏。
3. 杠杆模式查询从读取全局 `visibleMarketTypeProvider` 改为显式传市场，缓存及状态按市场分实例。请求结果只更新发起该请求的市场；账户切换时清理缓存，拒绝旧账号返回结果。
4. 买卖按钮、持仓/委托 Tab、数量输入和实际使用中的其他旧容器依赖组件，改为构造参数接收 `coinType`。不再在 RWA 链路中通过找不到旧外层页面时默认为 `uType` 来决定交易数据。保持可开量、金额、强平价算法，只改正确的数据归属。
5. RWA 页面暂不发起普通 U 本位跟单刷新，也不展示普通市场的带单状态；启用 RWA 跟单要单独确认后台能力。

**重点位置：**

- [主页面收藏读取](../lib/msx_home_futures/msx_futures_page_list.dart:2130)
- [页面可见时读取杠杆模式](../lib/msx_home_futures/msx_futures_page_list.dart:1085)
- [杠杆模式市场来源](../lib/msx_futures/msx_core/msx_futures_lever_model_provider.dart:25)
- [买卖按钮市场回退](../lib/msx_home_futures/msx_widgets/msx_futures_buy_sell_button.dart:36)
- [交易 Tab 市场回退](../lib/msx_home_futures/msx_widgets/msx_futures_trade_tab_widget.dart:45)
- [普通 U 跟单刷新](../lib/msx_futures/msx_core/msx_futures_provider.dart:190)

### 2. K线行情页和迷你K线

**必须跟随 RWA 的内容：**当前币对的配置、精度、深度合并档位、合约单位、收藏、持仓和委托；行情 HTTP 与 WS 继续使用当前 marketType。

**拟修改：**

1. 在配置仓库提供显式按市场加载和查询配置的入口，例如拟新增 `getMarketConfigList(marketType: ...)`、`getMarketConfig(marketType: ..., symbol: ...)`。实际命名实现时遵循现有风格。
2. RWA 从专属 `/market/public/symbol/list` 加载，使用独立的市场配置缓存；现有普通 U/币本位布尔参数接口保持原行为。不能把 `isUBased == true` 当成“使用普通 U 的配置”。
3. K线页面和 DataRepository 均使用这个市场化配置入口。直接从行情页进入 RWA 时，即使没有先打开交易页，也能加载配置；无需依赖交易页 Provider 已初始化。
4. 配置未加载、为空或失败时显示对应状态，允许重试；切换币对或市场后旧请求不得覆盖新配置。禁止回退普通 BTC 或用普通市场同名 symbol 代替。
5. 收藏读取改为传当前 `_marketType`；收藏增删已传市场的逻辑继续使用。迷你K线沿用主交易页市场，完整K线沿用路由市场，校验路由市场与 symbol。
6. 历史K线、盘口、成交和用户数据订阅保留现有共享 WS 接入；明确币对切换退订旧频道、离页释放、登录/退出刷新账户数据。共享 WS 是否能正确区分同名 symbol 属于后台确认项，不在此次自行改地址。

**重点位置：**

- [K线页配置读取](../lib/msx_k_line/msx_k_line_main_page.dart:984)
- [K线数据仓库配置读取](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:371)
- [K线页普通收藏读取](../lib/msx_k_line/msx_k_line_main_page.dart:1117)
- [当前配置仓库仅区分 U/币本位](../lib/msx_apis/msx_config/msx_futures_market_config_repository.dart:18)

### 3. 币对列表、行情列表和搜索页

**必须跟随 RWA 的内容：**币对列表、行情、板块、收藏读取/增删/排序/批量添加、搜索数据和搜索历史。

**拟修改：**

1. RWA 独立 Drawer 已使用专属交易对配置，保留这个入口；接入统一的市场化配置入口，防止列表、搜索和K线使用不同来源。
2. `getOptionalList`、`setSingleDataTopping`、`add2FuturesOptional` 等涉及市场的数据操作增加显式市场参数；更新所有调用方，普通市场仍传原市场，RWA 传 `rwaFutures`。
3. 收藏排序与批量添加使用 `/ex/future-u/rwa/user/user/collection/update`。请求前只允许提交当前 RWA 列表中的合法 symbol，避免把普通币对上传到 RWA。
4. 未登录收藏、排序和搜索历史按市场使用独立本地 key。迁移时保留原普通市场数据，不把旧普通收藏自动复制为 RWA；登录后同步策略按原业务保留，但目标市场必须正确。
5. 新版搜索 Controller 的 `obtainTypeSymbolList(uFutures: bool)` 改为按实际市场获取配置；报价精度、搜索历史合法性检查也使用同一 RWA 配置。
6. 新版币对弹窗普通分类的 Controller 当前固定 U 本位，但 RWA 分类是另行嵌入的独立列表。先保证 RWA 列表及搜索正确；不把整个普通分类 Controller 无条件改为 RWA。若后续需要统一为市场化 Controller，再按不同市场创建独立实例和 tag。
7. 保留现有实际使用的板块接口版本；RWA 列表目前的板块入口走 `/plate/list`。`/plate/v2/list` 不因同处一个弹窗就自动纳入 RWA，只有后台契约和入口实现明确要求 V2 时再接入。

**重点位置：**

- [RWA Drawer 专属配置分支](../lib/msx_home_futures/msx_futures_drawer_widget.dart:431)
- [收藏读取固定普通 U](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:625)
- [收藏置顶固定普通 U](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:610)
- [批量添加固定普通 U](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:64)
- [列表置顶调用方](../lib/msx_quota_futures/msx_futures_quota_list.dart:416)
- [新版搜索列表配置](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart:254)
- [新版搜索历史检查](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_drawer_search_controller.dart:136)
- [新版普通分类 Controller 固定市场](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:19)

### 4. 持仓、平仓、反手、委托、杠杆、保证金和止盈止损弹窗

**必须跟随 RWA 的内容：**选中的交易对、仓位和订单，以及每次增改删操作的目标市场。

**拟修改：**

1. 已通过 `widget.coinType` 或 `_coinType` 构造 Repository 的持仓、杠杆、保证金、改单、撤单和止盈止损组件，不重复改路径拼接；核对所有入口都显式传入父页面市场。
2. 反手与普通下单都使用 `/trade/order/create`。反手封装当前需要单独检查 RWA `instrumentId`、`stockType` 及已有 `coType` 的传递，不仅检查路径。计划委托、跟踪委托的额外 RWA 字段是否必需由后台确认；未确认前不凭推测新增必填参数。
3. 金额、张数、价格精度校验读取 RWA 交易对配置；操作成功只刷新对应市场的余额、持仓和委托，不能刷新或覆盖普通市场状态。
4. 弹窗开启后如果币对、市场或账号改变，应保持原操作上下文或阻止提交；异步返回检查页面/账号仍有效，避免提交到切换后的市场。
5. 延续公共数量序列化和既有交易算法，不因 RWA 拆页重复实现舍入或订单计算。

**重点位置：**

- [反手提交](../lib/msx_home_futures/msx_futures_position_page.dart:273)
- [反手接口封装](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:925)
- [普通平仓弹窗](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart:734)
- [调整杠杆](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:224)
- [调整保证金](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_adjust_margin_dialog.dart:638)
- [撤单](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:328)

### 5. 交易设置页

**必须跟随 RWA 的内容：**杠杆模式、价差保护、资金费率/止盈止损/订单成交提醒等交易设置。

**拟修改：**

1. 当前设置页已按 `_coinType` 请求，保留该路径；核对路由传参与返回交易页时的刷新。
2. 与主页面共用按市场分实例的杠杆模式状态。RWA 设置修改成功后，只更新 RWA 状态和缓存，不覆盖普通合约。
3. 若后台某项用户设置是全账户共享，必须由后台明确；客户端不要通过遗漏市场参数来“实现共享”。

**位置：**[设置页 Repository](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:74)、[杠杆模式读写](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1101)。

### 6. 历史订单、仓位和资金流水页

**必须跟随 RWA 的内容：**订单、成交、仓位、流水、自动减仓/接管历史、筛选币对、详情及撤单操作。

**拟修改：**

1. 历史页已按 `_coinType` 创建 Repository，保留接口前缀；核对入口路由、订单详情跳转和筛选弹窗完整传递 RWA。
2. 页内筛选币对使用 RWA 配置；显示精度与订单数量换算使用该订单的 RWA 交易对数据。
3. 分页状态按页面市场隔离；切换筛选或账号后使旧请求失效，不拼接上一个市场或账号的列表。

**位置：**[历史页 Repository](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:76)、[历史筛选币种](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:915)、[历史成交详情](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_limit_detail.dart:55)。

### 7. 合约信息页

**必须跟随 RWA 的内容：**信息页交易对配置、币对选择、资金费率历史、指数、风险基金、风险限额、交易规则和显示单位。

**拟修改：**

1. 各信息页的非模拟盘配置加载增加 RWA 分支，使用统一的市场化配置仓库，避免普通币对写回 RWA Provider。
2. 币对选择组件也使用同一配置入口；首次进入、返回刷新及切换币对的加载状态、失败、空配置和旧请求覆盖均需处理。
3. 风险限额显示单位不能只通过 `coinType == uType` 选择普通缓存；指数 symbol 的组装不能直接套用普通 U 命名规则，应遵循 RWA 接口返回配置或后台明确的指数/标记价格 symbol 契约。
4. K线内另一套信息组件同样改为按市场查询配置；旧固定 `future-u` 的信息演示入口不直接当成 RWA 页面使用。

**重点位置：**

- [资金费率配置](../lib/msx_biz/msx_futures/msx_pages/msx_futures_funding_rate_list.dart:233)
- [风险基金配置](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_fund_list.dart:221)
- [合约指数配置](../lib/msx_biz/msx_futures/msx_pages/msx_futures_contract_index_list.dart:256)
- [风险限额配置](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_limits_list.dart:243)
- [交易规则配置](../lib/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart:416)
- [信息币对选择组件](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart:305)
- [风险限额显示单位](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_limits_list.dart:217)
- [指数 symbol 组装](../lib/msx_biz/msx_futures/msx_pages/msx_futures_contract_index_list.dart:221)
- [K线内信息配置](../lib/msx_futures/msx_information/msx_futures_k_line_information.dart:104)

### 8. 体验金、卡券与开户弹窗

**市场传递必须修改，具体业务接口是否独立需要确认。**

**拟修改：**

1. 选券和确认下单弹窗增加必需的 `coinType` 参数，逐层从父页面传入；不再依赖旧普通合约外层容器寻找市场。
2. 券余额当前把 RWA 分到 `future-b`，必须消除这个错误映射。只有后台确认 RWA 支持该余额接口后，才按 RWA 路径读取；不支持时显示明确的不可用状态或关闭对应入口，不能静默显示普通余额。
3. 开户状态查询、区域校验和开通动作应使用一致的账户契约。后台确认 RWA 独立账户后，开户链路全部按 RWA 请求；若明确共用普通 U 账户，则显式设计共享规则，不改成尚未部署的路径。
4. RWA 支持券下单时，读取 RWA 券及币对并传 RWA 下单识别字段；若不支持，建议关闭 RWA 选券和券下单入口。福利中心公共任务/激活接口不因入口是 RWA 就自动拼接 RWA 前缀。

**重点位置：**

- [选券弹窗市场回退](../lib/msx_futures/msx_coupons/msx_futures_select_coupon_dialog.dart:42)
- [券下单弹窗市场回退](../lib/msx_futures/msx_coupons/msx_futures_coupon_order_dialog.dart:39)
- [券余额错误路径](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:288)
- [开户校验固定普通 U](../lib/msx_futures/msx_dialog/msx_futures_open_dialog.dart:195)
- [开户提交固定普通 U](../lib/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart:39)

## 统一实现规则

1. 所有页面/弹窗显式传市场和 symbol，普通 U、币本位、模拟盘按原入口传原市场；不通过修改全局默认市场来解决 RWA。
2. 配置和收藏 Repository 引入市场参数及按市场隔离的数据。公开行情/config 不依赖登录 Token；私有账户/订单/收藏查询遵守现有鉴权。
3. 每个市场的配置、收藏、本地搜索历史、杠杆状态及账号数据分开保存；仅为金额语义复用 `isUBased`，请求路由使用具体市场。
4. 保留并发合并、超时、错误状态和账号请求保护；市场或币对变化后旧异步结果不覆盖当前页面。异常日志仅记录请求类型、市场和错误类型，不打印 Token/敏感账户信息。
5. 不在 build 中发请求或注册监听。新增订阅明确释放位置；公共服务不为了本次改造无理由永久注册。
6. 只给实际改变的逻辑/UI增加必要注释，不全文件格式化已有 Dart，不直接改生成文件。

## 实施阶段和确认范围

### 第一阶段 已确认并实施

无需新增后台业务规则即可落实的市场隔离：

- RWA交易页：显式市场传递、交易状态隔离、收藏读取、杠杆模式按市场隔离。
- K线页：本阶段页面修改已撤销，后续由其他同事负责配置、精度、收藏及直接路由进入适配。
- 币对页：本阶段列表/搜索/历史/收藏/排序页面修改已撤销，共享仓库保留市场隔离能力，后续由其他同事接入。
- 信息页：RWA配置来源、显示单位及不会覆盖主页面配置。
- 持仓、委托、设置、历史等：核对市场/订单上下文、回归已有正确请求，修复已确认的参数遗漏。
- 体验金弹窗：显式市场传递；接口启用和开户账户规则按第二阶段确认，不擅自新增未知后台契约。

### 第二阶段 需后台或产品确认

| 页面或业务 | 需要确认 | 推荐处理方向 |
|---|---|---|
| 开户弹窗 | 客户端已按后续要求隔离 RWA 查询、地区校验、提交和回调；仍需确认 account/info、region、open、风险协议是否部署 | 客户端已实施，后续进行真实后台及设备联调，详见实施说明第 9 节 |
| 体验金/卡券页 | RWA是否支持券、券余额、激活、券下单及券限制 | 支持则完整适配，不支持则明确关闭入口 |
| 跟单入口 | RWA是否支持跟单，如何区分产品 | 未支持前不刷新/展示普通市场跟单 |
| 合约指数信息页 | RWA指数/标记价格 symbol 命名和字段 | 不套用普通币对字符串拼接 |
| 下单/平仓弹窗 | 普通、反手、计划、跟踪和止盈止损所需 instrumentId、stockType、coType | 依据真实契约统一参数校验 |
| 行情/盘口/用户WS | 共享地址和 topic 是否能隔离RWA及同名symbol | 保留共享接入，确认后决定是否新增独立通道 |
| 币对板块 | RWA支持 plate/list 还是 plate/v2/list | 保留当前版本，确认后适配目标版本 |

系统时间、公共币种资料、广告、维护提示、手续费抵扣、福利中心公共任务、公共资产划转及普通策略入口不批量改前缀。

## 原计划的测试和验收（实际结果见实施说明）

这些是实施后的必做验证，目前未执行本方案的测试。

| 页面或层级 | 单测与回归场景 |
|---|---|
| 配置/收藏Repository | RWA路径、普通U/币本位/模拟盘回归；同名symbol缓存隔离；空数据、超时、失败；并发合并及旧结果保护 |
| RWA交易页 | 首次进入、切走返回、失败后返回刷新；正常/未登录/登录/登录刷新/退出；买卖按钮与Tab读取当前市场 |
| K线页 | 从行情直接进入RWA；未先打开交易页；精度/单位/盘口档位；收藏读写；市场切换不保留旧账户数据 |
| 币对页 | RWA搜索不混入普通币对；收藏读写一致；排序/批量添加目标市场；未登录缓存与搜索历史隔离 |
| 持仓/委托/弹窗 | 调整杠杆、保证金、平仓/反手、改单/追单、撤单、止盈止损的市场及参数；结果只刷新对应市场 |
| 设置/历史/信息页 | 进入/返回及路由marketType；配置不污染主页面；分页/账号/筛选变化后旧结果不覆盖新数据 |
| 卡券/开户 | 根据确认契约覆盖支持/不支持、未开通、登录失效及无RWA数据，不回退普通市场 |
| WS生命周期 | 开启、币对切换、隐藏/返回、重连、销毁、退出登录的订阅/退订；同名symbol产品隔离需后台联调 |

实施时在 `test/` 新增直接对应的 Dart/Flutter 测试，mock网络、原生插件和WS，执行 `fvm flutter test <相关测试文件>`。新增 Dart 文件执行 `fvm dart format`，已有文件不全文件格式化；对本次文件执行 `fvm dart analyze`，执行 `git diff --check`。真实接口和WS产品隔离另做设备联调，不把静态路径测试写成联调成功。

## 确认及实施结论

第一阶段保留主交易页和弹窗的市场传递、配置/缓存仓库隔离、主交易页收藏读写和杠杆模式隔离。币对列表、搜索和K线行情页面的接入修改已撤销，交由其他同事维护。第二阶段涉及开户、卡券能力、额外订单字段和 WS 契约的内容，仍需确认后实施。实际范围及验证结果以实施说明为准。
