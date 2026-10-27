# RWA合约完整请求清单

> 本文保留第一阶段实施前的接口审计结果及行号。当前市场传递、收藏、配置和杠杆适配状态见 [第一阶段实施说明](../docs/RWA合约第一阶段市场隔离实施说明.md)。

更新日期：2026-10-13。

按页面分组、真实分支限制和待确认的代码修改方案见 [RWA合约按页面接口清单与适配方案](../docs/RWA合约按页面接口清单与适配方案.md)。

## 范围和计数

本清单覆盖 RWA 合约交易页、币对抽屉和行情入口、K线与盘口、持仓和委托组件、杠杆与保证金弹窗、止盈止损、历史订单、交易设置及合约信息页面。上一份主页面清单中的 25 个接口包含在本清单中，扩展检查另外补充了 46 个不同方法和路径的接口。

按 HTTP 方法和完整路径去重，本次找到 **71 个共享合约实现可构造的 RWA REST 接口能力（45 个 GET、26 个 POST）**。同一路径的不同封装方法、分页、交易对和 ORDER/ENTRUST 参数不重复计数。

这里的“可按 RWA 参数构造”是客户端静态路径能力，不等同于当前实际生效的RWA调用。部分引用位置仅在模拟盘分支执行，板块V2 Controller当前固定普通U本位；具体以按页面方案的状态标注为准。共享页面或组件必须收到 `rwaFutures` 才会发往 RWA 路径，并非所有入口都已实际触发或通过后台联调。未发现实际调用的方法、固定走普通 U 本位的流程和 WebSocket 分别列在后文，不混入这一计数。

## 市场参数与入口

- [msx_rwa_futures_page.dart 25](../lib/msx_rwa/msx_pages/msx_rwa_futures_page.dart:25)：RWA 独立页传入 `rwaFutures`。
- [msx_k_line_market_type_enum.dart 143](../lib/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart:143)：`futuresTypeApi()` 映射为 `future-u/rwa`。
- [msx_futures_k_line_repository.dart 9](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:9)：`MSXFuturesRepository(type: ...)` 保存市场类型并生成路径前缀。
- [msx_futures_header_market.dart 311](../lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart:311)：更多菜单带入当前市场；设置和合约信息在 [msx_futures_header_market.dart 364](../lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart:364) 与 [msx_futures_header_market.dart 398](../lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart:398) 继续传递当前市场。
- [msx_futures_history_list.dart 76](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:76)：历史页面使用自身 `coinType` 创建 Repository。

## REST 接口、定义和调用位置

以下为完整路径。每个接口列出方法定义和合约相关调用位置；同一路径多个方法合并展示。代码链接行号对应当前工作区，后续调整可按方法名定位。

### 行情、K线、盘口和币对列表

#### 1. GET /ex/future-u/rwa/market/public/contract/risk-balance

- 方法：`getContractRiskBalanceList()`；定义：[msx_futures_home_repositiory.dart 2138](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2138)。
- 调用位置：[msx_futures_risk_fund_list.dart 184](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_fund_list.dart:184)；[msx_futures_trading_rules_list.dart 376](../lib/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart:376)。
- 另一套信息组件方法：`getRiskFundList()`；定义：[msx_futures_information_repository.dart 43](../lib/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart:43)；调用：[msx_futures_information_tab_page_risk_fund.dart 111](../lib/msx_futures/msx_information/msx_futures_information_tab_page_risk_fund.dart:111)；[msx_futures_information_tab_page_trading_rules.dart 163](../lib/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart:163)。这些组件通过 `futuresTypeApi` 参数生成同一路径；独立 `MSXFuturesInformationPage` 默认固定普通 U 本位，不能将其默认入口认定为 RWA。

#### 2. GET /ex/future-u/rwa/market/public/leverage/bracket/detail

- 方法：`symbolLeverBracket()`；定义：[msx_futures_home_repositiory.dart 332](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:332)。
- 调用位置：[msx_futures_adjust_lever_dialog.dart 94](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:94)；[msx_futures_adjust_lever_page.dart 156](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:156)；[msx_futures_page_list.dart 1647](../lib/msx_home_futures/msx_futures_page_list.dart:1647)。
- 方法：`getSymbolRiskLimitsList()`；定义：[msx_futures_home_repositiory.dart 2184](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2184)。
- 调用位置：[msx_futures_risk_limits_list.dart 206](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_limits_list.dart:206)。
- 另一套信息组件方法：`getRiskLimitsList()`；定义：[msx_futures_information_repository.dart 84](../lib/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart:84)；调用：[msx_futures_information_tab_page_risk_limits.dart 88](../lib/msx_futures/msx_information/msx_futures_information_tab_page_risk_limits.dart:88)。这些组件通过 `futuresTypeApi` 参数生成同一路径；独立 `MSXFuturesInformationPage` 默认固定普通 U 本位，不能将其默认入口认定为 RWA。

#### 3. GET /ex/future-u/rwa/market/public/leverage/bracket/list

- 方法：`allSymbolLeverList()`；定义：[msx_futures_home_repositiory.dart 322](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:322)。
- 调用位置：[msx_futures_adjust_lever_dialog.dart 99](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:99)；[msx_futures_page_list.dart 1654](../lib/msx_home_futures/msx_futures_page_list.dart:1654)。

#### 4. GET /ex/future-u/rwa/market/public/plate/list

- 方法：`plateList()`；定义：[msx_futures_k_line_repository.dart 169](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:169)。
- 调用位置：[msx_futures_drawer_quota_widget.dart 180](../lib/msx_home_futures/msx_futures_drawer_quota_widget.dart:180)。
- 方法：`obtainPlateList()`；定义：[msx_futures_quota_repo.dart 218](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:218)。
- 调用位置：[msx_futures_quota_list.dart 141](../lib/msx_quota_futures/msx_futures_quota_list.dart:141)。

#### 5. GET /ex/future-u/rwa/market/public/plate/v2/list

