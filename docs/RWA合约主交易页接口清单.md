# RWA合约主交易页接口清单

> 本文保留第一阶段实施前的接口审计结果及行号。当前市场传递、收藏、配置和杠杆适配状态见 [第一阶段实施说明](../docs/RWA合约第一阶段市场隔离实施说明.md)。

更新日期：2026-10-13。

完整的弹窗、子组件、历史记录、交易设置、合约信息和 WebSocket 清单见 [RWA合约完整请求清单](../docs/RWA合约完整请求清单.md)。本文件保留主页面 25 个接口的统计口径。

实际执行分支补充：第17项 `collectionList()` 的主页面直接调用仅在模拟盘分支执行；RWA实盘当前调用普通U本位收藏链路，属于待适配项。因此下面25项是方法清单，不是当前全部已生效的RWA主页面请求。按页面方案见 [RWA合约按页面接口清单与适配方案](../docs/RWA合约按页面接口清单与适配方案.md)。

## 统计范围

RWA 合约主交易页直接调用的专属 REST 接口共 **25 个：22 个 GET 查询、3 个 POST 下单**。按请求方法和路径去重，不按调用次数统计。普通订单和计划委托列表共用路径，通过 `type: ORDER / ENTRUST` 区分，计为一个接口。

本清单不包含 WebSocket、公共接口，以及打开币对抽屉、调整杠杆或保证金弹窗、撤单、平仓、历史订单等子页面或组件后额外调用的接口。因此，25 个不是整个 RWA 合约业务的接口总数。

## 路径生成规则

页面使用 `MSXKlineMarketType.rwaFutures`，`futuresTypeApi()` 将其映射为 `future-u/rwa`。Repository 按市场类型构造请求路径，下面各表的路径后缀均需加上此前缀：

```text
/ex/future-u/rwa
```

例如交易对配置的完整路径为 `/ex/future-u/rwa/market/public/symbol/list`。复用 Repository 实现不代表请求普通 U 本位接口；实际路径由传入的市场类型决定。

## 专属接口清单

除收藏列表外，以下接口方法均定义在 [合约接口 Repository](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart)。表中行号对应当前代码，后续修改可能导致行号变化，可通过方法名定位。

### 行情和配置 10 个

| 序号 | 用途 | 方法名 | GET 路径后缀 | 定义行号 |
|---|---|---|---|---|
| 1 | RWA 交易对配置 | `allSymbolList()` | `/market/public/symbol/list` | 594 |
| 2 | 资金费率 | `symbolFundRate()` | `/market/public/q/funding-rate` | 607 |
| 3 | 当前交易对行情 | `symbolTicker()` | `/market/public/q/ticker` | 632 |
| 4 | 当前交易对指数价格 | `oneIndexPrice()` | `/market/public/q/symbol-index-price` | 650 |
| 5 | 当前交易对标记价格 | `oneMarkPrice()` | `/market/public/q/symbol-mark-price` | 666 |
| 6 | 全部交易对行情 | `allCoinTicker()` | `/market/public/q/tickers` | 614 |
| 7 | 全部指数价格 | `allIndexPrice()` | `/market/public/q/index-price` | 625 |
| 8 | 全部标记价格 | `allMarkPrice()` | `/market/public/q/mark-price` | 657 |
| 9 | 当前交易对杠杆分层 | `symbolLeverBracket()` | `/market/public/leverage/bracket/detail` | 332 |
| 10 | 全部杠杆分层 | `allSymbolLeverList()` | `/market/public/leverage/bracket/list` | 322 |

### 用户和账户 7 个

| 序号 | 用途 | 方法名 | GET 路径后缀 | 定义行号 |
|---|---|---|---|---|
| 11 | 合约账户开通状态 | `isOpenFutures()` | `/user/account/info` | 411 |
| 12 | 用户阶梯费率 | `userStepRate()` | `/user/user/step-rate/getUserStepRate` | 279 |
| 13 | 当前币种余额 | `coinBanlance()` | `/user/balance/detail` | 302 |
| 14 | 全部币种余额 | `allBanlanceList()` | `/user/balance/list` | 289 |
| 15 | 可用体验金券 | `validCoupons()` | `/user/welfare/future-coupon` | 342 |
| 16 | 特邀用户信息 | `getPowInfo()` | `/user/power/info` | 314 |
| 17 | 收藏交易对列表 | `collectionList()` | `/user/user/collection/list` | 184，见下方文件 |

