# WebSocket 订阅协议与风险分析

本文基于当前代码库整理 WebSocket 连接、订阅 Topic、价格行情分发方式以及多业务订阅之间的风险。

## 1. 总体结论

当前工程已经覆盖现货、合约、股票、杠杆、用户私有事件和 P2P 聊天等 WebSocket 能力。

不同市场使用不同的 WebSocket Manager，现货最新价、合约最新价和股票最新价之间通常不会直接冲突。但合约内部多个业务共用 `FuturesWsManager.manager`，并且部分业务使用自定义 `channelKey` 管理批量订阅，因此存在以下风险：

- 一个业务取消订阅后，可能误取消另一个业务仍在使用的频道。
- 同一交易对的最新价可能被多个业务重复订阅或错误去重。
- 不同合约类型使用相同 symbol 时，可能共用错误的本地订阅记录。
- 同一个 Manager 下的 listener 可能收到其他业务订阅的币种数据。

## 2. WebSocket 分层结构

### 2.1 V1 管理链路

主要文件：

- `lib/msx_apis/web_socket/jc_web_socket.dart`
- `lib/msx_apis/web_socket/web_socket_manager.dart`

主要使用方：

- 现货公共行情（`SpotPublicWsManager`，`${spotWssUrl}/public`）
- 现货私有事件（`SpotPrivateWsManager`，`${spotWssUrl}/private`）
- 杠杆私有事件（`SpotMarginWsManager`，`${spotWssUrl}/private`）
- 股票行情（`StockPublicWsManager` / `StockPrivateWsManager`，`${stocksWssUrl}/equity/public`、`/equity/private`）
- P2P/OTC 聊天（`P2pPrivateWsManager`，`${spotWssUrl}/im`）

V1 发送订阅请求的结构为：

```json
{
  "method": "subscribe",
  "params": ["ticker@btc_usdt"],
  "listenKey": "用户登录凭证（可选，公开频道不带）"
}
```

V1 取消订阅：

```json
{
  "method": "unsubscribe",
  "params": ["ticker@btc_usdt"]
}
```

Topic 生成规则与 V2 相同，格式为 `事件名@参数1,参数2,...`，例如 `trade@BTC_USDT`、`kline@BTC_USDT,1h,0`、`depth@BTC_USDT,20`，无参数时直接用事件名（如 `tickers`、`balance`）。

V1 底层为 `dart:io` 原生 `WebSocket`，固定 2 秒重连、10 秒心跳 ping、无离线消息队列（断线期间消息直接丢失）。

#### V1 返回的数据结构

V1 返回消息为一个 JSON 对象，包含 `event`（频道）和 `data`（数据体），与 V2 结构一致：

```json
{
  "event": "trade@BTC_USDT",
  "data": {
    "s": "BTC_USDT",
    "t": 1234567890,
    "p": "50000",
    "q": "1.5",
    "b": true
  }
}
```

现货公开事件带 `event` 作为通道标识，私有事件则直接使用事件名（如 `balance`、`order`）。

V1 使用的核心数据模型：

| 模型类 | 文件 | 用途 |
| --- | --- | --- |
| `MSXSpotTrade` | `lib/msx_k_line/msx_model/msx_spot_model.dart` | 现货/股票逐笔成交 |
| `MSXSpotKline` | 同上 | K 线数据 |
| `MSXSpotDepth` | 同上 | 深度数据（bids/asks） |
| `MSXSpotTicker24h` | 同上 | 现货 24h 行情统计 |
| `MSXSpotBalance` | 同上 | 现货/股票余额变动 |
| `MSXSpotOrderInfo` | 同上 | 订单变动（限价/市价/止盈止损/跟踪委托） |
| `MSXSpotCopyTradeOrder` | 同上 | 跟单订单变动 |
| `MSXEtfNetAsset` | 同上 | ETF 净值 |
| `MSXStocksTicker24h` | `lib/msx_stocks/msx_model/msx_stock_model.dart` | 股票 24h 行情统计 |
| `MSXMarginBalance` | `lib/msx_k_line/msx_model/msx_margin_model.dart` | 杠杆余额/爆仓率 |
| `MSXP2pMessageItem` | `lib/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart` | P2P 聊天消息 |

### 2.2 V2 管理链路

主要文件：

- `lib/msx_apis/web_socket/jc_web_socket_v2.dart`
- `lib/msx_apis/web_socket/web_socket_manager_v2.dart`

主要使用方：

- 合约公共行情
- 合约用户私有事件
- 模拟盘合约行情

V2 增加了：