- 方法：`obtainPlateListV2()`；定义：[msx_futures_quota_repo.dart 231](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:231)。
- 调用位置：[msx_future_quota_page_controller.dart 104](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:104)。

#### 6. GET /ex/future-u/rwa/market/public/q/deal

- 方法：`deal()`；定义：[msx_futures_k_line_repository.dart 61](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:61)。
- 调用位置：[msx_trade_repository.dart 182](../lib/msx_apis/msx_k_line/msx_trade_repository.dart:182)。

#### 7. GET /ex/future-u/rwa/market/public/q/depth

- 方法：`depth()`；定义：[msx_futures_k_line_repository.dart 121](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:121)。
- 调用位置：[msx_depth_repository.dart 467](../lib/msx_apis/msx_k_line/msx_depth_repository.dart:467)。

#### 8. GET /ex/future-u/rwa/market/public/q/funding-rate

- 方法：`symbolFundRate()`；定义：[msx_futures_home_repositiory.dart 607](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:607)。
- 调用位置：[msx_futures_trading_rules_list.dart 397](../lib/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart:397)；[msx_futures_page_list.dart 1548](../lib/msx_home_futures/msx_futures_page_list.dart:1548)。
- 另一套信息组件方法：`getFundRate()`；定义：[msx_futures_information_repository.dart 30](../lib/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart:30)；调用：[msx_futures_information_tab_page_trading_rules.dart 252](../lib/msx_futures/msx_information/msx_futures_information_tab_page_trading_rules.dart:252)。这些组件通过 `futuresTypeApi` 参数生成同一路径；独立 `MSXFuturesInformationPage` 默认固定普通 U 本位，不能将其默认入口认定为 RWA。

#### 9. GET /ex/future-u/rwa/market/public/q/funding-rate-record

- 方法：`getFundingRateRecordList()`；定义：[msx_futures_home_repositiory.dart 2117](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2117)。
- 调用位置：[msx_futures_funding_rate_list.dart 196](../lib/msx_biz/msx_futures/msx_pages/msx_futures_funding_rate_list.dart:196)。
- 另一套信息组件方法：`getFundingRatesList()`；定义：[msx_futures_information_repository.dart 13](../lib/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart:13)；调用：[msx_futures_information_tab_page_fee.dart 161](../lib/msx_futures/msx_information/msx_futures_information_tab_page_fee.dart:161)。这些组件通过 `futuresTypeApi` 参数生成同一路径；独立 `MSXFuturesInformationPage` 默认固定普通 U 本位，不能将其默认入口认定为 RWA。

#### 10. GET /ex/future-u/rwa/market/public/q/index-price

- 方法：`allIndexPrice()`；定义：[msx_futures_home_repositiory.dart 625](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:625)。
- 调用位置：[msx_futures_page_list.dart 2114](../lib/msx_home_futures/msx_futures_page_list.dart:2114)。

#### 11. GET /ex/future-u/rwa/market/public/q/kline

- 方法：`getQKlineList()`；定义：[msx_futures_home_repositiory.dart 2158](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2158)。
- 调用位置：[msx_futures_contract_index_list.dart 192](../lib/msx_biz/msx_futures/msx_pages/msx_futures_contract_index_list.dart:192)。
- 方法：`kline()`；定义：[msx_futures_k_line_repository.dart 95](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:95)。
- 调用位置：[msx_kline_repository.dart 393](../lib/msx_apis/msx_k_line/msx_kline_repository.dart:393)；[msx_kline_repository.dart 412](../lib/msx_apis/msx_k_line/msx_kline_repository.dart:412)。
- 另一套信息组件方法：`getIndexList()`；定义：[msx_futures_information_repository.dart 60](../lib/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart:60)；调用：[msx_futures_information_tab_page_index.dart 293](../lib/msx_futures/msx_information/msx_futures_information_tab_page_index.dart:293)。这些组件通过 `futuresTypeApi` 参数生成同一路径；独立 `MSXFuturesInformationPage` 默认固定普通 U 本位，不能将其默认入口认定为 RWA。

#### 12. GET /ex/future-u/rwa/market/public/q/mark-price

- 方法：`allMarkPrice()`；定义：[msx_futures_home_repositiory.dart 657](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:657)。
- 调用位置：[msx_global_var.dart 250](../lib/msx_apis/msx_global_state/msx_global_var.dart:250)；[msx_futures_page_list.dart 1599](../lib/msx_home_futures/msx_futures_page_list.dart:1599)。
- 方法：`markPrice()`；定义：[msx_futures_k_line_repository.dart 154](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:154)。
- 调用位置：[msx_ticker_repository.dart 226](../lib/msx_apis/msx_k_line/msx_ticker_repository.dart:226)。

#### 13. GET /ex/future-u/rwa/market/public/q/symbol-index-price

- 方法：`oneIndexPrice()`；定义：[msx_futures_home_repositiory.dart 650](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:650)。
- 调用位置：[msx_futures_page_list.dart 1592](../lib/msx_home_futures/msx_futures_page_list.dart:1592)。
- 方法：`symbolIndexPrice()`；定义：[msx_futures_k_line_repository.dart 136](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:136)。
- 调用位置：[msx_ticker_repository.dart 233](../lib/msx_apis/msx_k_line/msx_ticker_repository.dart:233)。

#### 14. GET /ex/future-u/rwa/market/public/q/symbol-mark-price

- 方法：`oneMarkPrice()`；定义：[msx_futures_home_repositiory.dart 666](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:666)。
- 调用位置：[msx_futures_page_list.dart 1606](../lib/msx_home_futures/msx_futures_page_list.dart:1606)。

#### 15. GET /ex/future-u/rwa/market/public/q/ticker

- 方法：`symbolTicker()`；定义：[msx_futures_home_repositiory.dart 632](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:632)。
- 调用位置：[msx_futures_page_list.dart 1613](../lib/msx_home_futures/msx_futures_page_list.dart:1613)。
- 方法：`ticker()`；定义：[msx_futures_k_line_repository.dart 73](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:73)。
- 调用位置：[msx_ticker_repository.dart 221](../lib/msx_apis/msx_k_line/msx_ticker_repository.dart:221)。

