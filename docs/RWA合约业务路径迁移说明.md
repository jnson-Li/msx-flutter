# RWA 合约业务路径迁移说明

日期：2026-10-19。依据：本次用户确认的规则，RWA 路径段放在业务段之后。

## 背景与范围

原实现把 `future-u/rwa` 同时当成网关前缀和市场身份，导致开户、余额以及部分持仓、委托、收藏、市场配置请求仍生成旧路径。本次统一迁移这类请求，并同步页面跳转和内存缓存的市场标识。

## 修改前后

| 类型 | 修改前 | 修改后 |
|---|---|---|
| 开户状态 | `/ex/future-u/rwa/user/account/info` | `/ex/future-u/user/rwa/account/info` |
| 开户地区校验与开户 | `/ex/future-u/rwa/user/account/{region,open}` | `/ex/future-u/user/rwa/account/{region,open}` |
| 余额 | `/ex/future-u/rwa/user/balance/list` | `/ex/future-u/user/rwa/balance/list` |
| 收藏 | `/ex/future-u/rwa/user/user/collection/*` | `/ex/future-u/user/rwa/user/collection/*` |
| K 线仓库的持仓查询 | `/ex/future-u/rwa/trade/position/list` | `/ex/future-u/trade/rwa/position/list` |
| 独立市场配置入口 | `/ex/future-u/rwa/market/public/symbol/list` | `/ex/future-u/market/rwa/public/symbol/list` |
| 交易主仓库的下单 | `/ex/future-u/trade/rwa/order/create` | 保持该正确路径，通过统一生成函数取得 |

相同规则应用于旧路由下的协议、手续费、通知、历史记录及 `ct` 业务封装。路径后缀、HTTP 方法与请求参数保持原实现。

用户可感知的目标是开户检查、交易查询等进入正确的 RWA 路由。是否成功开通或提交订单仍由服务端响应决定，本次没有连接真实账户执行开户或下单。

## 市场身份与边界

- `futuresTypeApi()` 对 RWA 返回 `future-u`，只表达网关。
- `futuresMarketKey()` 对 RWA 返回 `rwa-futures`，用于内部事件、配置查找和行情缓存；普通合约及模拟盘的标识保持原值。
- `futuresApiPath(business)` 和字符串调用方使用的辅助函数统一生成业务路径，例如 `user` → `/ex/future-u/user/rwa`。
- 已明确共用 U 本位公共行情接口并以 `assetType=rwa` 区分的数据源保持当前方式，包括交易页已有的公共行情封装与新版行情列表。现有休市 session 专用路径保持当前方式。
- 新版 RWA 收藏中明确使用共用路径的实现保持当前方式。本次只迁移旧前缀生成链路，不把所有公共请求强制改成独立路由。
- 普通 U、币本位和模拟盘的请求路径不改变；登录和会话失效校验继续执行。

## 主要实现

- `msx_k_line_market_type_enum.dart`：分离网关、市场身份与业务路径。
- `msx_futures_account_repository.dart`、`msx_futures_home_repositiory.dart`、`msx_futures_k_line_repository.dart`：开户、用户数据及交易请求路径。
- `msx_futures_favorites_repository.dart`、`msx_futures_market_data_repository.dart`、`msx_futures_quota_repo.dart`、`msx_futures_information_repository.dart`：其余旧路径生成入口。
- 交易 Tab、行情控制器、K 线信息入口和 `msx_global_var.dart`：使用独立市场身份进行跳转和缓存查找。

## 验证

使用项目锁定的 Flutter 3.38.10 执行：

```bash
fvm flutter test --reporter expanded \
  test/msx_futures/msx_rwa_api_paths_test.dart \
  test/msx_futures/msx_rwa_account_open_test.dart \
  test/msx_futures/msx_rwa_market_isolation_test.dart \
  test/msx_futures/msx_rwa_futures_model_test.dart \
  test/msx_k_line/msx_rwa_futures_detail_test.dart \
  test/msx_k_line/msx_rwa_futures_trade_jump_test.dart \
  test/msx_futures/msx_trade_account_visibility_test.dart \
  test/msx_futures/msx_rwa_page_refresh_policy_test.dart
```

结果：58 项测试全部通过。覆盖新路径、普通/模拟合约路径回归、未登录与登录、登录后刷新、退出/换账号旧响应、异常响应、导航与行情缓存隔离。网络请求使用注入传输，缓存测试使用模拟网络事件和内存时区，未依赖真实后端和原生存储。

新增测试已执行 `fvm dart format`。对涉及的 Dart 文件执行 `fvm dart analyze`：无 error；所分析文件中仍有 46 项现有 warning/info。最终新增测试单独分析无告警。`git diff --check` 通过。

尚未验证：真实服务端对迁移后接口的响应契约，以及模拟器上真实账号的开户、下单流程。单测通过仅确认客户端路径生成和相关状态隔离。
