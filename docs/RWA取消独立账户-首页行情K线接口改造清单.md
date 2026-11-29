# RWA 取消独立账户 — 首页 Rank / 行情页 / K 线详情页接口改造清单

依据：飞书文档《取消独立RWA账户与合约7×24交易技术方案》（后端 @Zena，2026-11-27，已于 2026-11-28 重新读取在线版本）

**范围：仅首页 Rank、行情页、K 线详情页。交易页、持仓、委托、开户、划转、钱包、私有 WebSocket 等由其他同事负责，不在本清单内（见第 5 节）。**

代码位置基于 2026-11-28 的 `lib/`，行号会随代码变化，以符号名为准。

## 0. 阅读说明

### 0.1 改造类型

| 标记 | 含义 |
| --- | --- |
| B 补参 | 币币、币合约请求显式传 `assetType=0`。方案明确：不传由“只币币/只 Crypto”变为“全部”，不补会混入 RWA |
| C 改值 | RWA 合约请求的 `assetType` 值由 `'rwa'` 改为 `'1'`。**类型保持字符串，不改成整数** |
| 无需 | 方案和答复均表明无变化 |

页面标记：首 = 首页 Rank，行 = 行情页，K = K 线详情页。

### 0.2 方案对这三个页面的直接结论

1. 方案正文改造对象是交易、账户、划转类接口。行情类公共接口（`/market/public/**`）没有列入 `/rwa` 去除清单，后端答复路径无变化。
2. 现货：`assetType` 适用于订单类列表、全部撤单、余额、币种、交易对、行情、板块、收藏；不传由“只币币”变为“全部”，币币页面需传 `assetType=0`。例外：交易对/行情接口不传 `assetType` 且 `tags` 含 `rwa` 时仍只查 RWA。
3. 合约：后端答复 RWA 传 `1`，币合约传 `0`。
4. 合约 7×24：休市、夜间、周末可交易；停牌、HALTED、后台关闭时段仍拦截。答复 E 确认客户端保持现有行为，这三个页面的相关展示（时段标签、停牌按钮、休市展示）均不改。

### 0.3 后端、产品答复及对改造的影响

| 编号 | 问题 | 答复 | 对改造的影响 |
| --- | --- | --- | --- |
| A | 合约行情类接口 `assetType` 取值 | RWA 传 `1`，币合约传 `0`。**类型仍为字符串**，即 `'1'`、`'0'` | `msxRwaFuturesAssetType` 由 `'rwa'` 改为 `'1'`，保持 `String` 常量；代码中直接写的 `'rwa'` 字面量同样改为 `'1'`；币合约补 `'0'`。不改任何函数的参数类型（如 `getFutureOpenPrice(String? assetType)` 保持不变） |
| B | `market` 业务段是否仍有 `/rwa` | 无变化 | 行情路径不动 |
| C | 合约收藏 `add`/`cancel` 是否带 `assetType` | 带 | 币合约传 `'0'`、RWA 合约传 `'1'`，见 3.1.8、3.3.3、4.3 |
| D | 现货公共路径、时段接口路径是否保留 | 保留 | 均不改 |
| E | 日历开关取值，客户端是否兼容 | “与目前一致”，已确认：**保持现有行为** | 客户端休市相关展示、时段标签、停牌按钮均不改，2.8、4.5 无需改 |
| F | 公共行情 WebSocket 订阅 | 保持，币合约不会收到 RWA 推送（要求自行验证） | 订阅参数不改，代码核对结论见 2.7，未联网实测 |
| G | 旧版 App 兼容 | 不用管 | 不需要新旧并存逻辑 |
| H | 公司行动接口 | 保持不变 | 公司行动相关接口全部不改 |
| I | 币本位、模拟盘是否补 `assetType=0` | 没有这类需求 | 只处理 U 本位币合约，币本位、模拟盘代码路径不动 |
| J | 现货收藏 `add`/`cancel` 的传参位置 | 目前怎么传就怎么传；已确认**先不加 `assetType`** | 现货收藏 `add`/`cancel` 保持不变，只处理 `list`、`edit`，见 3.1.8 |

### 0.4 仍未决的问题

无。E 已确认保持现有行为，J 已确认现货收藏 `add`/`cancel` 先不加 `assetType`。

## 1. 公共常量