#### 16. GET /ex/future-u/rwa/market/public/q/tickers

- 方法：`allCoinTicker()`；定义：[msx_futures_home_repositiory.dart 614](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:614)。
- 调用位置：[msx_futures_page_list.dart 2107](../lib/msx_home_futures/msx_futures_page_list.dart:2107)。
- 方法：`obtainFuturesTickers()`；定义：[msx_futures_quota_repo.dart 323](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:323)。
- 调用位置：[msx_global_var.dart 231](../lib/msx_apis/msx_global_state/msx_global_var.dart:231)；[msx_futures_quota_repo.dart 270](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:270)。

#### 17. GET /ex/future-u/rwa/market/public/symbol/coins

- 方法：`allCoinSymbolCoins()`；定义：[msx_futures_home_repositiory.dart 1542](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1542)。
- 调用位置：[msx_futures_history_list.dart 915](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:915)。

#### 18. GET /ex/future-u/rwa/market/public/symbol/list

- 方法：`allSymbolList()`；定义：[msx_futures_home_repositiory.dart 594](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:594)。
- 调用位置：[msx_futures_contract_index_list.dart 246](../lib/msx_biz/msx_futures/msx_pages/msx_futures_contract_index_list.dart:246)；[msx_futures_funding_rate_list.dart 223](../lib/msx_biz/msx_futures/msx_pages/msx_futures_funding_rate_list.dart:223)；[msx_futures_risk_fund_list.dart 211](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_fund_list.dart:211)；[msx_futures_risk_limits_list.dart 233](../lib/msx_biz/msx_futures/msx_pages/msx_futures_risk_limits_list.dart:233)；[msx_futures_trading_rules_list.dart 406](../lib/msx_biz/msx_futures/msx_pages/msx_futures_trading_rules_list.dart:406)；[msx_futures_infors_screen_view.dart 292](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_infors_screen_view.dart:292)；[msx_futures_drawer_widget.dart 425](../lib/msx_home_futures/msx_futures_drawer_widget.dart:425)；[msx_futures_drawer_widget.dart 432](../lib/msx_home_futures/msx_futures_drawer_widget.dart:432)；[msx_futures_page_list.dart 1289](../lib/msx_home_futures/msx_futures_page_list.dart:1289)；[msx_futures_page_list.dart 1309](../lib/msx_home_futures/msx_futures_page_list.dart:1309)。

### 持仓、杠杆、保证金和平仓

#### 19. POST /ex/future-u/rwa/trade/position/adjust-leverage

- 方法：`updatePositionLever()`；定义：[msx_futures_home_repositiory.dart 543](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:543)。
- 调用位置：[msx_futures_adjust_lever_dialog.dart 267](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:267)；[msx_futures_adjust_lever_page.dart 224](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:224)。

#### 20. GET /ex/future-u/rwa/trade/position/adl

- 方法：`getPositionAdl()`；定义：[msx_futures_home_repositiory.dart 552](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:552)。
- 调用位置：[msx_futures_page_list.dart 2065](../lib/msx_home_futures/msx_futures_page_list.dart:2065)。

#### 21. POST /ex/future-u/rwa/trade/position/change-type

- 方法：`updatePositionType()`；定义：[msx_futures_home_repositiory.dart 524](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:524)。
- 调用位置：[msx_futures_adjust_lever_dialog.dart 239](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:239)；[msx_futures_margin_type_dialog.dart 91](../lib/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart:91)；[msx_futures_adjust_lever_page.dart 218](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:218)。

#### 22. POST /ex/future-u/rwa/trade/position/close-all

- 方法：`closeAllPositions()`；定义：[msx_futures_home_repositiory.dart 374](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:374)。
- 调用位置：[msx_futures_position_page.dart 365](../lib/msx_home_futures/msx_futures_position_page.dart:365)。

#### 23. GET /ex/future-u/rwa/trade/position/leverage-mode

- 方法：`getLeverageMode()`；定义：[msx_futures_home_repositiory.dart 2193](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2193)。
- 调用位置：[msx_futures_settings_page.dart 1101](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1101)；[msx_futures_lever_model_provider.dart 30](../lib/msx_futures/msx_core/msx_futures_lever_model_provider.dart:30)。
- 主页面间接触发 Notifier：[msx_futures_page_list.dart 1085](../lib/msx_home_futures/msx_futures_page_list.dart:1085)、[msx_futures_page_list.dart 1425](../lib/msx_home_futures/msx_futures_page_list.dart:1425)；保证金模式弹窗间接触发：[msx_futures_margin_type_dialog.dart 109](../lib/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart:109)。
- 条件：Notifier 的市场取自 `visibleMarketTypeProvider`，不能仅凭当前交易页是 RWA 就认定它已请求 RWA；具体限制见后文。

#### 24. POST /ex/future-u/rwa/trade/position/leverage-mode

- 方法：`setLeverageMode()`；定义：[msx_futures_home_repositiory.dart 2203](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2203)。
- 调用位置：[msx_futures_settings_page.dart 1114](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1114)。
- 条件：设置页直接使用自身 `coinType`，与主页面经 Notifier 查询的市场选择方式不同。

#### 25. GET /ex/future-u/rwa/trade/position/list

- 方法：`allPositionList()`；定义：[msx_futures_home_repositiory.dart 352](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:352)。
- 调用位置：[msx_futures_adjust_lever_dialog.dart 203](../lib/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart:203)；[msx_futures_margin_type_dialog.dart 106](../lib/msx_futures/msx_dialog/msx_futures_margin_type_dialog.dart:106)；[msx_futures_adjust_lever_page.dart 242](../lib/msx_futures/msx_widgets/msx_futures_adjust_lever_page.dart:242)；[msx_futures_page_list.dart 1706](../lib/msx_home_futures/msx_futures_page_list.dart:1706)。
- 方法：`positionList()`；定义：[msx_futures_k_line_repository.dart 223](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:223)。
- 调用位置：[msx_kline_data_repository.dart 699](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:699)。

