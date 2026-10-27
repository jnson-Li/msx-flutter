# RWA 合约与普通合约接口对比

首次核对：2026 年 10 月 20 日（`51901a6a`）；路径修订：2026 年 10 月 24 日，依据当前 App 与 test Web 静态实现。

普通合约以 U 本位合约为基准。RWA 复用普通合约的大部分客户端实现，但账户、交易和部分服务器偏好设置插入 `/rwa` 路径；地区判断、协议、奖励、自选与杠杆模式等共用接口不插入该段；公共行情主要共享路径并通过交易对或 `assetType=rwa` 区分。WebSocket 共用连接管理器。

## 统计口径

- HTTP 接口按“请求方法 + 完整路径”去重，查询参数、请求体、交易对、分页及状态不同不增加接口数量。GET 与 POST 即使路径相同也算两个接口。
- 每个分类内部去重；跨分类重复接口在全局总数中再次去重。表格每行是一个对比项，不等于两端合计一个 URL。
- 这是客户端依赖与路由对照，不代表进入页面就会请求所有接口，也不代表这些接口已通过后端联调。条件调用和疑似错误路由单列。
- 不包含币本位、模拟盘、预测或交割合约的专有接口，也不将未确认 RWA 调用的通用方法全部算成 RWA 依赖。

## 路径维护口径

下表维护客户端路径对照，不再沿用旧基线的接口数量统计。共用路径不代表共用账户；RWA 的账户、余额、持仓及订单仍使用独立业务接口。

## 1 公共行情与交易配置

此处记录交易页和通用 K 线 Repository 路径。合约信息页与独立配置解析入口还有另一组 RWA 路径，见下一分类。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 交易对配置 | `/ex/future-u/market/public/symbol/list` | `/ex/future-u/market/public/symbol/list` | RWA 行情数据源追加 assetType=rwa；通用行情方法不一定追加该参数 |
| GET | 行情板块 | `/ex/future-u/market/public/plate/v2/list` | `/ex/future-u/market/public/plate/v2/list` | RWA 行情数据源追加 assetType=rwa；通用行情方法不一定追加该参数 |
| GET | 全部 24 小时行情 | `/ex/future-u/market/public/q/tickers` | `/ex/future-u/market/public/q/tickers` | RWA 行情数据源追加 assetType=rwa；通用行情方法不一定追加该参数 |
| GET | 合约币种详情 | `/ex/future-u/market/public/symbol/coin/detail` | `/ex/future-u/market/public/symbol/coin/detail` | RWA 行情数据源追加 assetType=rwa；通用行情方法不一定追加该参数 |
| GET | 单交易对行情 | `/ex/future-u/market/public/q/ticker` | `/ex/future-u/market/public/q/ticker` | 同路径，按 symbol 等参数区分 |
| GET | 盘口深度 | `/ex/future-u/market/public/q/depth` | `/ex/future-u/market/public/q/depth` | 同路径，按 symbol 等参数区分 |
| GET | K 线 | `/ex/future-u/market/public/q/kline` | `/ex/future-u/market/public/q/kline` | 同路径，按 symbol 等参数区分 |
| GET | 最新成交 | `/ex/future-u/market/public/q/deal` | `/ex/future-u/market/public/q/deal` | 同路径，按 symbol 等参数区分 |
| GET | 单交易对指数价格 | `/ex/future-u/market/public/q/symbol-index-price` | `/ex/future-u/market/public/q/symbol-index-price` | 同路径，按 symbol 等参数区分 |
| GET | 全部指数价格 | `/ex/future-u/market/public/q/index-price` | `/ex/future-u/market/public/q/index-price` | 同路径，按 symbol 等参数区分 |
| GET | 单交易对标记价格 | `/ex/future-u/market/public/q/symbol-mark-price` | `/ex/future-u/market/public/q/symbol-mark-price` | 同路径，按 symbol 等参数区分 |
| GET | 标记价格 | `/ex/future-u/market/public/q/mark-price` | `/ex/future-u/market/public/q/mark-price` | 同路径，按 symbol 等参数区分 |
| GET | 资金费率 | `/ex/future-u/market/public/q/funding-rate` | `/ex/future-u/market/public/q/funding-rate` | 同路径，按 symbol 等参数区分 |
| GET | 单交易对杠杆档位 | `/ex/future-u/market/public/leverage/bracket/detail` | `/ex/future-u/market/public/leverage/bracket/detail` | 同路径，按 symbol 等参数区分 |
| GET | 全部杠杆档位 | `/ex/future-u/market/public/leverage/bracket/list` | `/ex/future-u/market/public/leverage/bracket/list` | 同路径，按 symbol 等参数区分 |
| GET | 合约币种 | `/ex/future-u/market/public/symbol/coins` | `/ex/future-u/market/public/symbol/coins` | 同路径，按 symbol 等参数区分 |
| GET | 通用 K 线板块 | `/ex/future-u/market/public/plate/list` | `/ex/future-u/market/public/plate/list` | 同路径，按 symbol 等参数区分 |
| GET | 资金费率记录 | `/ex/future-u/market/public/q/funding-rate-record` | `/ex/future-u/market/public/q/funding-rate-record` | 同路径，按 symbol 等参数区分 |
| GET | 风险保障基金 | `/ex/future-u/market/public/contract/risk-balance` | `/ex/future-u/market/public/contract/risk-balance` | 同路径，按 symbol 等参数区分 |
| GET | RWA 标的详情 | 本分类无对应调用 | `/ex/future-u/market/public/symbol/detail` | 公司等扩展信息 |
| GET | RWA 交易时段 | 本分类无对应调用 | `/ex/future-u/market/public/rwa/contract/session` | symbolId 参数 |