| # | 位置 | 现状 | 改造点 | 类型 | 影响页面 |
| --- | --- | --- | --- | --- | --- |
| 1.1 | `lib/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart` `msxRwaFuturesAssetType`（`const String ... = 'rwa'`） | RWA 合约 `assetType` 常量 | 值改为 `'1'`，**保持 `String`**。引用点：`msx_rwa_futures_quota_repository.dart`（第 72、101 行）、`msx_rwa_futures_star_repository.dart`（第 29、58 行）、`msx_quota/msx_open_price/msx_open_price_manager.dart`（第 162 行，经 `MSXQuotaApi.getFutureOpenPrice(String? assetType)`，类型不变） | C | 首 行 K |
| 1.2 | 不经常量、直接写 `'rwa'` 的位置 | 见 2.2、2.3、3.1.5、3.1.6、3.1.9、4.3 | 逐个改为 `'1'`；改完全局检索 `assetType` 附近的 `'rwa'` 核对。`'rp': 'rwa'` 本地标记、`msxRwaFuturesTickersScope = 'rwa'`、WebSocket `args: ['rwa']` 不是请求的 `assetType`，不改 | C | 首 行 K |
| 1.3 | 币合约 `assetType` 取值 | 现为不传 | 新增币合约取值 `'0'`，建议在同一文件定义常量，集中使用，避免各处散落字面量 | B | 首 行 K |

## 2. 首页 Rank

首页榜单数据流：`msx_market_ranking_list_controller.dart` 与 `msx_rwa_home_market_follow.dart` 调用行情页同一套仓库，榜单在本地排序。因此首页不新增独立接口，改的是这些共用仓库的参数。

| # | 接口（路径） | 代码位置 | 改造点 | 类型 |
| --- | --- | --- | --- | --- |
| 2.1 | ✅ 现货 24h 行情 `GET /ex/spot/market/public/ticker/24h` | `msx_home/msx_new/msx_service/msx_home_hot_coins_controller.dart` 约第 66 行；`msx_apis/msx_k_line/msx_spot_k_line_repository.dart` `_ticker24hResult`、`ticker24h`、`ticker24hMaps`；`msx_spot_trade/msx_rwa/msx_spot_api_paths.dart` `ticker24hQuery` | 币币分支 `assetType` 现为不传，补 `0`；现货现有 `assetType` 是整数 `1`，**现货保持现有类型不动**，币币沿用同一类型传 `0`。`ticker24hQuery` 已按产品传值，无需改；RWA 保持 `1` | B |
| 2.2 | ✅ 合约行情快照 `GET /ex/{api}/market/public/q/tickers` | `msx_apis/msx_quota/msx_futures_ticker_store.dart` `_fetch`；`msx_apis/msx_k_line/msx_futures_k_line_repository.dart` `tickers()` | U 本位币合约补 `assetType: '0'`；RWA 字面量 `'rwa'` 改为 `'1'`；`rp: 'rwa'` 保留；确认币合约缓存不混入 RWA | B、C |
| 2.3 | ✅ 合约今开 `GET /ex/future-u/market/public/q/open-price` | `msx_quota/msx_api/msx_quota_api.dart` `getFutureOpenPrice`；调用方 `msx_open_price_manager.dart` | 币合约补 `'0'`（现为“普通合约不传”）；RWA 经常量改为 `'1'`；函数参数类型保持 `String?` | B、C |
| 2.4 | ✅ 现货今开 `GET /ex/spot/market/public/kline/open-price` | 同文件 `getSpotOpenPrice`；`msx_open_price_manager.dart` | 币币补 `assetType=0`（沿用现货现有整数类型）；RWA 保持 `1` | B |
| 2.5 | ✅ 现货收藏列表 `GET /ex/spot/account/symbol-star/list`（首页自选） | `msx_spot_k_line_repository.dart` `getSymbolStar`；`msx_apis/msx_quota/msx_quota_repo.dart` `obtainOptionalList` | 币币调用补 `assetType=0`，否则 RWA 收藏混入币币自选；RWA 收藏仓库已传 `1` | B |
| 2.6 | ✅ 合约收藏列表 `GET /ex/{api}/user/user/collection/list` | `msx_apis/msx_quota/msx_futures_favorites_repository.dart` `_readRemote`；`msx_futures_quota_repo.dart` `getFuturesOptionalListService` | 币合约补 `'0'`；RWA `'rwa'` 改为 `'1'` | B、C |
| 2.7 | 公共行情 WebSocket 订阅 | `msx_apis/msx_futures/msx_futures_home_ws_repository.dart`、`msx_apis/msx_quota/msx_tickers_repo.dart`、`msx_apis/web_socket/futures_web_socket_manager.dart` | **无需改**（答复 F）。代码核对：币合约订阅不带范围的 `tickers`，首页注释写明只消费不带范围的普通合约 tickers（`msx_home_market_detail_service.dart` 约第 1204 行）；客户端对 RWA 类型也只接收 scope 为 `rwa`/`1` 的推送。未联网实测，需要时可在测试环境抓一次币合约 `tickers` 推送确认不含 RWA 交易对 | 无需 |
| 2.8 | 榜单 RWA 合约行“休市”展示 | `msx_home/msx_new/msx_subview/msx_ranking_list/msx_rwa_home_market_follow.dart`、`msx_widget/msx_home_rank_status.dart` | 答复 E：保持现有行为，**无需改** | 无需 |
| 2.9 | 榜单失败状态独立性 | `msx_home_rank_status.dart`（`rwaFuturesFailed` 等） | 币合约与 RWA 合约共用接口、靠 `assetType` 区分，两者失败状态保持相互独立（改完后核对，无需改代码结构） | 核对 |