#### 26. GET /ex/future-u/rwa/trade/position/list-history

- 方法：`positionHistory()`；定义：[msx_futures_home_repositiory.dart 1971](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1971)。
- 调用位置：[msx_futures_history_list.dart 1174](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1174)。

#### 27. POST /ex/future-u/rwa/trade/position/margin

- 方法：`modifyMargin()`；定义：[msx_futures_home_repositiory.dart 396](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:396)。
- 调用位置：[msx_futures_adjust_margin_dialog.dart 638](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_adjust_margin_dialog.dart:638)。

#### 28. GET /ex/future-u/rwa/trade/position/position-bill-list

- 方法：`copyTradeBillList()`；定义：[msx_futures_home_repositiory.dart 736](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:736)。
- 调用位置：[msx_copytrade_price_history_dialog.dart 49](../lib/msx_futures/msx_dialog/msx_copytrade_price_history_dialog.dart:49)。

### 下单、改单、撤单、止盈止损及委托历史

#### 29. POST /ex/future-u/rwa/trade/entrust/batch/cancel-profit-stop

- 方法：`cancelProfitStopPL()`；定义：[msx_futures_home_repositiory.dart 1410](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1410)。
- 调用位置：[msx_position_tpsl_setting_dialog.dart 388](../lib/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart:388)；[msx_position_update_tpsl_dialog.dart 669](../lib/msx_futures/msx_dialog/msx_position_update_tpsl_dialog.dart:669)。

#### 30. POST /ex/future-u/rwa/trade/entrust/cancel-all-plan

- 方法：`cancelAllPlanEntrust()`；定义：[msx_futures_home_repositiory.dart 1233](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1233)。
- 调用位置：[msx_futures_history_list.dart 1307](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1307)；[msx_futures_current_delegation_page.dart 389](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:389)。

#### 31. POST /ex/future-u/rwa/trade/entrust/cancel-all-profit-stop

- 方法：`cancelAllStopPL()`；定义：[msx_futures_home_repositiory.dart 1385](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1385)。
- 调用位置：[msx_futures_history_list.dart 1300](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1300)；[msx_futures_current_delegation_page.dart 381](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:381)。

#### 32. POST /ex/future-u/rwa/trade/entrust/cancel-all-track

- 方法：`cancelAllTrack()`；定义：[msx_futures_home_repositiory.dart 1253](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1253)。
- 调用位置：[msx_futures_history_list.dart 1314](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1314)；[msx_futures_current_delegation_page.dart 396](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:396)。

#### 33. POST /ex/future-u/rwa/trade/entrust/cancel-profit-stop

- 方法：`cancelStopPL()`；定义：[msx_futures_home_repositiory.dart 1370](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1370)。
- 调用位置：[msx_futures_current_cell.dart 662](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:662)；[msx_position_tpsl_setting_dialog.dart 400](../lib/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart:400)；[msx_position_update_tpsl_dialog.dart 683](../lib/msx_futures/msx_dialog/msx_position_update_tpsl_dialog.dart:683)；[msx_stopPL_settings_position_dialog.dart 185](../lib/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart:185)；[msx_tpsl_all_dialog.dart 181](../lib/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart:181)；[msx_futures_current_delegation_page.dart 339](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:339)。

#### 34. POST /ex/future-u/rwa/trade/entrust/cancel-track

- 方法：`cancelTrack()`；定义：[msx_futures_home_repositiory.dart 1274](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1274)。
- 调用位置：[msx_futures_current_cell.dart 676](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:676)；[msx_futures_current_delegation_page.dart 351](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:351)。

#### 35. POST /ex/future-u/rwa/trade/entrust/create-plan

- 方法：`createPlanOrder()`；定义：[msx_futures_home_repositiory.dart 974](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:974)。
- 调用位置：[msx_futures_page_list.dart 2441](../lib/msx_home_futures/msx_futures_page_list.dart:2441)。

#### 36. POST /ex/future-u/rwa/trade/entrust/create-profit

- 方法：`createStopProfitLoss()`；定义：[msx_futures_home_repositiory.dart 1318](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1318)。
- 调用位置：[msx_position_tpsl_setting_dialog.dart 343](../lib/msx_futures/msx_dialog/msx_position_tpsl_setting_dialog.dart:343)；[msx_stopPL_settings_position_dialog.dart 241](../lib/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart:241)；[msx_tpsl_all_dialog.dart 259](../lib/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart:259)。

#### 37. POST /ex/future-u/rwa/trade/entrust/create-track

- 方法：`createTrackOrder()`；定义：[msx_futures_home_repositiory.dart 1050](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1050)。
- 调用位置：[msx_futures_page_list.dart 2495](../lib/msx_home_futures/msx_futures_page_list.dart:2495)。

#### 38. GET /ex/future-u/rwa/trade/entrust/plan-list-history

- 方法：`planListHistory()`；定义：[msx_futures_home_repositiory.dart 1865](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1865)。
- 调用位置：[msx_futures_history_list.dart 1021](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1021)。

#### 39. GET /ex/future-u/rwa/trade/entrust/profit-list

- 方法：`stopProfitLossList()`；定义：[msx_futures_home_repositiory.dart 1286](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1286)。
- 调用位置：[msx_futures_page_list.dart 1952](../lib/msx_home_futures/msx_futures_page_list.dart:1952)；[msx_kline_data_repository.dart 715](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:715)。
- 方法：`stopProfitLossListHistory()`；定义：[msx_futures_home_repositiory.dart 1891](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1891)。
- 调用位置：[msx_futures_history_list.dart 984](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:984)。

#### 40. GET /ex/future-u/rwa/trade/entrust/track-list

