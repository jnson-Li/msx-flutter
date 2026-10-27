# 路由文档

本文档主体依据 `routes_config.yaml` 整理；交易 URI 另按运行时路由处理逻辑核对，尤其是 `product=rwa` 的分流行为。

## URI 格式

内部路由统一使用 `msxpro` scheme，格式为：

```text
msxpro://app.com/{页面路径}?{参数名}={参数值}
```

例如，打开现货交易页并指定 BTC/USDT：

```text
msxpro://app.com/trade/spot?market=btc_usdt&side=SELL
```

其中 `msxpro` 是应用 scheme，`app.com` 是内部路由 authority，`/trade/spot` 是页面路径，`market` 和 `side` 是页面参数。交易 URI 的 `product=rwa` 由运行时路由处理器识别，用于切换到 RWA 页面。

## 路由列表

### K线

#### 现货K线页面

- **路由键**: `kline_spot`
- **路径**: `/kline/spot`
- **模块**: `K线`
- **版本**: `3.2.0`
- **添加时间**: `2025-08-05`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/kline/spot?market=btc_usdt&type=spot`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| market | string | 是 | - | 币对（如：btc_usdt） |
| type | string | 否 | - | 类型（spot：现货，margin：杠杆） |

---

#### 合约K线页面

- **路由键**: `kline_futures`
- **路径**: `/kline/futures`
- **模块**: `K线`
- **版本**: `3.2.0`
- **添加时间**: `2025-08-05`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/kline/futures?market=btc_usdt&type=futures-u`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| market | string | 是 | - | 币对（如：btc_usdt） |
| type | string | 否 | - | 类型（futures-u：U本位合约，futures-c：币本位合约，futures-u-delivery：U本位交割合约，futures-c-delivery：币本位交割合约） |

---

### P2P

#### P2P买卖页面

- **路由键**: `quick_buy_p2p_trading`
- **路径**: `/quick-buy/p2p-trading`
- **模块**: `P2P`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/quick-buy/p2p-trading?index=sell`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| index | string | 否 | - | 买卖类型（buy：买，sell：卖） |

---

#### P2P订单页面

- **路由键**: `quick_buy_order`
- **路径**: `/quick-buy/order`
- **模块**: `P2P`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/quick-buy/order`

---

#### P2P订单详情页面

- **路由键**: `p2p_trading_detail`
- **路径**: `/p2p-trading/detail`
- **模块**: `P2P`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/p2p-trading/detail?id=0`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| id | string | 是 | - | 订单ID |

---

### 个人中心

#### 个人中心页面

- **路由键**: `personal_center`
- **路径**: `/personal-center`
- **模块**: `个人中心`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/personal-center`

---

### 交易

交易路由包含四种产品场景，但路径不是四个独立值：现货共用 `/trade/spot`，U 本位合约共用 `/futures/usd-m`；追加 `product=rwa` 时进入对应的 RWA 交易页。省略 `product` 时进入普通币币现货或普通 U 本位合约。

| 交易页面 | URI 示例 | 路由区分 |
|---|---|---|
| 现货 | `msxpro://app.com/trade/spot?market=btc_usdt&side=SELL` | `/trade/spot`，省略 `product` |
| 合约（U 本位） | `msxpro://app.com/futures/usd-m?market=eth_usdt&side=SELL` | `/futures/usd-m`，省略 `product` |
| RWA现货 | `msxpro://app.com/trade/spot?market=aapl_usdt&side=BUY&product=rwa` | `/trade/spot?product=rwa` |
| RWA合约 | `msxpro://app.com/futures/usd-m?market=aapl_usdt&side=BUY&product=rwa` | `/futures/usd-m?product=rwa` |

因此四种场景的完整 URI 可区分，但普通现货/RWA 现货及普通合约/RWA 合约各自共用同一个 path，并非四条独立 path。`/futures` 仍是无币对参数的合约首页入口。

#### 现货交易页面

- **路由键**: `trade_spot`
- **路径**: `/trade/spot`
- **模块**: `交易`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/trade/spot?market=btc_usdt&side=SELL`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| market | string | 是 | - | 币对（如：btc_usdt） |
| side | string | 否 | - | 买入/卖出类型（BUY：买入，SELL：卖出，需大写） |
| product | string | 否 | - | 产品类型；`rwa` 表示 RWA 现货，省略时为普通币币现货 |

#### RWA现货交易页面

- **路由键**: `trade_spot`（与普通现货共用）
- **路径**: `/trade/spot`（通过 `product=rwa` 区分）
- **模块**: `交易`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/trade/spot?market=aapl_usdt&side=BUY&product=rwa`

此路由由普通现货交易 URI 的 `product=rwa` 参数切换到 RWA 现货交易页；它不是独立的 path。

---

#### 合约交易页面

- **路由键**: `futures`
- **路径**: `/futures`
- **模块**: `交易`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/futures`

---

#### 永续合约交易页面

- **路由键**: `futures_usd_m`
- **路径**: `/futures/usd-m`
- **模块**: `交易`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/futures/usd-m?market=eth_usdt&side=SELL`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| market | string | 否 | - | 币对（如：eth_usdt） |
| side | string | 否 | - | 买入/开平仓类型（BUY：开仓，SELL：平仓） |
| product | string | 否 | - | 产品类型；`rwa` 表示 RWA 合约，省略时为普通 U 本位合约 |