## 3. 行情页

### 3.1 币币现货、币合约（补 `assetType=0`）

| # | 接口（路径） | 代码位置 | 改造点 | 类型 |
| --- | --- | --- | --- | --- |
| 3.1.1 ✅ | 现货交易对配置 `GET /ex/spot/market/public/symbol` | `msx_apis/msx_home/msx_home_repository.dart` `symbolQuery`；`msx_apis/msx_config/msx_spot_market_config_repository.dart` | 币币传 `assetType=0`（现货沿用现有整数类型）。方案例外：交易对/行情不传 `assetType` 且 `tags` 含 `rwa` 时仍只查 RWA，不能破坏 | B |
| 3.1.2 ✅ | 现货币种配置 `.../balance/public/currencies` | 同文件 `currenciesQuery`、`currencies` | 币币传 `assetType=0`（现仅 `version`），保留 `version` 缓存语义；合约标的取 logo 用的 `assetType=3`（`msx_rwa_futures_quota_repository.dart`）不受影响 | B |
| 3.1.3 ✅ | 现货板块 `GET /ex/spot/market/public/plate` | `msx_apis/msx_quota/msx_quota_repo.dart` `obtainPlateList`、`obtainPlateListV2`；`msx_spot_k_line_repository.dart` `plate` | 币币调用传 `assetType=0`。K 线页也调用 `plate()` | B |
| 3.1.4 | 现货 24h 行情 | 同 2.1 | 同 2.1 | B |
| 3.1.5 ✅ | 合约交易对配置 `GET /ex/future-u/market/public/symbol/list` | `msx_apis/msx_config/msx_futures_market_data_repository.dart` `futuresMarketSymbolListParams`（币合约参数为 `isPredict`、`isDelivery`）；币合约目录另由 `msx_futures_market_config_repository.dart` `refreshFromApi` 加载（其请求路径本次未在代码中定位，需核对） | U 本位币合约补 `assetType: '0'`；RWA `'rwa'` 改为 `'1'`；币本位、模拟盘不处理（答复 I） | B、C |
| 3.1.6 ✅ | 合约板块 `GET /ex/{api}/market/public/plate/v2/list`、`plate/list` | `msx_apis/msx_quota/msx_futures_quota_repo.dart` `obtainPlateListV2` 等 | U 本位币合约补 `'0'`；RWA 字面量 `'rwa'` 改为 `'1'` | B、C |
| 3.1.7 | 合约行情快照、今开 | 同 2.2、2.3 | 同上 | B、C |
| 3.1.8 ✅ | 现货收藏 `symbol-star/list`、`edit`、`add`、`cancel/{symbol}` | `msx_spot_k_line_repository.dart` `getSymbolStar`、`editSymbolStar`、`addSymbolStar`、`deleteSymbolStar` | 币币 `list`、整表覆盖 `edit` 传 `assetType=0`（不传 `edit` 可能覆盖 RWA 收藏）。`add`/`cancel` **保持不变，不加 `assetType`**（答复 J） | B |
| 3.1.9 ✅ | 合约收藏 `collection/list`、`update`、`add`、`cancel` | `msx_futures_favorites_repository.dart` `_readRemote`、`_writeRemote`、`_mutateRemote`；`msx_futures_quota_repo.dart` | 币合约 `list` 传 `'0'`；`update`、`add`、`cancel` 请求体都补 `assetType`（币合约 `'0'`、RWA `'1'`，答复 C）。`_mutateRemote` 当前请求体只有 `symbol`，沿用请求体方式追加 | B、C |
| 3.1.10 | 搜索（热门、结果） | `msx_biz/msx_main/msx_search/msx_search_repository.dart`、`msx_search_futures_tickers.dart`、`msx_market/msx_module/msx_rwa_spot/msx_ui/msx_rwa_spot_drawer_search.dart` | 币币、币合约搜索请求补 `assetType`（币币 `0`、币合约 `'0'`）；RWA 合约改为 `'1'`；RWA 现货保持 `1` | B、C |
| 3.1.11 | 币币/币合约行情页抽屉与列表 | `msx_market/msx_module/msx_spot/msx_ui/msx_spot_drawer_page.dart`、`msx_future/msx_ui/msx_future_drawer_page.dart` 及对应 controller | 多复用 3.1.1–3.1.9，无独立接口，改完仓库后核对即可 | B |