第 17 个接口定义在 [K线与合约基础 Repository](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart:184)。

### 持仓和委托查询 5 个

| 序号 | 用途 | 方法名 | GET 路径后缀 | 定义行号 |
|---|---|---|---|---|
| 18 | 持仓列表 | `allPositionList()` | `/trade/position/list` | 352 |
| 19 | 持仓自动减仓等级 | `getPositionAdl()` | `/trade/position/adl` | 552 |
| 20 | 普通订单和计划委托列表 | `entrustList()` | `/trade/order-entrust/list` | 1146 |
| 21 | 止盈止损委托列表 | `stopProfitLossList()` | `/trade/entrust/profit-list` | 1286 |
| 22 | 跟踪委托列表 | `trackList()` | `/trade/entrust/track-list` | 1167 |

### 下单 3 个

| 序号 | 用途 | 方法名 | POST 路径后缀 | 定义行号 |
|---|---|---|---|---|
| 23 | 限价和市价下单 | `createOrder()` | `/trade/order/create` | 798 |
| 24 | 计划委托下单 | `createPlanOrder()` | `/trade/entrust/create-plan` | 974 |
| 25 | 跟踪委托下单 | `createTrackOrder()` | `/trade/entrust/create-track` | 1050 |

## 页面调用链和代码位置

| 环节 | 职责 | 代码位置 |
|---|---|---|
| RWA 独立页面 | 创建共享交易视图，指定 RWA 市场类型 | [msx_rwa_futures_page.dart](../lib/msx_rwa/msx_pages/msx_rwa_futures_page.dart) |
| 交易 Tab | 装配独立页面并保留页面状态 | [msx_main_trade_page.dart](../lib/msx_spot_trade/msx_main_trade_page.dart:193) |
| 接口前缀映射 | 将 `rwaFutures` 映射为 `future-u/rwa` | [futuresTypeApi](../lib/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart:143) |
| Repository 初始化 | 使用当前页面市场创建接口仓库 | [仓库初始化](../lib/msx_home_futures/msx_futures_page_list.dart:527) |
| 首次加载 | 先请求交易对配置，再加载关联数据 | [_initPageData](../lib/msx_home_futures/msx_futures_page_list.dart:445) |
| 关联数据加载 | 启动行情、账户、持仓及委托等请求 | [_runPhaseBParallelFetches](../lib/msx_home_futures/msx_futures_page_list.dart:457) |
| 返回刷新 | RWA 页再次可见时刷新，空币对也支持重试 | [onLifecycleEvent](../lib/msx_home_futures/msx_futures_page_list.dart:766) |
| RWA 交易对配置请求 | RWA 分支直接调用 `allSymbolList()` | [交易对加载](../lib/msx_home_futures/msx_futures_page_list.dart:1308) |

## 请求触发规则

1. 首次创建交易视图时，`initState()` 调用 `_initPageData()`，先请求 `allSymbolList()`。
2. 取得可用交易对配置后，`_runPhaseBParallelFetches()` 启动关联查询；配置失败或没有可用币对时，不启动该阶段。
3. 用户接口受登录态、账户状态等条件控制；3 个下单接口仅在对应用户操作时执行。
4. 切走再返回 RWA 合约页时重新加载配置；上次失败、币对为空时也会重试。首次可见和重复可见通知不额外发起配置请求；已有配置请求进行中时沿用当前加载。
5. 持仓和委托还可能由轮询、账户变更或下单成功后的刷新触发，因此接口数量不等于一次进入页面的请求次数。

## 未计入的接口

- 公共或普通合约接口：系统时间、维护提示、市场提示、广告、手续费抵扣、返佣资料、跟单计价币配置等。调用 RWA 页面不代表这些接口会自动切换成 RWA 路径。
- 模拟盘奖励接口：`getMockBonusConfig()` 仅在模拟盘条件满足时执行，不属于 RWA 合约页面请求。
- 子组件及弹窗接口：收藏增删、调整杠杆、调整持仓模式、调整保证金、撤单、平仓、止盈止损操作等，需按各自入口另行统计。
- WebSocket：行情及用户数据订阅不属于本 REST 清单。

## 联调说明

此清单描述客户端的路径拼接和调用关系，不代表后台已部署并验证全部 RWA 接口。联调时应确认登录态、交易对配置是否有效及实际触发入口；不要预期每次进入页面都发送全部 25 个请求。