- 消息离线队列
- 重连退避
- 应用前后台生命周期处理
- 连接状态跟踪
- 订阅引用计数

### 2.3 V1 与 V2 实现对比

| 维度 | V1（JCWebSocket / WebSocketManager） | V2（JCWebSocketV2 / WebSocketManagerV2） |
| --- | --- | --- |
| 底层连接 | `dart:io` 原生 `WebSocket` | `web_socket_client` 库（`web_socket_channel ≥2.4.5`） |
| 重连机制 | 固定 2 秒间隔 | 指数退避（1s→60s，倍数 2.0） |
| 连接状态 | 4 种：init/connecting/connected/connectFailed | 6 种：多 disconnected/Reconnecting |
| 消息队列 | 无（离线消息直接丢失） | 有（默认 50/100 条） |
| 生命周期管理 | `WidgetsBindingObserver` 混入 | 外部 `MSXAppLifecycleManager` 管理 |
| 连接超时 | 8 秒 | 可配置（默认 8 秒） |
| 主动断开 | `leaveServer()` 无法区分主动/被动 | `disconnect()` 设置 disconnected 阻止自动重连 |
| 重订阅时机 | `networkDidChanged` 同步重订阅 | `connectionDidChanged` 延迟 100ms 后重订阅 |
| Listener 接口 | `Listener`（`networkDidChanged`） | `ListenerV2`（`connectionDidChanged` + `onConnectionError`） |
| 显式释放 | 无（靠 GC） | 有 `dispose()` 清理 timer/socket/queue |
| 用户订阅方法 | `addChannel(..., listenKey:)`（小写 subscribe） | 合约用户使用 `addUserChannel` 大写 `SUBSCRIBE` |

使用现状：

- **V1（仍在使用）**：`SpotPublicWsManager`、`SpotPrivateWsManager`、`SpotMarginWsManager`、`StockPublicWsManager`、`StockPrivateWsManager`、`P2pPrivateWsManager`
- **V2（已使用）**：合约模块 `FuturesWsManager`（manager/simManager/userManager/simUserManager 4 个实例）
- **已废弃**：链上模块（`OnChainPublicWsManager` / `OnChainPrivateWsManager` 代码已注释）

## 3. 连接实例和市场隔离

| Manager | 连接类型 | 主要市场/业务 |
| --- | --- | --- |
| `SpotPublicWsManager` | 单例 | 现货公共行情 |
| `SpotPrivateWsManager` | 单例 | 现货用户私有事件 |
| `SpotMarginWsManager` | 单例 | 杠杆资产、风险率 |
| `StockPublicWsManager` | 单例 | 股票公共行情 |
| `StockPrivateWsManager` | 单例 | 股票用户私有事件 |
| `FuturesWsManager.manager` | 单例 | 正式合约公共行情 |
| `FuturesWsManager.simManager` | 单例 | 模拟盘合约公共行情 |
| `FuturesWsManager.userManager` | 单例 | 正式合约用户私有事件 |
| `FuturesWsManager.simUserManager` | 单例 | 模拟盘用户私有事件 |
| `P2pPrivateWsManager` | 单例 | P2P/OTC 聊天 |

链上 WebSocket 的 Topic 定义存在，但对应 Manager 当前主要处于注释状态，暂不视为有效运行中的订阅链路。

## 4. 现货公共订阅协议

代码位置：`lib/msx_apis/web_socket/spot_web_socket_manager.dart`

| 业务类型 | Topic 格式 | 说明 |
| --- | --- | --- |
| 成交 | `trade@symbol` | 单币种逐笔成交 |
| K 线 | `kline@symbol,interval,timezone` | 指定周期 K 线 |
| 深度 | `depth@symbol,levels` | 指定档位深度 |
| 增量深度 | `depth_update@symbol` | 深度增量变化 |
| 单币种最新价 | `ticker@symbol` | 单币种 24h ticker |
| 全部最新价 | `tickers` | 全部现货 ticker |
| ETF 净值 | `netAsset@symbol` | ETF 净值变化 |

典型调用：

```dart
SpotPublicWsManager().addChannel(
  SpotPublicTopic(SpotPublicEvent.ticker, args: [symbol]),
);
```

## 5. 合约公共订阅协议

代码位置：`lib/msx_apis/web_socket/futures_web_socket_manager.dart`

