# RWA合约客户端技术方案

## 一句话概览

RWA合约作为独立产品类型接入客户端：REST API 走 `/ex/future-u/rwa/...` 命名空间，交易页面复用现有 U 本位合约 UI 和业务组件，但使用独立的市场类型、页面状态、行情缓存和交易对配置。这样可以复用成熟交互，同时避免 RWA 与普通合约的数据互相覆盖。

本文描述当前分支实现及已确认的路由约定。已实现的能力与仍需后端确认的接口细节分开说明。

## 产品边界

| 产品 | 客户端类型 | REST API 前缀 | 页面策略 |
|---|---|---|---|
| 普通现货 | `spot` | `/ex/spot/...` | 现货页面 |
| 普通 U 本位合约 | `uType` | `/ex/future-u/...` | 现有 U 本位合约页面 |
| RWA合约 | `rwaFutures` | `/ex/future-u/rwa/...` | 独立页面入口，复用交易组件，隔离状态与请求 |
| RWA现货 | 交易接口尚未接入 | 后端路径待单独确认 | 独立页面入口，保留待开放提示 |

RWA合约在保证金及数量计算语义上属于 U 本位，但在产品、市场配置、持仓状态和 API 路由上是独立产品。客户端应使用 `MSXKlineMarketType.rwaFutures` 表达产品身份，避免用接口路径字符串承担业务类型判断。

## 分层结构与调用关系

```mermaid
flowchart TD
  A["交易入口 / RWA合约页签"] --> B["MSXKlineMarketType.rwaFutures"]
  B --> C["共用合约交易 UI"]
  B --> D["独立 RWA Futures Provider"]
  C --> E["MSXFuturesRepository (type: rwaFutures)"]
  D --> E
  E --> F["/ex/future-u/rwa/... REST API"]
  B --> G["独立 RWA ticker / 标记价缓存"]
  B --> H["K线 Repository 与行情订阅"]
```

| 层 | 当前职责 | 主要位置 |
|---|---|---|
| 产品入口 | 在交易入口和币对选择器中选择 RWA合约类型 | `lib/msx_spot_trade/msx_main_trade_page.dart`、`lib/msx_market/msx_module/msx_future/` |
| 类型路由 | 将 `rwaFutures` 映射到 `future-u/rwa`，并标记为 U 本位语义 | `lib/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart` |
| 交易 UI | 复用下单、持仓、委托、平仓等通用合约组件 | `lib/msx_home_futures/`、`lib/msx_futures/` |
| 业务状态 | 为 RWA合约创建独立 Provider，避免普通 U 本位状态串用 | `lib/msx_futures/msx_core/msx_futures_provider.dart` |
| API Repository | 根据传入的市场类型构造行情、用户和交易路径 | `lib/msx_apis/msx_k_line/msx_futures_k_line_repository.dart`、`lib/msx_apis/msx_futures/msx_futures_home_repositiory.dart` |
| 数据模型 | 共用基础合约模型，保留 RWA 所需的 `instrumentId`、`stockType` 等字段 | `lib/msx_futures/msx_models/` |

## REST API 路由规则

确认的路由格式是：

```text
{{apiBase}}/ex/future-u/rwa/{模块}/{接口后缀}
```

例如：

```text
/ex/future-u/rwa/market/public/plate/list
```

客户端 Repository 通过 `MSXKlineMarketType.rwaFutures.futuresTypeApi()` 取得 `future-u/rwa`，再复用统一的路径构造逻辑。市场、账户和交易接口分别在对应模块下追加路径后缀。

当前已确认的是路由前缀和板块列表示例；完整的 RWA接口清单、每个接口的字段要求及错误码仍以后台 API 协议为准。杠杆步进配置已改为跟随当前产品路由，避免错误调用普通 `future-u`。

## 数据与请求模型

- 页面和多数计算继续使用合约基础模型，避免复制整套交易 UI 和计算逻辑。
- RWA返回或操作所需的 `instrumentId`、`stockType` 等字段保存在合约模型中，并在下单、持仓操作时传递。
- `coType`、`stockType` 的数字值集中由 `MSXStockType`、`MSXStockContractCoType` 转换，调用方不直接散落硬编码数字。
- 当前 RWA下单在独立 URL 外，还会附加 `coType`、`stockType`，有可用 `instrumentId` 时也会携带。后端需确认这些字段是否全部必填，以及它们与 URL 产品类型不一致时的校验规则。
- 页面按产品显示名称使用接口模型字段；RWA默认币对来自 RWA币对列表，空数据时不回退显示 BTC。