## 2 合约信息与配置解析入口

独立配置及合约信息页已统一使用 `/market/public`，不再插入 `/rwa`。symbol/list 另带 isPredict=true、isDelivery=true、assetType=rwa；信息页按 symbol 查询。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 独立配置解析 | `/ex/future-u/market/public/symbol/list` | `/ex/future-u/market/public/symbol/list` | 与公共行情共用路径；按 symbol 或 assetType 区分 |
| GET | 合约信息页费率记录 | `/ex/future-u/market/public/q/funding-rate-record` | `/ex/future-u/market/public/q/funding-rate-record` | 与公共行情共用路径；按 symbol 或 assetType 区分 |
| GET | 合约信息页资金费率 | `/ex/future-u/market/public/q/funding-rate` | `/ex/future-u/market/public/q/funding-rate` | 与公共行情共用路径；按 symbol 或 assetType 区分 |
| GET | 合约信息页保障基金 | `/ex/future-u/market/public/contract/risk-balance` | `/ex/future-u/market/public/contract/risk-balance` | 与公共行情共用路径；按 symbol 或 assetType 区分 |
| GET | 合约信息页指数 K 线 | `/ex/future-u/market/public/q/kline` | `/ex/future-u/market/public/q/kline` | 与公共行情共用路径；按 symbol 或 assetType 区分 |
| GET | 合约信息页风险限额 | `/ex/future-u/market/public/leverage/bracket/detail` | `/ex/future-u/market/public/leverage/bracket/detail` | 与公共行情共用路径；按 symbol 或 assetType 区分 |

## 3 账户与资产

开通接口在不同调用入口的入参不同；钱包侧 RWA 开通入口会明确传 accountType=20。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 开户状态 | `/ex/future-u/user/account/info` | `/ex/future-u/user/rwa/account/info` | RWA 使用独立业务路径 |
| POST | 开通合约 | `/ex/future-u/user/account/open` | `/ex/future-u/user/rwa/account/open` | RWA 使用独立业务路径 |
| GET | 地区检查 | `/ex/future-u/user/account/region` | `/ex/future-u/user/account/region` | 与 Web 一致，共用普通合约路径 |
| GET | 账户余额列表 | `/ex/future-u/user/balance/list` | `/ex/future-u/user/rwa/balance/list` | RWA 使用独立业务路径 |
| GET | 单币余额 | `/ex/future-u/user/balance/detail` | `/ex/future-u/user/rwa/balance/detail` | RWA 使用独立业务路径 |
| GET | 手续费等级 | `/ex/future-u/user/user/step-rate/getUserStepRate` | `/ex/future-u/user/user/step-rate/getUserStepRate` | 与 Web 一致，共用普通合约路径 |
| GET | 账户权限信息 | `/ex/future-u/user/power/info` | `/ex/future-u/user/power/info` | 与 Web 一致，共用普通合约路径 |
| GET | 可用合约卡券 | `/ex/future-u/user/welfare/future-coupon` | `/ex/future-u/user/welfare/future-coupon` | 与 Web 一致，共用普通合约路径 |
| GET | 分享模板 | `/ex/future-u/user/share/template` | `/ex/future-u/user/rwa/share/template` | RWA 使用独立业务路径 |
| GET | 风险提示阅读状态 | `/ex/future-u/user/notice/has-view-notice/INNOVATION_PLATE` | `/ex/future-u/user/notice/has-view-notice/INNOVATION_PLATE` | 与 Web 一致，共用普通合约路径 |
| POST | 记录风险提示阅读 | `/ex/future-u/user/notice/view-notice/INNOVATION_PLATE` | `/ex/future-u/user/notice/view-notice/INNOVATION_PLATE` | 与 Web 一致，共用普通合约路径 |