- 方法：`trackList()`；定义：[msx_futures_home_repositiory.dart 1167](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1167)。
- 调用位置：[msx_futures_page_list.dart 2009](../lib/msx_home_futures/msx_futures_page_list.dart:2009)；[msx_kline_data_repository.dart 722](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:722)。
- 方法：`currentTrackListHistory()`；定义：[msx_futures_home_repositiory.dart 1720](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1720)。
- 调用位置：[msx_futures_history_list.dart 1115](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1115)。

#### 41. GET /ex/future-u/rwa/trade/entrust/track-list-history

- 方法：`trackListHistory()`；定义：[msx_futures_home_repositiory.dart 1698](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1698)。
- 调用位置：[msx_futures_history_list.dart 1090](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1090)。

#### 42. POST /ex/future-u/rwa/trade/entrust/update-profit-stop

- 方法：`updateStopProfitLoss()`；定义：[msx_futures_home_repositiory.dart 1348](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1348)。
- 调用位置：[msx_stopPL_settings_position_dialog.dart 213](../lib/msx_futures/msx_dialog/msx_stopPL_settings_position_dialog.dart:213)；[msx_tpsl_all_dialog.dart 220](../lib/msx_futures/msx_tpsl/msx_tpsl_all_dialog.dart:220)。

#### 43. POST /ex/future-u/rwa/trade/order-entrust/cancel

- 方法：`cancelEntrust()`；定义：[msx_futures_home_repositiory.dart 1193](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1193)。
- 调用位置：[msx_futures_current_cell.dart 652](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:652)；[msx_futures_current_delegation_page.dart 328](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:328)。

#### 44. GET /ex/future-u/rwa/trade/order-entrust/list

- 方法：`entrustList()`；定义：[msx_futures_home_repositiory.dart 1146](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1146)。
- 调用位置：[msx_futures_page_list.dart 1924](../lib/msx_home_futures/msx_futures_page_list.dart:1924)；[msx_futures_page_list.dart 1981](../lib/msx_home_futures/msx_futures_page_list.dart:1981)；[msx_kline_data_repository.dart 708](../lib/msx_k_line/msx_utils/msx_kline_data_repository.dart:708)。
- 方法：`entrustListHistory()`；定义：[msx_futures_home_repositiory.dart 1796](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1796)。
- 调用位置：[msx_futures_history_list.dart 930](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:930)。
- 方法：`orderEntrustList()`；定义：[msx_futures_k_line_repository.dart 246](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:246)。
- 调用位置：[msx_mini_k_line_widget.dart 1081](../lib/msx_k_line/msx_widget/msx_mini_k_line_widget.dart:1081)。

#### 45. POST /ex/future-u/rwa/trade/order/cancel-all

- 方法：`cancelAllEntrust()`；定义：[msx_futures_home_repositiory.dart 1213](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1213)。
- 调用位置：[msx_futures_history_list.dart 1293](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1293)；[msx_futures_current_delegation_page.dart 374](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:374)。

#### 46. POST /ex/future-u/rwa/trade/order/create

- 方法：`createOrder()`；定义：[msx_futures_home_repositiory.dart 798](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:798)。
- 调用位置：[msx_futures_coupon_order_dialog.dart 70](../lib/msx_futures/msx_coupons/msx_futures_coupon_order_dialog.dart:70)；[msx_futures_page_list.dart 2545](../lib/msx_home_futures/msx_futures_page_list.dart:2545)；[msx_futures_position_page.dart 310](../lib/msx_home_futures/msx_futures_position_page.dart:310)；[msx_futures_close_pop_widget.dart 734](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart:734)；[msx_futures_close_pop_widget.dart 778](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart:778)。
- 方法：`createBackHandOrder()`；定义：[msx_futures_home_repositiory.dart 925](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:925)。
- 调用位置：[msx_futures_position_page.dart 273](../lib/msx_home_futures/msx_futures_position_page.dart:273)。

#### 47. POST /ex/future-u/rwa/trade/order/follow-up

- 方法：`followUpOrder()`；定义：[msx_futures_home_repositiory.dart 1625](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1625)。
- 调用位置：[msx_futures_current_cell.dart 724](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_current_cell.dart:724)；[msx_futures_current_delegation_page.dart 435](../lib/msx_home_futures/msx_futures_current_delegation_page.dart:435)。

#### 48. GET /ex/future-u/rwa/trade/order/list-history

- 方法：`entrustListHistory()`；定义：[msx_futures_home_repositiory.dart 1796](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1796)。
- 调用位置：[msx_futures_history_list.dart 930](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:930)。

#### 49. GET /ex/future-u/rwa/trade/order/release-margin

- 方法：`orderReleaseMargin()`；定义：[msx_futures_home_repositiory.dart 2008](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2008)。
- 调用位置：[msx_futures_history_cell.dart 634](../lib/msx_biz/msx_futures/msx_widgets/msx_futures_history_cell.dart:634)。

#### 50. GET /ex/future-u/rwa/trade/order/trade-list

- 方法：`tradeListHistory()`；定义：[msx_futures_home_repositiory.dart 1927](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1927)。
- 调用位置：[msx_futures_history_limit_detail.dart 815](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_limit_detail.dart:815)；[msx_futures_history_stopPL_detail.dart 424](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_stopPL_detail.dart:424)；[msx_futures_history_track_detail.dart 374](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_track_detail.dart:374)。

#### 51. POST /ex/future-u/rwa/trade/order/update

- 方法：`updateOrder()`；定义：[msx_futures_home_repositiory.dart 1553](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1553)。
- 调用位置：[msx_futures_order_modify_dialog.dart 724](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_modify_dialog.dart:724)。

### 账户、资金、交易设置和提醒

#### 52. GET /ex/future-u/rwa/user/account/info

- 方法：`isOpenFutures()`；定义：[msx_futures_home_repositiory.dart 411](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:411)。
- 调用位置：[msx_futures_history_list.dart 196](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:196)；[msx_futures_page_list.dart 1460](../lib/msx_home_futures/msx_futures_page_list.dart:1460)。