### 3.2 RWA 现货

| # | 接口（路径） | 代码位置 | 改造点 | 类型 |
| --- | --- | --- | --- | --- |
| 3.2.1 | 现货交易对/行情/板块/币种/今开（RWA） | `msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart`；`msx_rwa_spot_star_repository.dart` | 现已传 `assetType=1`，无需改 | 无需 |
| 3.2.2 | 现货公共路径 `/ex/spot/market/rwa/public` | `msx_spot_trade/msx_rwa/msx_spot_api_paths.dart`（当前无调用方） | 答复保留（D），无需改 | 无需 |
| 3.2.3 | 现货交易时段规则 | `msx_k_line/msx_rwa/msx_rwa_spot_session.dart` | 方案明确保留，无需改 | 无需 |

### 3.3 RWA 合约

| # | 接口（路径） | 代码位置 | 改造点 | 类型 |
| --- | --- | --- | --- | --- |
| 3.3.1 | 合约交易对/板块/24h 行情/币种 | `msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart` | `assetType` 随 1.1 常量改为 `'1'` | C |
| 3.3.2 | 合约收藏 `collection/list`、`update` | `msx_rwa_futures_star_repository.dart` | 同上改为 `'1'` | C |
| 3.3.3 ✅ | 合约收藏 `add`、`cancel`（RWA） | `msx_rwa_futures_star_repository.dart` `add`/`remove`；`msx_futures_favorites_repository.dart` `_mutateRemote` | 请求体补 `assetType: '1'`（答复 C） | C |
| 3.3.4 | 合约交易对配置（RWA） | `msx_futures_market_data_repository.dart` `futuresMarketSymbolListPath` | 路径不改（答复 B），`assetType` 改为 `'1'` | C |

## 4. K 线详情页

K 线页 `msx_k_line_main_page.dart` 的接口调用链：

- K 线、盘口、成交、24h 行情：`MSXKlineDataRepository`（`msx_k_line/msx_utils/msx_kline_data_repository.dart`）→ 现货 `MSXSpotRepository`、合约 `MSXFuturesRepository(type)`（公共行情）。
- 收藏：`MSXQuotaRepo().obtainOptionalList/changeOptional`（现货）、`MSXFuturesRepository(type).collectionList` 与 `MSXFuturesQuotaRepo().getOptionalList/setOptional`（合约）、`MSXRwaSpotStarRepository`、`MSXRwaFuturesStarRepository`（RWA）。
- RWA 详情：`rwaSpotSymbol`、RWA 合约 symbol detail、`rwaSpotSession`、`rwaContractSession`，以及内容、财报、研报、公司行动接口。