## 4 下单与持仓管理

全仓逐仓、杠杆倍数的修改请求按普通合约与 RWA 路径分开。order/create 的多个下单场景只统计一次；position/close-all、order/cancel-all 的多个封装方法也只统计一次。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 当前持仓 | `/ex/future-u/trade/position/list` | `/ex/future-u/trade/rwa/position/list` | RWA 使用独立业务路径 |
| GET | 减仓等级 | `/ex/future-u/trade/position/adl` | `/ex/future-u/trade/rwa/position/adl` | RWA 使用独立业务路径 |
| POST | 创建订单，含市价、限价及复用该接口的反向开仓 | `/ex/future-u/trade/order/create` | `/ex/future-u/trade/rwa/order/create` | RWA 使用独立业务路径 |
| POST | 创建计划委托 | `/ex/future-u/trade/entrust/create-plan` | `/ex/future-u/trade/rwa/entrust/create-plan` | RWA 使用独立业务路径 |
| POST | 创建追踪委托 | `/ex/future-u/trade/entrust/create-track` | `/ex/future-u/trade/rwa/entrust/create-track` | RWA 使用独立业务路径 |
| POST | 切换全仓逐仓 | `/ex/future-u/trade/position/change-type` | `/ex/future-u/trade/rwa/position/change-type` | RWA 使用独立业务路径 |
| POST | 调整杠杆 | `/ex/future-u/trade/position/adjust-leverage` | `/ex/future-u/trade/rwa/position/adjust-leverage` | RWA 使用独立业务路径 |
| POST | 调整保证金 | `/ex/future-u/trade/position/margin` | `/ex/future-u/trade/rwa/position/margin` | RWA 使用独立业务路径 |
| GET | 读取杠杆模式 | `/ex/future-u/trade/position/leverage-mode` | `/ex/future-u/trade/position/leverage-mode` | 与 Web 一致，共用杠杆模式设置 |
| POST | 保存杠杆模式 | `/ex/future-u/trade/position/leverage-mode` | `/ex/future-u/trade/position/leverage-mode` | 与 Web 一致，共用杠杆模式设置 |
| POST | 一键平仓 | `/ex/future-u/trade/position/close-all` | `/ex/future-u/trade/rwa/position/close-all` | RWA 使用独立业务路径 |
| GET | 当前委托 | `/ex/future-u/trade/order-entrust/list` | `/ex/future-u/trade/rwa/order-entrust/list` | RWA 使用独立业务路径 |
| GET | 追踪委托列表 | `/ex/future-u/trade/entrust/track-list` | `/ex/future-u/trade/rwa/entrust/track-list` | RWA 使用独立业务路径 |
| GET | 止盈止损列表 | `/ex/future-u/trade/entrust/profit-list` | `/ex/future-u/trade/rwa/entrust/profit-list` | RWA 使用独立业务路径 |
| POST | 创建止盈止损 | `/ex/future-u/trade/entrust/create-profit` | `/ex/future-u/trade/rwa/entrust/create-profit` | RWA 使用独立业务路径 |
| POST | 修改止盈止损 | `/ex/future-u/trade/entrust/update-profit-stop` | `/ex/future-u/trade/rwa/entrust/update-profit-stop` | RWA 使用独立业务路径 |
| POST | 修改订单 | `/ex/future-u/trade/order/update` | `/ex/future-u/trade/rwa/order/update` | RWA 使用独立业务路径 |
| POST | 追价 | `/ex/future-u/trade/order/follow-up` | `/ex/future-u/trade/rwa/order/follow-up` | RWA 使用独立业务路径 |
| GET | 订单可释放保证金 | `/ex/future-u/trade/order/release-margin` | `/ex/future-u/trade/rwa/order/release-margin` | RWA 使用独立业务路径 |
| POST | 撤销订单 | `/ex/future-u/trade/order/cancel` | `/ex/future-u/trade/rwa/order/cancel` | RWA 使用独立业务路径 |
| POST | 撤销指定委托 | `/ex/future-u/trade/order-entrust/cancel` | `/ex/future-u/trade/rwa/order-entrust/cancel` | RWA 使用独立业务路径 |
| POST | 批量撤单 | `/ex/future-u/trade/order/cancel-all` | `/ex/future-u/trade/rwa/order/cancel-all` | RWA 使用独立业务路径 |
| POST | 撤销全部计划委托 | `/ex/future-u/trade/entrust/cancel-all-plan` | `/ex/future-u/trade/rwa/entrust/cancel-all-plan` | RWA 使用独立业务路径 |
| POST | 撤销追踪委托 | `/ex/future-u/trade/entrust/cancel-track` | `/ex/future-u/trade/rwa/entrust/cancel-track` | RWA 使用独立业务路径 |
| POST | 撤销全部追踪委托 | `/ex/future-u/trade/entrust/cancel-all-track` | `/ex/future-u/trade/rwa/entrust/cancel-all-track` | RWA 使用独立业务路径 |
| POST | 撤销止盈止损 | `/ex/future-u/trade/entrust/cancel-profit-stop` | `/ex/future-u/trade/rwa/entrust/cancel-profit-stop` | RWA 使用独立业务路径 |
| POST | 撤销全部止盈止损 | `/ex/future-u/trade/entrust/cancel-all-profit-stop` | `/ex/future-u/trade/rwa/entrust/cancel-all-profit-stop` | RWA 使用独立业务路径 |
| POST | 批量撤销止盈止损 | `/ex/future-u/trade/entrust/batch/cancel-profit-stop` | `/ex/future-u/trade/rwa/entrust/batch/cancel-profit-stop` | RWA 使用独立业务路径 |

