# 行情 Tab 币对列表 WS 订阅排查对比

## 1. 排查目标

确认线上 Web 页面

```text
https://dev.msxzcun.click/en/trade/btc_usdt
```

侧边栏币对列表的实时行情订阅，与 Flutter 行情 Tab 的 WS 订阅在以下方面是否一致：

- WS 地址和连接环境；
- 订阅事件名称；
- 币对 symbol 格式；
- 单币对订阅还是批量行情订阅；
- 行情消息结构和推送频率；
- 消息写入缓存后的列表匹配和 UI 刷新。

此前排查时，开发环境无法解析旧域名 `demo.msxzcun.click`，因此未读取到 Web 的真实 WS Frame；本文入口已更新为 `dev.msxzcun.click`，尚未重新抓包验证。线上部分必须通过浏览器 DevTools Network → WS 抓包确认，不能只根据页面截图推断订阅频道。

## 2. Flutter 本地链路

### 2.1 页面启动订阅

合约行情页面通过页面 Controller 启动全市场 ticker 订阅：

```text
MSXFutureQuotaPageController.requestWsFollow(true)
  → MSXFuturesTickersRepo.startTickerFollow()
  → FuturesWsManager.addChannel(FuturesTopic(FuturesEvent.tickers))
  → FuturesWsManager.addListener(this)
```

重点文件：

- [msx_future_quota_page_controller.dart](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart)
- [msx_tickers_repo.dart](../lib/msx_quota/msx_repository/msx_tickers_repo.dart)
- [futures_web_socket_manager.dart](../lib/msx_apis/web_socket/futures_web_socket_manager.dart)

关键位置：

| 位置 | 作用 |
| --- | --- |
| `msx_future_quota_page_controller.dart:209` | 串行切换 WS 订阅状态 |
| `msx_future_quota_page_controller.dart:217` | 启动 `startTickerFollow` |
| `msx_tickers_repo.dart:55` | 添加 `FuturesEvent.tickers` 频道 |
| `futures_web_socket_manager.dart:480` | 分发批量 tickers 事件 |
| `futures_web_socket_manager.dart:548` | 解析批量 ticker 数据 |

### 2.2 行情写入共享 Map

收到批量 ticker 后，本地进入：

```text
didReceiveFuturesTickersData
  → newData[symbol] = ticker
  → tickersDataMapShared.assignAll(merged)
```

对应位置：

- [msx_future_quota_page_controller.dart:233](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:233)
- [msx_future_quota_page_controller.dart:243](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:243)
- [msx_future_quota_page_controller.dart:274](../lib/msx_market/msx_module/msx_future/msx_controller/msx_future_quota_page_controller.dart:274)

当前合约代码直接使用服务端返回的 symbol 作为 Map key：

```dart
newData[ticker.symbol!] = ticker;
```

### 2.3 列表读取和 UI 更新

每个行情列表 Controller 根据当前列表的币对集合监听共享 Map：

```text
startWatchingSymbols
  → watchedSymbols
  → shared.tickersDataMapShared[symbol]
  → dealWsTickersDatas
  → sortFuturesQuotaList
  → triggerQuotaListUpdate
```

对应位置：

- [msx_future_quote_list_controller_ui.dart:183](../lib/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_ui.dart:183)
- [msx_future_quote_list_controller_ui.dart:231](../lib/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_ui.dart:231)
- [msx_future_quote_list_controller_api.dart:300](../lib/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_api.dart:300)
- [msx_future_quote_list_controller_api.dart:326](../lib/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_api.dart:326)
- [msx_future_quote_list_controller_api.dart:349](../lib/msx_market/msx_module/msx_future/msx_controller/msx_list_extension/msx_future_quote_list_controller_api.dart:349)

## 3. 当前最高风险点：symbol key 不一致

合约行情入库和列表读取都使用字符串作为 Map key，但当前没有统一 symbol 格式。

可能出现以下情况：

```text
WS 推送：BTCUSDT
接口列表：btc_usdt
共享 Map：{BTCUSDT: ticker}
列表读取：shared['btc_usdt'] == null
```

最终表现为：

```text
WS 有消息
共享 Map 有数据
列表匹配数量为 0/N
币对价格和涨跌幅不刷新
```

现货行情代码已经对 symbol 做过统一处理：

```dart
ticker.symbol!.replaceAll('-', '_').toLowerCase()
```

合约行情对应位置目前没有同样的归一化，这是本地代码中最需要优先确认的差异。

建议统一使用同一个方法处理所有入口，例如：