## 交易与状态隔离

交易闭环沿用现有合约交互：选择币对 → 读取行情和交易规则 → 提交订单 → 刷新持仓/委托 → 平仓或撤单。关键区别由 `rwaFutures` 类型贯穿 Repository、Provider、币对模型和操作参数，确保操作使用 RWA路由。

RWA合约有独立的 Provider，以及独立的 ticker 和标记价格缓存。交易对选择优先恢复该产品自己的历史选择；没有有效历史选择时选 RWA列表第一项。平仓、撤单和批量操作应依赖当前产品类型，只作用于 RWA合约数据。

## K线与实时行情

- K线 REST 请求使用 `MSXFuturesRepository(type: rwaFutures)`，因此通过 `future-u/rwa` 路由获取历史数据。
- RWA合约有独立的行情缓存 key 和缓存分桶，避免与普通 U 本位同名交易对互相覆盖。
- K线换柱合并逻辑已识别 `rwaFutures`，可复用合约 K线处理流程。
- **待确认项：**当前 RWA合约与普通合约共用标准 Futures WebSocket manager。需后台确认 RWA实时行情是否继续通过同一 WebSocket 地址和 topic 推送、如何区分产品，以及同名 `symbol` 是否可能冲突。如果 RWA WebSocket 也有独立路由或 topic，客户端还需增加独立订阅与缓存键。

## 当前实现状态

**已实现：**RWA合约产品类型和入口、独立 REST 命名空间、独立 Provider、独立币对列表与默认选择、通用合约下单/持仓/委托 UI 复用、RWA下单识别字段、行情缓存隔离、空币对不回退 BTC、RWA U 本位语义判断。

**仍需确认或补齐：**完整后端接口矩阵及字段契约；RWA WebSocket 是否独立；RWA的杠杆配置、保证金模式、止盈止损、历史订单等接口是否都已部署并与普通合约字段一致；`coType`、`stockType`、`instrumentId` 的必需性及校验策略。

**尚未接入：**RWA现货的交易接口、资产和下单流程。已提供独立页面入口并保留待开放提示；交易能力需按独立产品另行设计，不能直接套用本文 RWA合约路由。

## 独立交易页面调整（2026-10-13）

- 修改前：RWA合约经过普通合约的外层页面容器；RWA现货提示直接写在交易 Tab 中。
- 修改后：交易 Tab 分别使用 `MSXRwaFuturesPage` 和 `MSXRwaSpotPage`，并设置稳定的页面 key。合约页直接承载共享交易视图，继续使用 RWA 市场类型，币对选择入口固定打开 RWA 列表；现货页保持本地化的待开放提示，不创建普通现货交易状态。
- 共享交易视图的币对和持仓订阅改为监听当前页面市场，页面销毁时关闭订阅，避免 RWA 页响应普通 U 本位市场的变更。
- RWA合约首次显示沿用初始化请求；切走再返回时重新请求交易对配置，并在取得可用配置后刷新关联交易数据。即使上次失败、币对为空，也会触发返回刷新。重复可见通知不重复请求，已有配置请求进行中时合并到当前加载。
- 主要文件：`lib/msx_rwa/msx_pages/` 管理独立页面入口；`lib/msx_spot_trade/msx_main_trade_page.dart` 管理 Tab 装配；`lib/msx_home_futures/msx_futures_page_list.dart` 提供共享合约交易组件及市场订阅。
- 此次页面拆分未确认真实接口加载或 WebSocket 联调结果，不能据此认定此前的“连接失败”已解决。

## 验证情况

当前定向测试覆盖路由类型、U 本位语义、空交易对不回退 BTC、RWA字段序列化及首个 RWA币对选择，以及独立页面装配、RWA币对选择回调、市场订阅源代码回归检查和现货待开放提示。返回刷新策略覆盖首次显示、重复可见、反复返回和首次显示前隐藏；静态回归检查确认刷新位于空币对判断之前、加载入口保留请求合并。共享交易视图未完整挂载，以隔离原生插件、网络及 WebSocket；订阅及生命周期接线覆盖属于静态回归检查。执行命令：

```bash
fvm flutter test test/msx_futures/msx_rwa_page_refresh_policy_test.dart test/msx_futures/msx_rwa_trade_pages_test.dart test/msx_futures/msx_rwa_futures_model_test.dart
```

结果：15 项测试通过。新增页面、刷新策略及测试文件的 `fvm dart analyze` 无问题；修改的 Dart 文件合并分析仍报告共享交易视图中的 18 项既有 warning/info，没有 analyzer error；`git diff --check` 通过。