## 5 历史记录与账单

order-entrust/list、entrust/profit-list 也用于当前委托，靠状态参数区分，因此与上一分类重叠 2 个接口；全局去重时不重复累加。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 历史持仓 | `/ex/future-u/trade/position/list-history` | `/ex/future-u/trade/rwa/position/list-history` | RWA 使用独立业务路径 |
| GET | 持仓账单 | `/ex/future-u/trade/position/position-bill-list` | `/ex/future-u/trade/rwa/position/position-bill-list` | RWA 使用独立业务路径 |
| GET | 历史委托 | `/ex/future-u/trade/order-entrust/list` | `/ex/future-u/trade/rwa/order-entrust/list` | RWA 使用独立业务路径 |
| GET | 历史订单及强平委托 | `/ex/future-u/trade/order/list-history` | `/ex/future-u/trade/rwa/order/list-history` | RWA 使用独立业务路径 |
| GET | 历史计划委托 | `/ex/future-u/trade/entrust/plan-list-history` | `/ex/future-u/trade/rwa/entrust/plan-list-history` | RWA 使用独立业务路径 |
| GET | 历史追踪委托 | `/ex/future-u/trade/entrust/track-list-history` | `/ex/future-u/trade/rwa/entrust/track-list-history` | RWA 使用独立业务路径 |
| GET | 历史止盈止损 | `/ex/future-u/trade/entrust/profit-list` | `/ex/future-u/trade/rwa/entrust/profit-list` | RWA 使用独立业务路径 |
| GET | 成交明细 | `/ex/future-u/trade/order/trade-list` | `/ex/future-u/trade/rwa/order/trade-list` | RWA 使用独立业务路径 |
| GET | 资金流水 | `/ex/future-u/user/balance/bills` | `/ex/future-u/user/rwa/balance/bills` | RWA 使用独立业务路径 |
| GET | 自动减仓历史 | `/ex/future-u/user/auto-deleverage/history` | `/ex/future-u/user/rwa/auto-deleverage/history` | RWA 使用独立业务路径 |
| GET | 接管历史 | `/ex/future-u/user/taker-over/list` | `/ex/future-u/user/rwa/taker-over/list` | RWA 使用独立业务路径 |

## 6 偏好设置与通知