#### RWA合约交易页面

- **路由键**: `futures_usd_m`（与普通 U 本位合约共用）
- **路径**: `/futures/usd-m`（通过 `product=rwa` 区分）
- **模块**: `交易`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/futures/usd-m?market=aapl_usdt&side=BUY&product=rwa`

此路由由 U 本位合约交易 URI 的 `product=rwa` 参数切换到 RWA 合约交易页；它不是独立的 path。

---

### 合约信息

#### 合约信息页面

- **路由键**: `futures_info`
- **路径**: `/futures/info`
- **模块**: `合约信息`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/futures/info?symbol=btc_usdt`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| symbol | string | 是 | - | 币对（如：btc_usdt） |

---

### 安全

#### 安全中心页面

- **路由键**: `security_center`
- **路径**: `/security-center`
- **模块**: `安全`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/security-center`

---

### 理财

#### 理财总览页面

- **路由键**: `finance_overview`
- **路径**: `/finance/overview`
- **模块**: `理财`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/finance/overview`

---

#### Launchpool

- **路由键**: `finance_launchpool`
- **路径**: `/finance/launchpool`
- **模块**: `理财`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/finance/launchpool`

---

### 福利

#### 福利中心页面

- **路由键**: `welfare_center`
- **路径**: `/welfare-center`
- **模块**: `福利`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/welfare-center?index=0`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| index | int | 否 | - | 类型（0：待激活，1：待使用，2：已使用，3：已过期） |

---

### 行情

#### 行情-现货

- **路由键**: `market_spot`
- **路径**: `/market/spot`
- **模块**: `行情`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/market/spot?index=ju`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| index | string | 否 | - | 计价区类型（如：JU） |

---

#### 行情-合约

- **路由键**: `market_futures`
- **路径**: `/market/futures`
- **模块**: `行情`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 否
- **示例URL**: `msxpro://app.com/market/futures`

---

### 订单

#### 合约订单记录页面

- **路由键**: `futures_history_record`
- **路径**: `/futures/history-record`
- **模块**: `订单`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/futures/history-record?coinType=2&index=0`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| coinType | int | 否 | - | 类型（1：现货，2：U本位合约，3：交割合约，5：币本位合约，6：币本位交割合约，9：杠杆；默认U本位合约） |
| index | int | 否 | - | 委托类型（0：当前委托，1：历史委托，2：历史仓位，3：资金流水；默认0） |

---

### 账户

#### 账户信息页面

- **路由键**: `user_center_account_info`
- **路径**: `/user_center/account_info`
- **模块**: `账户`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/user_center/account_info`

---

### 资产管理

#### 充值页面

- **路由键**: `deposit`
- **路径**: `/deposit`
- **模块**: `资产管理`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/deposit?currency=usdt`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| currency | string | 是 | - | 充值币种（如：usdt） |

---

#### 提币页面

- **路由键**: `withdraw`
- **路径**: `/withdraw`
- **模块**: `资产管理`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/withdraw`

---

#### 划转页面

- **路由键**: `transfer`
- **路径**: `/transfer`
- **模块**: `资产管理`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/transfer?from=SPOT&to=FUTURES_C&currency=usdt`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| from | string | 是 | - | 转出账户类型（如：SPOT） |
| to | string | 是 | - | 转入账户类型（如：FUTURES_C） |
| currency | string | 是 | - | 币种（如：usdt） |

---

### 资金

#### 资金历史记录页面

- **路由键**: `wallets_funding_records`
- **路径**: `/wallets/funding-records`
- **模块**: `资金`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/wallets/funding-records?index=Withdraw`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| index | string | 否 | - | 类型（Deposit：充值，Withdraw：提现，Transfer：划转，OTCBuy：买币，Trade：交易，Distribute：分发，Launchpad：launchpad；默认充值） |

---

### 跟单

#### 跟单主页

- **路由键**: `futures_copy_trade_main`
- **路径**: `/futures/copy-trade-main`
- **模块**: `跟单`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/futures/copy-trade-main`

---

#### 我的带单主页

- **路由键**: `futures_copy_trade_leader`
- **路径**: `/futures/copy-trade/leader`
- **模块**: `跟单`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/futures/copy-trade/leader?type=FUTURES&accountId=1`

**参数**:

| 参数名 | 类型 | 必填 | 默认值 | 描述 |
|--------|------|------|--------|------|
| type | string | 否 | - | 跟单类型（SPOT：现货跟单，FUTURES：合约跟单，默认合约跟单） |
| accountId | string | 是 | - | 带单员id |

---

### 通知

#### 通知中心页面

- **路由键**: `notifications`
- **路径**: `/notifications`
- **模块**: `通知`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/notifications`

---

### 邀请/返佣

#### 邀请返佣页面

- **路由键**: `referral`
- **路径**: `/referral`
- **模块**: `邀请/返佣`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/referral`

---

#### 合伙人页面

- **路由键**: `invitation_partner`
- **路径**: `/invitation-partner`
- **模块**: `邀请/返佣`
- **版本**: `1.0`
- **添加时间**: `2024-01-01`
- **需要认证**: 是
- **示例URL**: `msxpro://app.com/invitation-partner`

---