#### 53. GET /ex/future-u/rwa/user/auto-deleverage/history

- 方法：`autoDeleverageHistory()`；定义：[msx_futures_home_repositiory.dart 1743](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1743)。
- 调用位置：[msx_futures_history_list.dart 1069](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1069)。

#### 54. GET /ex/future-u/rwa/user/balance/bills

- 方法：`balanceBillsHistory()`；定义：[msx_futures_home_repositiory.dart 1947](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1947)。
- 调用位置：[msx_futures_history_list.dart 1148](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1148)。

#### 55. GET /ex/future-u/rwa/user/balance/detail

- 方法：`coinBanlance()`；定义：[msx_futures_home_repositiory.dart 302](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:302)。
- 调用位置：[msx_futures_page_list.dart 1637](../lib/msx_home_futures/msx_futures_page_list.dart:1637)；[msx_futures_coupons_tab.dart 225](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:225)；[msx_futures_coupons_tab.dart 267](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:267)；[msx_futures_coupons_tab.dart 984](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart:984)。

#### 56. GET /ex/future-u/rwa/user/balance/list

- 方法：`allBanlanceList()`；定义：[msx_futures_home_repositiory.dart 289](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:289)。
- 调用位置：[msx_futures_get_sim_bonus_dialog.dart 252](../lib/msx_biz/msx_futures/msx_dialogs/msx_futures_get_sim_bonus_dialog.dart:252)；[msx_futures_page_list.dart 2092](../lib/msx_home_futures/msx_futures_page_list.dart:2092)；[msx_futures_adjust_margin_dialog.dart 152](../lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_adjust_margin_dialog.dart:152)。

#### 57. GET /ex/future-u/rwa/user/power/info

- 方法：`getPowInfo()`；定义：[msx_futures_home_repositiory.dart 314](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:314)。
- 调用位置：[msx_futures_page_list.dart 1474](../lib/msx_home_futures/msx_futures_page_list.dart:1474)。

#### 58. GET /ex/future-u/rwa/user/taker-over/list

- 方法：`takerOverListHistory()`；定义：[msx_futures_home_repositiory.dart 1769](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1769)。
- 调用位置：[msx_futures_history_list.dart 1044](../lib/msx_biz/msx_futures/msx_pages/msx_futures_history_list.dart:1044)。

#### 59. POST /ex/future-u/rwa/user/user/collection/add

- 方法：`collectionAdd()`；定义：[msx_futures_k_line_repository.dart 202](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:202)。
- 调用位置：[msx_futures_quota_repo.dart 578](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:578)。

#### 60. POST /ex/future-u/rwa/user/user/collection/cancel

- 方法：`collectionCancel()`；定义：[msx_futures_k_line_repository.dart 193](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:193)。
- 调用位置：[msx_futures_quota_repo.dart 581](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:581)。

#### 61. GET /ex/future-u/rwa/user/user/collection/list

- 方法：`collectionList()`；定义：[msx_futures_k_line_repository.dart 184](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:184)。
- 调用位置：[msx_futures_page_list.dart 2124](../lib/msx_home_futures/msx_futures_page_list.dart:2124)；[msx_futures_drawer_list_cell.dart 426](../lib/msx_home_futures/msx_widgets/msx_futures_drawer_list_cell.dart:426)；[msx_futures_header_market.dart 477](../lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart:477)；[msx_k_line_main_page.dart 1107](../lib/msx_k_line/msx_k_line_main_page.dart:1107)。

#### 62. GET /ex/future-u/rwa/user/user/setting/notify/funding-rate-clearing

- 方法：`getNotifyFundingRateClearing()`；定义：[msx_futures_home_repositiory.dart 2069](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2069)。
- 调用位置：[msx_futures_settings_page.dart 1043](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1043)。

#### 63. POST /ex/future-u/rwa/user/user/setting/notify/funding-rate-clearing

- 方法：`postNotifyFundingRateClearing()`；定义：[msx_futures_home_repositiory.dart 2078](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2078)。
- 调用位置：[msx_futures_settings_page.dart 1056](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1056)。

#### 64. GET /ex/future-u/rwa/user/user/setting/notify/order-execution

- 方法：`getNotifyOrderExecution()`；定义：[msx_futures_home_repositiory.dart 2093](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2093)。
- 调用位置：[msx_futures_settings_page.dart 1072](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1072)。

#### 65. POST /ex/future-u/rwa/user/user/setting/notify/order-execution

- 方法：`postNotifyOrderExecution()`；定义：[msx_futures_home_repositiory.dart 2102](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2102)。
- 调用位置：[msx_futures_settings_page.dart 1085](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1085)。

#### 66. GET /ex/future-u/rwa/user/user/setting/notify/profit-trigger

- 方法：`getNotifyProfitTrigger()`；定义：[msx_futures_home_repositiory.dart 2045](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2045)。
- 调用位置：[msx_futures_settings_page.dart 1014](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1014)。

#### 67. POST /ex/future-u/rwa/user/user/setting/notify/profit-trigger/update

- 方法：`postNotifyProfitTrigger()`；定义：[msx_futures_home_repositiory.dart 2054](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2054)。
- 调用位置：[msx_futures_settings_page.dart 1027](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1027)。

#### 68. GET /ex/future-u/rwa/user/user/setting/price-protection

- 方法：`getPriceProtection()`；定义：[msx_futures_home_repositiory.dart 2020](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2020)。
- 调用位置：[msx_futures_settings_page.dart 995](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:995)。

#### 69. POST /ex/future-u/rwa/user/user/setting/price-protection

- 方法：`postPriceProtection()`；定义：[msx_futures_home_repositiory.dart 2030](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:2030)。
- 调用位置：[msx_futures_settings_page.dart 1007](../lib/msx_biz/msx_futures/msx_pages/msx_setting/msx_futures_settings_page.dart:1007)。

#### 70. GET /ex/future-u/rwa/user/user/step-rate/getUserStepRate