| # | 接口（路径） | 代码位置 | 改造点 | 类型 |
| --- | --- | --- | --- | --- |
| 4.1 | 合约公共行情（K 线、深度、最近成交、symbol detail、ticker）`/{version}/future-u/market/public/...` | `msx_apis/msx_k_line/msx_futures_k_line_repository.dart` `_futuresMarket` | 路径无变化（答复 B），无需改 | 无需 |
| 4.2 | 合约/现货交易时段接口 | `msx_futures_k_line_repository.dart` `rwaContractSession`；`msx_rwa_spot_session.dart` | 路径保留（答复 D） | 无需 |
| 4.3 ✅ | 合约收藏 `collection/list`、`add`、`cancel`（星标） | `msx_futures_k_line_repository.dart` `collectionList`（RWA 字面量 `'rwa'`）；`msx_futures_favorites_repository.dart` | 币合约补 `'0'`；RWA 改为 `'1'`；`add`/`cancel` 带 `assetType`（答复 C） | B、C |
| 4.4 ✅ | 现货收藏 `symbol-star/list`；现货板块 `plate` | `msx_quota_repo.dart` `obtainOptionalList` → `getSymbolStar`；`msx_k_line_main_page.dart` 约第 1306 行 `MSXSpotRepository().plate()` | 币币补 `assetType=0`（同 2.5、3.1.3） | B |
| 4.5 | 7×24 时段的展示层（非新接口） | `msx_k_line/msx_k_line_main_page.dart`（`_loadRwaSpotSession`、标题时段标签、停牌按钮置灰） | 答复 E：保持现有行为，**无需改**。下单拦截相关代码属交易页，由其他同事处理 | 无需 |
| 4.6 | RWA 内容类接口（概览、新闻、财报、研报） | `msx_k_line/msx_rwa/msx_rwa_content_repository.dart`、`msx_rwa_financial_repository.dart` | 方案未涉及，无需改 | 无需 |
| 4.7 | 公司行动 `/ex/spot/order/rwa/corporate-actions/*`、`/ex/spot/market/public/rwa/corporate-actions/status` | `msx_corporate_action/msx_repository/msx_corporate_action_repository.dart` | 答复 H：保持不变，全部不改 | 无需 |

## 5. 不在本次范围（其他同事处理）

以下内容之前清单中曾列出，现按要求移出：

- 合约私有路径入口 `msxFuturesApiPathForMarketKey` 及 `msx_futures_home_repositiory.dart` 下订单、持仓、委托、止盈止损、余额、账户、设置等私有接口去 `/rwa`。
- 私有 listenKey、`FuturesWsManager.rwaUserManager` 合并。
- 开户流程删除、账户信息接口。
- 杠杆分层、手续费抵扣、划转、钱包余额。
- 交易页、7×24 下单拦截逻辑（`msx_rwa_futures_close_policy.dart`、`msx_rwa_futures_action_guard.dart`、`msx_futures_header_market.dart`）。

提示：这些交易侧改动会随网关下线 `/rwa`，K 线页的“交易”按钮最终会跳转到交易页，联调时需与负责交易的同事对齐上线节奏。

## 6. 建议改造顺序

1. 无待确认项，可直接开始。
2. 改常量 `msxRwaFuturesAssetType` 为 `'1'`（保持 String），并新增币合约 `'0'` 常量；清理所有 `assetType` 相关 `'rwa'` 字面量（1.1–1.3）。
3. 币币、币合约请求补 `assetType=0`（2.1–2.6、3.1.x、4.3、4.4），集中在仓库层统一，避免页面各自传参。
4. 合约收藏 `add`/`cancel`/`update` 补 `assetType`（3.1.9、3.3.3、4.3）。
5. 补测试：各请求的 `assetType` 参数（币合约 `'0'`、RWA 合约 `'1'`、币币 `0`、RWA 现货 `1`）、四类自选互不串数据、收藏 `add`/`cancel`/`update` 请求体、登录与退出登录场景。

## 7. 风险提示

- 币币、币合约页面漏传 `assetType=0` 会混入 RWA（行情列表、榜单、自选、搜索都会受影响）。
- RWA 合约 `assetType` 值由 `'rwa'` 改为 `'1'`，漏改字面量会导致该请求仍传 `'rwa'`，需全局检索核对。
- 币合约与 RWA 合约行情共用缓存键时，需确认缓存仍按市场隔离。
- 币合约 WebSocket 不含 RWA 推送的结论来自代码和注释，未做联网实测。
- 现货与合约的 `assetType` 类型不同（现货整数、合约字符串），按各自现有类型传，不统一。