| 业务类型 | Topic 格式 | 说明 |
| --- | --- | --- |
| 成交 | `trade@symbol` | 合约逐笔成交 |
| K 线 | `kline@symbol,interval,timezone` | 合约 K 线 |
| 深度 | `depth@symbol,levels` | 合约有限深度 |
| 增量深度 | `depth_update@symbol` | 合约深度增量 |
| 单币种最新价 | `ticker@symbol` | 合约最新成交价/24h ticker |
| 全部最新价 | `tickers` | 全部合约 ticker |
| 指数价 | `index_price@symbol` | 指数价格 |
| 标记价 | `mark_price@symbol` | 标记价格 |
| 资金费率 | `fund_rate@symbol` | 资金费率 |

典型调用：

```dart
FuturesWsManager.manager.addChannel(
  FuturesTopic(FuturesEvent.ticker, args: [symbol]),
);
```

## 6. 合约用户私有订阅协议

合约用户订阅由 `addUserChannel` 一次性提交多个 Topic：

```json
{
  "method": "SUBSCRIBE",
  "params": [
    "order",
    "trade",
    "balance",
    "position",
    "entrust",
    "profit",
    "track_entrust",
    "notify",
    "user_profile"
  ],
  "listenKey": "用户登录凭证"
}
```

主要事件：

```text
balance
follower_balance
position
trade
order
leader_order
leader_order_summary
follower_order
follower_order_summary
follower_position
entrust
profit
track_entrust
user_profile
notify
```

## 7. 其他订阅类型

### 7.1 现货私有事件

代码位置：`lib/msx_apis/web_socket/spot_web_socket_manager.dart`（`SpotPrivateWsManager`）

事件列表：

```text
balance
trigger
order
trade
lever_balance
leader_order
follower_order
entrust_order
fund_event_contract_out
```

订阅方式：与公共频道一致，通过 `listenKey` 标识用户，示例：

```json
{
  "method": "subscribe",
  "params": ["balance"],
  "listenKey": "用户登录凭证"
}
```

主要数据模型：`MSXSpotBalance`（余额）、`MSXSpotOrderInfo`（订单）、`MSXSpotCopyTradeOrder`（跟单订单），定义于 `lib/msx_k_line/msx_model/msx_spot_model.dart`。

### 7.2 杠杆事件

代码位置：`lib/msx_apis/web_socket/spot_web_socket_manager.dart`（`SpotMarginWsManager`）

事件列表：

```text
lever
lever_balance
```

主要数据模型：`MSXMarginBalance`（杠杆余额/爆仓率），定义于 `lib/msx_k_line/msx_model/msx_margin_model.dart`。

### 7.3 股票公共行情

代码位置：`lib/msx_apis/web_socket/stock_web_socket_manager.dart`

事件列表：

```text
trade@symbol
kline@symbol,interval
depth@symbol,levels
ticker@symbol
tickers
```

股票私有事件与现货相同（`balance`/`trigger`/`order`/`trade`），使用 `StockPrivateWsManager`。

主要数据模型：`MSXStocksTicker24h`，定义于 `lib/msx_stocks/msx_model/msx_stock_model.dart`。

### 7.4 P2P/OTC

代码位置：`lib/msx_apis/web_socket/p2p_chat_socket_manager.dart`（`P2pPrivateWsManager`）

事件列表：

```text
LOGIN
SENDMSG
LOGOUT
```

P2P 聊天协议与行情订阅不同，使用 `addOtcChat` 方法发消息，返回消息带 `businessType: "OTC"` 标识。消息类型：`1` 文本、`2` 图片、`3` 视频。主要数据模型：`MSXP2pMessageItem`，定义于 `lib/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart`。

### 7.5 已废弃：链上 WebSocket

代码位置：`lib/msx_apis/web_socket/on_chain_web_socket_manager.dart`

`OnChainPublicWsManager` / `OnChainPrivateWsManager` 类体已全部注释，仅保留 Event 枚举和 Topic 定义。公开事件枚举（latest/kline/depth/depth_update/ticker/market）与私有事件枚举（balance/trigger/order/trade）仍存在但不参与实际连接。

## 8. 价格订阅业务分布

### 8.1 单币种最新价

主要调用方：

- `MSXSpotTickerRepository`
- `MSXStockTickerRepository`
- `MSXFuturesTickerRepository`
- 首页币种详情服务
- 现货/合约交易页
- K 线页面

对应 Topic：

```text
现货：ticker@symbol
合约：ticker@symbol
股票：ticker@symbol
```

虽然 Topic 字符串可能相同，但由于使用不同 Manager 和不同连接地址，现货、合约、股票之间通常不会互相覆盖。

### 8.2 合约标记价

主要调用方：

- 合约 ticker Repository
- 合约首页行情
- 持仓价格展示
- 网格交易
- 跟单交易
- 止盈止损相关业务

对应 Topic：