- 方法：`userStepRate()`；定义：[msx_futures_home_repositiory.dart 279](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:279)。
- 调用位置：[msx_futures_page_list.dart 1538](../lib/msx_home_futures/msx_futures_page_list.dart:1538)。

#### 71. GET /ex/future-u/rwa/user/welfare/future-coupon

- 方法：`validCoupons()`；定义：[msx_futures_home_repositiory.dart 342](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:342)。
- 调用位置：[msx_futures_page_list.dart 1576](../lib/msx_home_futures/msx_futures_page_list.dart:1576)。

## 请求触发与参数约束

- 行情、配置接口随首次进入、币对切换、返回页面或进入行情和信息页触发，具体以对应调用位置为准。
- 账户、持仓、订单、设置和提醒受登录态及合约开通状态控制；分页历史需要进入对应页面或切换列表。
- 调整杠杆、保证金、平仓、反手、改单、追单、撤单、止盈止损增改删等 POST 请求由用户操作触发，并非页面进入就全部调用。
- 收藏增删在登录时调用接口，未登录时使用本地收藏。
- 下单与平仓共用 `/trade/order/create`；反手下单也使用同一路径。主页面和普通平仓调用会传入 RWA 的 `instrumentId`、`stockType`；其他下单封装的字段支持需分别核对，不能由相同路径推断参数一致。
- 此清单未验证服务器部署、字段契约或请求成功率；网页/H5 和资产公共模块不因从 RWA 入口跳转而自动生成 RWA 请求。

## 有定义但未找到实际调用的方法

这些方法具备按市场拼接路径的能力，但没有找到对应合约业务调用，不能标为已触发的 RWA 请求。

| 方法 | HTTP 和路径 | 定义位置 |
|---|---|---|
| `isReadRiskBook` | `GET` `/ex/future-u/rwa/user/notice/has-view-notice/INNOVATION_PLATE` | [msx_futures_home_repositiory.dart 491](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:491) |
| `positionCloseAll` | `POST` `/ex/future-u/rwa/trade/position/close-all` | [msx_futures_home_repositiory.dart 1515](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1515) |
| `getShareTemplate` | `GET` `/ex/future-u/rwa/user/share/template` | [msx_futures_home_repositiory.dart 1526](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1526) |
| `tickers` | `GET` `/ex/future-u/rwa/market/public/q/tickers` | [msx_futures_k_line_repository.dart 86](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:86) |
| `tradeList` | `GET` `/ex/future-u/rwa/trade/order/trade-list` | [msx_futures_k_line_repository.dart 290](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:290) |

另外，`cancelOrder()` 的 `/trade/order/cancel` 虽存在于合约 Repository，但当前发现的同名调用属于现货或股票 Repository；合约当前撤单使用 `cancelEntrust()`。`cancelAllOrder()` 与实际使用的 `cancelAllEntrust()` 共用 `/trade/order/cancel-all`。不要把同名方法匹配误认为 RWA 调用。

## 固定普通合约或依赖全局市场的流程

1. **开通账户及协议流程固定普通 U 本位。** [msx_futures_open_dialog.dart 195](../lib/msx_futures/msx_dialog/msx_futures_open_dialog.dart:195) 将非模拟盘转换为 `uType`；[msx_open_futures_account_dialog.dart 39](../lib/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart:39) 同样处理。因此账户开通、区域校验、风险书阅读和预测协议读写不能计为当前实际 RWA 请求。相关定义为 `openFutures()`、`openFuturesCheckRegion()`、`readRiskBook()`、`isReadPredictProtocol()`、`openPridictFutures()`。主页面自身的 `isOpenFutures()` 仍按当前市场请求，与弹窗流程要区分。

2. **杠杆模式依赖全局可见市场。** [msx_futures_lever_model_provider.dart 25](../lib/msx_futures/msx_core/msx_futures_lever_model_provider.dart:25) 读取 `visibleMarketTypeProvider` 再创建 Repository；当前 RWA 独立入口及主交易视图未找到同步该 Provider 为 RWA 的代码。因此主页面经 Notifier 查询的 `/position/leverage-mode` 可能仍走普通 U 本位；设置页按自身 `coinType` 的直接调用具备 RWA 路径能力。

3. **跟单接口固定普通 U 本位。** `currentLeaderList()`、`updateCopyTradeStopPL()`、`closeCopyTrade()` 使用 `/ex/future-u/copytrading/...`，没有 RWA 前缀。定义见 [msx_futures_home_repositiory.dart 706](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:706)、[msx_futures_home_repositiory.dart 1426](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1426)、[msx_futures_home_repositiory.dart 1462](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:1462)。`copyTradeBillList()` 的仓位均价历史则按市场构造，已列入 REST 清单。

4. **收藏列表批量同步固定普通 U 本位。** [msx_futures_quota_repo.dart 558](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:558) 提供 `/ex/$typeApi/user/user/collection/update`，但已找到的调用在 [msx_futures_quota_repo.dart 63](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:63)、[msx_futures_quota_repo.dart 609](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:609) 等处传入普通 U 本位；因此不计为实际 RWA 批量同步。RWA 单个收藏增删通过 `setOptional(... marketType: ...)`，见 [msx_futures_quota_repo.dart 569](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart:569)，已列入清单。

5. **模拟盘奖励不属于 RWA。** `balanceMockReceive()` 和 `getMockBonusConfig()` 仅用于模拟盘；主页面的模拟盘判断见 [msx_futures_page_list.dart 1554](../lib/msx_home_futures/msx_futures_page_list.dart:1554)。

6. **旧外层页面依赖会回退普通 U 本位。** [msx_futures_coupon_order_dialog.dart 38](../lib/msx_futures/msx_coupons/msx_futures_coupon_order_dialog.dart:38) 的市场类型取自 `MSXJCHomeFuturesPageState.of(context)`，缺失时默认 `uType`。RWA 独立入口直接承载交易视图，不创建这个旧容器，因此该弹窗不能直接认定为 RWA 下单。依赖同一旧容器的其他共享 UI 也需要分别核对市场传递；此处仅记录现状。