下单布局、迷你 K 线、部分确认开关属于本地设置，不计入 HTTP 接口数量。共享 MMKV key 不代表服务器设置接口也共享。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 读取价格保护 | `/ex/future-u/user/user/setting/price-protection` | `/ex/future-u/user/rwa/user/setting/price-protection` | RWA 使用独立业务路径 |
| POST | 设置价格保护 | `/ex/future-u/user/user/setting/price-protection` | `/ex/future-u/user/rwa/user/setting/price-protection` | RWA 使用独立业务路径 |
| GET | 读取资金费率推送 | `/ex/future-u/user/user/setting/notify/funding-rate-clearing` | `/ex/future-u/user/rwa/user/setting/notify/funding-rate-clearing` | RWA 使用独立业务路径 |
| POST | 设置资金费率推送 | `/ex/future-u/user/user/setting/notify/funding-rate-clearing` | `/ex/future-u/user/rwa/user/setting/notify/funding-rate-clearing` | RWA 使用独立业务路径 |
| GET | 读取成交通知 | `/ex/future-u/user/user/setting/notify/order-execution` | `/ex/future-u/user/rwa/user/setting/notify/order-execution` | RWA 使用独立业务路径 |
| POST | 设置成交通知 | `/ex/future-u/user/user/setting/notify/order-execution` | `/ex/future-u/user/rwa/user/setting/notify/order-execution` | RWA 使用独立业务路径 |
| GET | 读取止盈止损触发推送 | `/ex/future-u/user/user/setting/notify/profit-trigger` | `/ex/future-u/user/rwa/user/setting/notify/profit-trigger` | RWA 使用独立业务路径 |
| POST | 设置止盈止损触发推送 | `/ex/future-u/user/user/setting/notify/profit-trigger/update` | `/ex/future-u/user/rwa/user/setting/notify/profit-trigger/update` | RWA 使用独立业务路径 |

## 7 自选与收藏

行情、K 线、交易页及通用旧版入口均使用共用收藏路径；列表、整表更新通过 assetType=rwa 区分，不使用 /user/rwa 前缀。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 读取收藏 | `/ex/future-u/user/user/collection/list` | `/ex/future-u/user/user/collection/list` | RWA 追加 assetType=rwa |
| POST | 添加收藏 | `/ex/future-u/user/user/collection/add` | `/ex/future-u/user/user/collection/add` | symbol 参数 |
| POST | 取消收藏 | `/ex/future-u/user/user/collection/cancel` | `/ex/future-u/user/user/collection/cancel` | symbol 参数 |
| POST | 整表保存及排序 | `/ex/future-u/user/user/collection/update` | `/ex/future-u/user/user/collection/update` | RWA 追加 assetType=rwa |

## 8 跨模块共用辅助接口

此分类包含前述对比范围内可定位的直接辅助依赖；全 App 初始化、广告、客服、登录、风控和钱包底层链路不作为合约专属接口穷举。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 手续费抵扣信息 | `/ex/spot/account/trade-deduction/fee` | `/ex/spot/account/trade-deduction/fee` | 交易面板复用现货手续费抵扣接口 |
| POST | 资金划转 | `/ex/spot/fund/balance/transfer` | `/ex/spot/fund/balance/transfer` | 账户类型区分 FUTURES_U 与 FUTURES_RWA_U |
| GET | 市场提示配置 | `/ex/app/public/market-tips-config` | `/ex/app/public/market-tips-config` | 按模块参数获取 |
| GET | 维护提示 | `/ex/app/public/maintain-tips-config` | `/ex/app/public/maintain-tips-config` | 按 module 参数获取 |
| GET | 币种与 Logo 配置 | `/ex/spot/balance/public/currencies` | `/ex/spot/balance/public/currencies` | RWA 行情 Logo 获取传 assetType=all 对应的枚举值 |

## 9 条件依赖与疑似错误路由

此分类不表示 RWA 应当依赖这些接口，表示当前实现存在对应条件调用或错误路由风险。

| 方法 | 用途 | 普通合约路径 | RWA 合约路径 | 差异与条件 |
|---|---|---|---|---|
| GET | 带单订单分页 | `/ex/future-u/copytrading/leader/leader-order-page` | `/ex/future-u/copytrading/leader/leader-order-page` | 保留的条件代码；当前交易页已停用带单身份查询并清空身份，不通过该查询开启带单入口 |
| GET | 卡券余额 | `/ex/future-u/user/welfare/coupon` | `/ex/future-b/user/welfare/coupon` | 当前卡券组件以 uType / 其他 二分，RWA 落入 future-b 分支，属于待确认问题 |

## 10 WebSocket 连接与订阅数量

**连接地址类型 2 类：公共行情、用户私有数据。普通合约与 RWA 共用管理器，不额外增加一组 RWA 专用连接。**

| 连接类型 | 普通合约 | RWA 合约 |
|---|---|---|
| 公共行情 | `{futureWs}/market` | 共用 |
| 用户数据 | `{futureWs}/user`，原有 Token 订阅 | 独立连接 `{futureWs}/user?type=USER`，先获取 RWA listenKey |