```text
mark_price@symbol
```

这些业务共用 `FuturesWsManager.manager`，因此是当前风险最高的价格订阅类型。

### 8.3 合约指数价

对应 Topic：

```text
index_price@symbol
```

主要用于合约价格展示和价格计算。当前一般与 ticker、mark price 同时订阅。

## 9. 订阅引用计数机制

代码位置：

- `lib/msx_apis/web_socket/web_socket_manager.dart`
- `lib/msx_apis/web_socket/web_socket_manager_v2.dart`

当前结构：

```dart
Map<String, List<dynamic>> channelList = {};
```

调用逻辑：

```text
第一次 addChannel  → 引用计数 0 -> 1，发送 subscribe
后续 addChannel    → 引用计数增加，不重复发送
第一次 remove      → 引用计数减少，不发送 unsubscribe
最后一次 remove    → 引用计数 1 -> 0，发送 unsubscribe
```

对于同一个 Manager、同一个 Topic、同一个 channelKey，这种方式可以避免重复订阅。

## 10. 主要冲突风险

### 10.1 自定义 channelKey 导致引用计数失真

不同业务可能使用不同 key 管理相同底层 Topic：

| 业务 | 本地 channelKey | 实际底层 Topic |
| --- | --- | --- |
| 合约首页 | `positions_ticker` | `ticker@symbol` |
| 合约首页 | `positions_mark_price` | `mark_price@symbol` |
| 网格交易 | `grid_ticker` | `ticker@symbol` |
| 网格交易 | `grid_mark_price` | `mark_price@symbol` |
| 跟单交易 | `mark_price@a,mark_price@b` | 多个 `mark_price@symbol` |
| 单币种行情 | `ticker@symbol` | `ticker@symbol` |

本地引用计数彼此独立，但服务端订阅对象可能是同一个。

可能发生：

```text
业务 A 订阅 mark_price@btc_usdt
业务 B 订阅 mark_price@btc_usdt
业务 A 取消订阅
服务端收到 unsubscribe
业务 B 仍在使用，但数据已被服务端取消
```

风险等级：高。

### 10.2 批量订阅与单个订阅无法合并

批量订阅会将参数列表拼接成一个 key，例如：

```text
mark_price@btc_usdt,mark_price@eth_usdt
```

而单个订阅使用：

```text
mark_price@btc_usdt
```

两者底层包含相同的 Topic，但在本地被视为两个独立频道。

风险等级：高。

### 10.3 不同合约类型共用 Manager

以下类型在 `MSXKlineMarketType.wsManager()` 中可能共用 `FuturesWsManager.manager`：

```text
uType
deUType
forceType
cType
deCType
```

如果不同合约类型使用相同 symbol：

```text
uType: ticker@btc_usdt
cType: ticker@btc_usdt
```

当前 channelKey 无法区分两者，可能出现错误去重或错误取消。

风险等级：中高。

### 10.4 Listener 收到其他业务的数据

Manager 的数据分发是广播模式：

```dart
for (var element in listeners) {
  element.didReceiveFuturesTickerData(this, model, symbol);
}
```

当前 Manager 不会根据 listener 的订阅 symbol 做二次过滤。因此同一 Manager 下：

```text
业务 A 订阅 BTC
业务 B 订阅 ETH
```

两个 listener 都可能收到 BTC 和 ETH 的事件，依赖业务层自行过滤。

风险等级：中高。

### 10.5 remove 没有对应 add 时仍可能发送取消

当 `channelList` 中不存在 key 时，`removeChannelParam` 仍可能直接发送 unsubscribe。

如果业务生命周期调用不对称，可能误取消其他业务使用的服务端订阅。

风险等级：中。

## 11. 风险矩阵

| 场景 | 风险等级 | 主要问题 |
| --- | --- | --- |
| 现货 ticker 与合约 ticker | 低 | Manager 和连接隔离 |
| 现货 ticker 与股票 ticker | 低 | Manager 和连接隔离 |
| 合约 ticker 与合约 ticker | 中高 | 共用 Manager、引用计数共享 |
| 合约 ticker 与 mark price | 中 | 事件不同，但可能被同一业务组合管理 |
| 网格与跟单 mark price | 高 | 使用不同自定义 channelKey |
| 首页持仓与交易页 | 高 | 可能使用不同批量/单币种 key |
| U 本位与币本位同名 symbol | 中高 | 共用 `FuturesWsManager.manager` |
| 多 listener 接收全部行情 | 中高 | 缺少统一 symbol 过滤 |

## 12. 建议改造方案

### 12.1 使用统一的原子订阅 key