```text
去除 - 和 _ 的差异，或统一保留下划线；
统一转换为小写；
列表 key、WS 入库 key、行情更新 key 使用同一规则。
```

具体采用哪一种格式，需要以线上 Web 的订阅报文和服务端返回格式为准。

## 4. 线上 Web 抓包步骤

在 Chrome 中打开交易页面：

```text
https://dev.msxzcun.click/en/trade/btc_usdt
```

然后：

1. 打开 DevTools；
2. 进入 **Network**；
3. 筛选 **WS**；
4. 刷新页面；
5. 找到行情 WebSocket 连接；
6. 打开 **Messages/Frames**；
7. 记录连接建立后的第一批发送报文和持续接收报文。

需要保存以下字段：

| 字段 | 需要确认的内容 |
| --- | --- |
| WS URL | host、路径、是否 demo 环境 |
| subscribe method | `subscribe`、`SUBSCRIBE` 或其他协议 |
| channel/event | `ticker`、`tickers`、`miniTicker` 等 |
| symbol | `BTCUSDT`、`btc_usdt`、`BTC_USDT` 等 |
| product | spot、future-u、future-c 或其他标识 |
| message shape | 单对象、数组或 `data` 包装对象 |
| update interval | 推送间隔和是否只在价格变化时推送 |
| ack/error | 服务端是否返回订阅成功或错误 |

## 5. Web 与 Flutter 对照表

抓到 Web 报文后，按以下表格填写：

| 对比项 | Web 实际值 | Flutter 当前值 | 结论 |
| --- | --- | --- | --- |
| 订阅频道 | 待抓包 | `FuturesEvent.tickers` | 需确认是否同一频道 |
| 订阅粒度 | 待抓包 | 全市场批量 | 需确认是否为批量流 |
| symbol 格式 | 待抓包 | 直接使用 WS 返回值 | 高风险 |
| 列表 symbol | 待抓包 | API 配置原值 | 需要和 Map key 一致 |
| 消息数据 | 待抓包 | `List<MSXFuturesTicker>` | 需确认字段映射 |
| 数据缓存 | 待抓包 | `RxMap<String, MSXTickerModel>` | 需确认 key 归一化 |
| UI 刷新 | 待抓包 | GetX `update` | 受 active/scroll 状态影响 |

## 6. 推荐断点顺序

不要先在每一行币对 Widget 的 `build` 中打断点，优先按数据链路设置：

1. `msx_future_quota_page_controller.dart:217`  
   确认是否调用订阅。
2. `msx_tickers_repo.dart:55`  
   确认频道是否加入。
3. `futures_web_socket_manager.dart:480`  
   确认是否收到 `tickers` 事件。
4. `msx_future_quota_page_controller.dart:248`  
   记录 `ticker.symbol` 的真实格式。
5. `msx_future_quota_page_controller.dart:274`  
   查看共享 Map 的 keys。
6. `msx_future_quote_list_controller_ui.dart:233`  
   对比 `watchedSymbols` 和共享 Map keys。
7. `msx_future_quote_list_controller_api.dart:326`  
   确认行情转换是否返回数据。
8. `msx_future_quote_list_controller_api.dart:349`  
   确认是否触发列表 UI 更新。

## 7. 诊断结果判定

| 现象 | 结论方向 |
| --- | --- |
| 没有进入 `requestWsFollow(true)` | 页面生命周期或 Tab 切换没有启动 WS |
| 进入启动逻辑，但没有 `FuturesEvent.tickers` | 频道添加、WS 连接或订阅状态异常 |
| 收到 WS 消息，但 `data` 为空 | 服务端频道或产品类型不正确 |
| Map 有数据，但匹配为 `0/N` | symbol 格式不一致，优先修复 key 归一化 |
| 匹配有数据，但没有进入 `dealWsTickersDatas` | Worker、active 状态或滚动状态拦截 |
| 转换后为空 | ticker 字段映射或 symbol 匹配逻辑异常 |
| 已执行 `triggerQuotaListUpdate`，界面不变 | GetX 更新 ID、Widget Controller 或列表渲染问题 |

## 8. 当前结论

Flutter 本地的订阅模型是“合约全市场批量 tickers + 本地按列表 symbol 过滤”。线上 Web 的实际频道和 symbol 格式仍需通过 WS Frame 确认。

在拿到 Web 报文之前，本地最应该先验证的是：

```text
WS ticker.symbol
是否与 watchedSymbols 中的 symbol 完全一致
```

如果不一致，应统一入库和读取时的 symbol 归一化规则；不要只修改列表 UI 或重复创建 WS 订阅。