除下列行情主题外，还接收 rwa_market_state 作为交易时段刷新信号。主题不是 HTTP 接口；动态 symbol、周期和凭据不同不表示新增一种接口。

| 公共主题类型 | 普通合约 | RWA 合约 |
|---|---|---|
| 全市场行情 | `tickers` | `tickers@rwa` |
| 单标的行情 | `ticker@symbol` | 相同模板 |
| 成交 | `trade@symbol` | 相同模板 |
| 深度 | `depth@symbol,levels` | 相同模板 |
| 深度增量 | `depth_update@symbol` | 相同模板 |
| K 线 | `kline@symbol,interval,timezone` | `kline@symbol,interval` |
| 指数价格 | `index_price@symbol` | 相同模板 |
| 标记价格 | `mark_price@symbol` | 相同模板 |
| 资金费率 | `fund_rate@symbol` | 相同模板 |

私有事件为：`order`、`trade`、`balance`、`position`、`entrust`、`profit`、`track_entrust`、`notify`、`user_profile`。RWA 先请求 `/ex/future-u/user/rwa/user/listen-key`，以 `事件@listenKey` 订阅，不再将登录 Token 直接作为订阅 key。该凭据接口是本轮补齐的依赖，详见 [RWA 私有 WS 协议对齐说明](RWA私有WS协议对齐说明.md)。

## 11 待确认事项与边界

1. **公共行情共用路径**：配置、行情和合约信息页使用 `/market/public`。列表类入口按需携带 assetType=rwa，单标的查询保留 symbol。
2. **收藏入口已对齐**：行情、K 线及交易页共用不带 `/rwa` 的收藏接口；RWA 列表与整表保存携带 assetType=rwa，添加和取消仅传 symbol。通用和旧版入口也已同步。
3. **卡券余额路由存在疑点**：RWA 类型可能被二分逻辑映射到币本位接口，需要确认产品是否允许 RWA 展示和使用这类卡券。
4. **当前未启用跟单/带单业务**：合约交易页加载交易对和登录成功时只清理带单身份并恢复默认标签，不再调用 `/ex/future-u/copytrading/leader/apply-status`；带单 Repository 定义保留，不代表业务已启用。
5. **RWA K 线资讯暂无独立新闻接口**：当前资讯实现使用 mock 内容，不统计为 HTTP 接口；底部资讯占位页也不产生资讯请求。
6. **杠杆模式与仓位杠杆不同**：查询/设置 leverage-mode 共用普通路径；全仓逐仓切换和具体仓位杠杆调整仍走 RWA 交易接口。
7. **本地偏好不等于服务器偏好**：下单布局共享缓存配置与通知接口的市场隔离是两套机制。

## 12 代码定位

| 模块 | 文件 |
|---|---|
| 市场类型与路由拼接 | [市场类型枚举](../lib/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart) |
| 合约账户、交易、偏好和历史接口 | [合约主 Repository](../lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart) |
| K 线与行情通用接口 | [K 线 Repository](../lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart) |
| RWA 行情数据源 | [RWA 行情 Repository](../lib/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_quota_repository.dart) |
| RWA 收藏 | [RWA 收藏 Repository](../lib/msx_market/msx_module/msx_rwa_futures/msx_repository/msx_rwa_futures_star_repository.dart) |
| 合约配置解析 | [市场数据 Repository](../lib/msx_apis/msx_config/msx_futures_market_data_repository.dart) |
| 合约信息页 | [合约信息 Repository](../lib/msx_futures/msx_information/msx_api/msx_futures_information_repository.dart) |
| WS 连接与用户订阅 | [WebSocket 管理器](../lib/msx_apis/web_socket/futures_web_socket_manager.dart) |
| 行情订阅方法 | [WebSocket Repository](../lib/msx_apis/msx_futures/msx_futures_home_ws_repository.dart) |
| 卡券余额路由 | [卡券组件](../lib/msx_home_futures/msx_widgets/msx_futures_coupons_tab.dart) |

2026-10-24 修订同时调整了 App 请求路径。已执行涉及文件的 `fvm dart analyze`；无 error，存在既有 warning/info。未运行单元测试，未做登录接口或真机联调；接口可用性、权限及返回结构仍需联调验证。

条件入口也已对齐 Web：预测协议查询/同意、模拟奖励 receive/config 使用普通用户路径；这不代表 RWA 页面会主动请求这些条件接口。
