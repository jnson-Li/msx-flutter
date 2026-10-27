# RWA 私有 WS 协议对齐说明

更新日期：2026 年 10 月 24 日。

## 背景与范围

RWA 合约页面此前与普通合约共用私有连接，并将登录 Token 直接放入订阅报文的 listenKey 字段。Web 的 RWA 页面则先请求专属 listenKey，再按 `事件@listenKey` 订阅。两种实现不能视为等价。

本次按 test Web 当前静态实现对齐 App 的 RWA 私有订阅。适用入口包括使用 `MSXFuturesUserRepository` 的 RWA 交易页、K 线及历史页面。普通合约与模拟盘的订阅格式保持原样。

## 修改前后对比

| 项目 | 修改前 | 修改后 |
|---|---|---|
| 私有连接 | 与普通合约共用 | RWA 独立 Manager、连接、监听者及频道缓存 |
| 私有凭据 | 直接使用登录 Token | HTTP 鉴权后取得 RWA 专属 listenKey；登录 Token 仅用于 HTTP 鉴权和本地会话比较 |
| 订阅格式 | params 为普通事件名，另传 listenKey 字段 | params 为 `事件@RWA listenKey`，与 Web 一致 |
| 凭据保存 | 订阅时保存登录 Token | listenKey 仅保存在内存；不同登录会话重建独立连接 |
| 余额和持仓 | 临时方案把共用 WS 当失效信号，再请求 HTTP | 使用独立 RWA 私有消息直接更新，并保留 HTTP 快照恢复 |
| 过期与请求失败 | 没有 RWA 专属更新流程 | 过期退订后重新获取；失败按 2、4、8、16、30 秒退避，后续上限为 30 秒 |
| 连接恢复 | 共用连接恢复订阅 | 重放有效 RWA 主题，并补拉余额、持仓和委托快照 |
| RWA K 线主题 | 带 timezone | 与 Web 一样只带 symbol、interval；本地缓存仍使用当前请求时区 |
| 交易状态消息 | 未处理 rwa_market_state | 收到后按当前币对补拉 session，复用既有时段计算 |

## 私有请求与订阅

登录后获取凭据：

```http
GET /ex/future-u/user/rwa/user/listen-key
```

返回值按 Web 实现作为非空字符串使用。响应为空或结构不符时不订阅，不回退为登录 Token。

订阅示例使用占位符，不代表真实凭据：

```json
{
  "method": "subscribe",
  "params": [
    "order@<RWA listenKey>",
    "trade@<RWA listenKey>",
    "balance@<RWA listenKey>",
    "position@<RWA listenKey>",
    "notify@<RWA listenKey>",
    "entrust@<RWA listenKey>",
    "profit@<RWA listenKey>",
    "track_entrust@<RWA listenKey>",
    "user_profile@<RWA listenKey>"
  ]
}
```

连接地址为当前合约 WS 线路的 `/user?type=USER`。退订使用相同主题，method 改为 `unsubscribe`。公共连接继续使用现有 `/market`，RWA 全量行情仍为 `tickers@rwa`。

## 会话和并发规则

- 未登录不获取私有凭据，不订阅私有主题。
- 同一 Repository、同一会话的在途 key 请求合并；退出、切账号、页面停止订阅及销毁后，旧响应失效。
- 账号或 Token 更新时退订旧 key，重新获取凭据。新会话重建私有连接，防止旧连接消息进入新会话。
- 同一 key 的订阅使用引用计数；停止一个入口不直接取消其他入口仍在使用的频道。
- 收到带 key 后缀的消息时只接收当前有效 key；消息不带后缀时仅从独立 RWA 私有连接接收，且必须已有有效订阅。
- `news` 中的 invalid_listen_key 及 code=2 响应触发凭据更新；环境或合约线路变化也使旧 key 失效。
- 重连重放频道缓存，Repository 不重复增加引用计数。key 建立及连接恢复后补 HTTP 快照。
- HTTP 余额请求早于较新的 WS 余额时，旧 HTTP 结果不能覆盖 WS；持仓沿用现有 HTTP 与 WS 快照合并保护。
- 账号事件监听、退避计时器在 Repository 销毁时释放。独立 Manager 是应用生命周期单例。

## 与可用余额的关系

专属订阅解决账户数据来源问题，避免普通合约的余额或持仓进入 RWA 计算。消息解析时，RWA 持仓缺失 underlyingType 会像 Web 一样补为 U_BASED，已有字段不被无条件覆盖。

这不等于风险数据一定完整。真实 RWA 持仓如果缺少标记价、币对配置或风险档位，原有可用金额计算仍可能返回 0；本次没有删除这一保护，也没有用未知数据放大可下单金额。风险输入就绪诊断保留，用于继续区分账户串写与数据缺失。

划转成功主动刷新、页面返回刷新和下拉刷新仍保留，因此 WS 与 HTTP 都能更新余额。

## 交易状态消息的边界

Web 会直接应用 rwa_market_state 数据。App 本次将该消息作为 session 的刷新信号，按 symbol 或 symbolId 过滤当前币对，再查询现有交易时段接口。请求在途时保留一次补刷新，HTTP 定时恢复逻辑继续保留。

因此，本次对齐了消息接收入口，但 App 的交易状态展示仍以 session 快照为准，可能多一次 HTTP 请求延迟。

## 主要模块

| 文件 | 职责 |
|---|---|
| `lib/msx_apis/msx_k_line/msx_futures_user_repository.dart` | 获取 key、会话校验、退避重试、订阅和释放 |
| `lib/msx_apis/web_socket/futures_web_socket_manager.dart` | 独立私有连接、主题格式、事件过滤、过期通知和消息解析 |
| `lib/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart` | RWA 私有连接路由 |
| `lib/msx_home_futures/msx_futures_page_list.dart` | WS 余额和持仓更新、HTTP 快照恢复、交易状态通知 |
| `lib/msx_apis/msx_k_line/msx_kline_repository.dart` | RWA K 线主题及本地时区缓存适配 |
| `lib/msx_home_futures/msx_widgets/msx_futures_header_market.dart` | 收到交易状态通知后补拉时段信息 |
| `lib/msx_common/msx_request/msx_http_request.dart` | listen-key 请求绕过调试响应采集，避免保存完整订阅凭据 |

## 验证结果与待验证范围

已执行 `fvm dart analyze lib`，无 error；仍有 3985 项 warning/info，分析命令因此返回非零状态。已执行 `git diff --check`。

恢复通知采用 Repository 的可选回调，不扩展 `MSXFuturesUserListener` 的必实现方法，兼容历史委托和 K 线等使用 `implements` 的调用方。首页行情监听器继承 `FuturesListener` 的默认回调，避免新增可选事件导致缺少接口实现。

本次没有运行单元测试、模拟器或登录后的真实 WS 联调，不将静态实现对齐表述为服务端订阅已验证成功。仍需验证：

1. 未登录进入 RWA，不产生私有请求；登录后建立专属订阅。
2. 普通合约与 RWA 同时保留时，余额、订单和持仓各自更新。
3. 划转后返回 RWA，可用余额自动变化且不被普通账户消息覆盖。
4. 退出、切账号、Token 更新和环境切换后，旧凭据及旧数据不再生效。
5. key 失效、HTTP 超时、WS 断线重连、前后台切换后能恢复订阅及快照。
6. RWA K 线持续更新，普通合约 K 线仍使用原时区协议。
7. 休市或开市状态变化能更新标签，时段接口异常时沿用原有错误处理。

Web 对照页面：[test RWA AAPL 合约](https://test.msxzcun.click/en/rwa/futures/aapl_usdt)。