## WebSocket 请求和订阅

RWA 当前复用标准 Futures WebSocket 地址，并没有 `/future-u/rwa` 专属连接地址。连接地址来自 `futureWsUrl`，市场连接后缀为 `/market`，用户连接后缀为 `/user`。地址选择见 [futures_web_socket_manager.dart 260](../lib/msx_apis/web_socket/futures_web_socket_manager.dart:260)。

| 用途 | 请求或订阅 | 代码位置 |
|---|---|---|
| 当前币对行情 | `subscribe` / `unsubscribe`；ticker、mark price、index price、funding rate 等 | [msx_futures_home_ws_repository.dart 75](../lib/msx_apis/msx_futures/msx_futures_home_ws_repository.dart:75)；[msx_futures_home_ws_repository.dart 89](../lib/msx_apis/msx_futures/msx_futures_home_ws_repository.dart:89) |
| 持仓币对行情 | 全量 tickers 与各持仓币对 ticker、mark_price 订阅 | [msx_futures_home_ws_repository.dart 99](../lib/msx_apis/msx_futures/msx_futures_home_ws_repository.dart:99)；[msx_futures_home_ws_repository.dart 128](../lib/msx_apis/msx_futures/msx_futures_home_ws_repository.dart:128) |
| 用户账户数据 | `sub_user` / 退订；余额、持仓、订单、计划、止盈止损等用户事件 | [msx_futures_user_repository.dart 78](../lib/msx_apis/msx_k_line/msx_futures_user_repository.dart:78)；[futures_web_socket_manager.dart 348](../lib/msx_apis/web_socket/futures_web_socket_manager.dart:348)；[futures_web_socket_manager.dart 371](../lib/msx_apis/web_socket/futures_web_socket_manager.dart:371) |
| K线、深度、成交 | 按币对及 interval/level 订阅，复用 Futures 行情 Repository | [msx_kline_repository.dart 382](../lib/msx_apis/msx_k_line/msx_kline_repository.dart:382)；[msx_depth_repository.dart 467](../lib/msx_apis/msx_k_line/msx_depth_repository.dart:467)；[msx_trade_repository.dart 182](../lib/msx_apis/msx_k_line/msx_trade_repository.dart:182) |

用户订阅直接使用当前登录凭证，不新增 RWA listen-key REST 请求；合约基础 Repository 中的 `listenKey()` 仅是注释。不要在文档或日志中记录凭证值。共享 WebSocket 的服务端产品区分及同名 symbol 行为仍需后台确认。

## 公共请求与业务边界

系统时间、维护提示、广告、手续费抵扣、返佣资料、公共市场提示、划转和策略入口等可能从 RWA 页面触发，但其路径未自动转为 RWA 命名空间。划转属于资产公共流程，策略入口当前按交易对传参，不等于新增 RWA REST 路由。

### RWA 主页面触发的共用查询

以下均为 GET，不计入前面的 71 个 RWA 命名空间接口。

| 用途 | 实际路径 | 定义位置 | 调用位置 |
|---|---|---|---|
| 服务器时间 | `/ex/spot/market/public/time` | [msx_spot_k_line_repository.dart 25](../lib/msx_apis/msx_k_line/msx_spot_k_line_repository.dart:25) | [msx_futures_page_list.dart 1496](../lib/msx_home_futures/msx_futures_page_list.dart:1496) |
| 维护提示 | `/ex/app/public/maintain-tips-config` | [msx_spot_trade_repository.dart 273](../lib/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart:273) | [msx_futures_page_list.dart 1512](../lib/msx_home_futures/msx_futures_page_list.dart:1512) |
| 市场提示 | `/ex/app/public/market-tips-config` | [msx_futures_home_repositiory.dart 673](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart:673) | [msx_futures_page_list.dart 1519](../lib/msx_home_futures/msx_futures_page_list.dart:1519) |
| 悬浮广告 | `/ex/app/public/advert-space/1005` | [msx_home_repository.dart 275](../lib/msx_apis/msx_home/msx_home_repository.dart:275) | [msx_futures_page_list.dart 1526](../lib/msx_home_futures/msx_futures_page_list.dart:1526) |
| 手续费抵扣 | `/ex/spot/account/trade-deduction/fee` | [msx_spot_trade_repository.dart 73](../lib/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart:73) | [msx_futures_page_list.dart 545](../lib/msx_home_futures/msx_futures_page_list.dart:545) |
| 返佣资料 | `/ex/invite/profile/info` | [msx_invitation_repository.dart 7](../lib/msx_apis/msx_invitation/msx_invitation_repository.dart:7) | [msx_futures_page_list.dart 2079](../lib/msx_home_futures/msx_futures_page_list.dart:2079) |
| 计价币精度配置 | `/ex/future-u/market/public/symbol/coin/detail` | [msx_copy_futures_repository.dart 699](../lib/cex_copy_trade/msx_repository/msx_copy_futures_repository.dart:699) | [msx_ct_symbol_provide.dart 28](../lib/cex_copy_trade/msx_repository/msx_ct_symbol_provide.dart:28) |
| 交易页横幅 | `/ex/app/public/banner/list` | [msx_home_repository.dart 187](../lib/msx_apis/msx_home/msx_home_repository.dart:187) | [msx_trade_page_banner_utils.dart 24](../lib/msx_untils/msx_trade_page_banner_utils.dart:24) |
| 热门活动 | `/ex/message/public/letter-notice/list` | [msx_notifications_repository.dart 74](../lib/msx_apis/msx_notifications/msx_notifications_repository.dart:74) | [msx_notification_popular_activity_utils.dart 21](../lib/msx_notifications/msx_utils/msx_notification_popular_activity_utils.dart:21) |

本次只整理文档，不修改请求行为。以上是客户端静态调用清单，不代表后台已部署全部接口、所有页面都已完成 RWA 参数适配或真实接口联调通过。