不要使用：

```text
grid_mark_price
positions_mark_price
symbol
```

建议统一为：

```text
live:uType:mark_price@btc_usdt
live:uType:ticker@btc_usdt
live:cType:mark_price@btc_usdt
```

订阅 key 至少应包含：

- 连接环境
- 市场类型
- 事件类型
- symbol
- 事件参数

### 12.2 批量订阅拆成原子 Topic

不要把下面内容作为一个引用计数单位：

```text
mark_price@btc_usdt,mark_price@eth_usdt
```

应拆成两个原子订阅：

```text
mark_price@btc_usdt
mark_price@eth_usdt
```

这样任意业务取消 BTC 时，不会影响 ETH，也不会影响其他业务对 BTC 的引用。

### 12.3 增加业务 owner

建议记录：

```dart
SubscriptionKey {
  managerType,
  marketType,
  topic,
  ownerId,
}
```

这样可以追踪：

- 哪个业务发起了订阅
- 哪个业务取消了订阅
- 当前还有多少业务在使用
- 是否存在未配对的 remove

### 12.4 分发时增加 symbol 过滤

每个 listener 至少应该维护自己的订阅集合：

```dart
Set<String> subscribedSymbols;
```

或者由统一订阅中心在分发前完成过滤，避免 BTC 数据进入 ETH 页面。

### 12.5 合约类型进入缓存和订阅 key

所有合约行情缓存、订阅和回调都建议使用：

```text
marketType + symbol
```

而不是只使用：

```text
symbol
```

例如：

```text
uType:btc_usdt
cType:btc_usdt
```

## 13. 排查订阅问题的方法

### 13.1 检查订阅是否重复

重点查看：

```dart
channelList
```

关注同一个底层 Topic 是否出现多个自定义 key。

### 13.2 检查取消是否提前发生

搜索：

```text
removeChannel
removeChannels
removeChannelParam
```

确认每个 remove 都有对应的 add，并且生命周期成对出现。

### 13.3 检查业务是否误收数据

在 listener 回调中记录：

```text
manager
marketType
topic
symbol
owner
```

如果页面订阅 BTC 却收到 ETH，优先检查 listener 是否缺少 symbol 过滤。

## 14. 相关代码入口

| 文件 | 作用 |
| --- | --- |
| `lib/msx_apis/web_socket/jc_web_socket.dart` | V1 WebSocket 连接、重连和消息接收 |
| `lib/msx_apis/web_socket/jc_web_socket_v2.dart` | V2 WebSocket 连接、队列和重连 |
| `lib/msx_apis/web_socket/web_socket_manager.dart` | V1 Topic、引用计数和 listener 管理 |
| `lib/msx_apis/web_socket/web_socket_manager_v2.dart` | V2 Topic、引用计数和 listener 管理 |
| `lib/msx_apis/web_socket/spot_web_socket_manager.dart` | 现货、私有和杠杆事件 |
| `lib/msx_apis/web_socket/futures_web_socket_manager.dart` | 合约公共和私有事件 |
| `lib/msx_apis/web_socket/stock_web_socket_manager.dart` | 股票公共和私有事件 |
| `lib/msx_apis/web_socket/p2p_chat_socket_manager.dart` | P2P/OTC 聊天 |
| `lib/msx_apis/web_socket/on_chain_web_socket_manager.dart` | 链上事件（已废弃，代码注释） |
| `lib/msx_apis/msx_k_line/msx_ticker_repository.dart` | 单币种 ticker、标记价、指数价订阅 |
| `lib/msx_apis/msx_futures/msx_futures_home_ws_repository.dart` | 合约首页和持仓行情订阅 |
| `lib/msx_apis/msx_futures/msx_futures_grid_ws_repository.dart` | 网格行情订阅 |
| `lib/msx_spot_trade/msx_repository/msx_copy_trade_ticker_repository.dart` | 跟单最新价和标记价订阅 |
| `lib/msx_k_line/msx_model/msx_spot_model.dart` | V1 现货/股票数据模型（成交、K线、深度、Ticker、余额、订单） |
| `lib/msx_k_line/msx_model/msx_margin_model.dart` | V1 杠杆余额/爆仓率模型 |
| `lib/msx_k_line/msx_model/msx_futures_model.dart` | V2 合约数据模型（成交、K线、深度、Ticker、标记价、订单、持仓、余额） |
| `lib/msx_stocks/msx_model/msx_stock_model.dart` | 股票行情模型 |
| `lib/msx_pay/msx_p2p/msx_model/msx_p2p_model.dart` | P2P 聊天消息模型 |

