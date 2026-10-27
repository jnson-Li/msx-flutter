# RWA合约第一阶段市场隔离实施说明

日期：2026-10-13。状态：客户端第一阶段已实施，尚未进行真实后台、设备及 WebSocket 联调。

## 1. 背景与范围

RWA 已有独立交易入口，但共享组件仍存在通过旧页面祖先取得市场、读取普通 U 本位配置/收藏、共用杠杆模式状态的问题。本次只落实已确认的市场归属和数据隔离，保留已有交易算法及后台契约。

当前保留交易页、盘口和交易表单、信息页、主交易页收藏操作，以及杠杆模式的读取与更新。卡券弹窗补充市场参数；卡券能力及账户规则仍属于第二阶段。

按用户要求，已撤销本阶段对币对抽屉、搜索及搜索历史、合约行情币对列表、K线主页面、全屏/迷你 K线、K线数据 Repository 和预警设置页的修改，共 12 个文件恢复为当前分支 HEAD 版本，交由其他同事开发维护。共享配置/收藏仓库及本地收藏 key 隔离仍保留，但这些页面尚未完成对应接入；不再将它们列为本阶段已完成能力。合约信息页和交易弹窗仍保留。

## 2. 修改前后对比

| 场景 | 修改前 | 修改后 |
|---|---|---|
| 独立 RWA 页中的共享组件 | 找不到旧外层页面时可能默认为普通 U | 买卖按钮、数量输入、盘口、持仓/委托页签、止盈止损、激活价格及相关弹窗显式接收市场 |
| 配置与精度 | 部分信息页将 RWA 归到普通 U 配置 | RWA 使用独立配置快照；信息页、订单/历史显示及相关计算读取当前市场配置 |
| 直接进入信息详情 | 部分显示依赖先打开普通交易页 | RWA 信息页可独立加载公共配置；异步完成时检查页面、币对或市场仍有效 |
| 主交易页收藏读取 | 非模拟盘分支固定读取普通 U 收藏 | 主交易页读取对应市场收藏，再按本市场配置过滤 |
| 收藏仓库读写、置顶、批量保存 | 部分操作固定普通 U 接口或共用本地 key | 仓库支持按市场读写、置顶及批量保存；主交易页已接入，币对列表和K线的页面接入已撤销 |
| 杠杆/持仓模式 | 共用状态，并由全局可见市场决定请求 | 按市场创建独立 Provider；账户会话、请求序号和 WS 更新保护晚返回的 HTTP 结果 |
| 普通市场跟单 | RWA 可能触发普通 U 跟单刷新或使用全局带单状态 | RWA 不发普通跟单刷新和申请状态查询、不展示带单页签、不接收普通跟单代理回调 |

收益海报及预览路由也携带源市场，避免弹窗脱离旧页面后读取普通合约状态。本次没有重写收益、金额、张数或订单舍入算法。

## 3. 配置与缓存规则

- `MSXFuturesMarketDataRepository` 是不依赖状态管理的公共配置仓库。
- RWA 公共配置请求为 `GET /ex/future-u/rwa/market/public/symbol/list`，参数继续使用 `isPredict=true`、`isDelivery=true`。
- 普通 U/币本位沿用原配置服务；模拟盘使用自己的 API 命名空间和原模拟盘域名。
- 内存快照、更新时间、正在进行的请求以完整市场类型为 key。缓存有效期 30 秒；同市场并发请求合并；显式刷新重新加载。
- 失败保留该市场旧快照并向调用方抛错；第一次加载失败不会读取普通 U 配置。RWA 不增加持久化配置快照，首次离线进入仍可能没有配置。
- 公共配置与用户会话独立；不会因退出登录而删除公开市场配置。
- 交易页原有返回刷新和失败返回重试保持，配置刷新使用显式刷新参数。

## 4. 收藏与登录态规则

RWA 收藏接口：

| 操作 | 方法及路径 |
|---|---|
| 读取 | `GET /ex/future-u/rwa/user/user/collection/list` |
| 添加 | `POST /ex/future-u/rwa/user/user/collection/add`，`symbol` |
| 取消 | `POST /ex/future-u/rwa/user/user/collection/cancel`，`symbol` |
| 排序、批量保存 | `POST /ex/future-u/rwa/user/user/collection/update`，`symbols` |

未登录读写本地收藏，不发收藏私有请求；已登录读写服务器收藏。登录接口失败不会回退成匿名收藏或将服务器结果写入匿名列表。退出登录后重新读取对应市场的本地收藏。

会话变化后丢弃正在进行的私有读取结果。会话标识只在内存用于比较，禁止记录或写入缓存。配置加载期间改变会话，不继续提交此前发起的收藏写入。

本地命名空间：

- 普通 U 保留 `optionalSymbolListFutures`，不迁移或删除原数据。
- RWA 使用 `optionalSymbolListFutures-12`。
- 币本位、模拟盘使用各自市场值后缀；历史混在普通 U key 中的数据不会自动复制。
- 搜索历史页面的 RWA 独立 key 修改已撤销，恢复原页面逻辑，交由其他同事适配。

例如 RWA 排序输入 `['nvda_usdt', 'btc_usdt', 'nvda_usdt']`，若该市场仅允许展示 `nvda_usdt`，最终只提交 `['nvda_usdt']`。

## 5. 杠杆模式规则

- `leverModelProvider(market)` 分别保存普通 U、币本位、模拟盘和 RWA 的杠杆/保证金模式。
- 未登录不发私有模式请求；账户变化或清理数据时恢复默认模式。
- 新 HTTP 请求、清理、Provider 销毁及 WS 更新使旧 HTTP 结果失效。
- 普通刷新失败保留当前市场已有模式并记录不含敏感信息的错误上下文；`contract_not_open` 恢复默认模式。
- WS 更新只写入对应 Manager 的市场实例。本次没有新增 RWA WS 地址、主题或消息市场识别规则，不能据此认定 RWA WS 已完整支持。

## 6. 主要代码

| 模块 | 位置与职责 |
|---|---|
| 配置 | [市场配置仓库](../lib/msx_apis/msx_config/msx_futures_market_data_repository.dart)，[核心配置入口](../lib/msx_apis/msx_futures_api_repository.dart) |
| 收藏 | [收藏仓库](../lib/msx_apis/msx_quota/msx_futures_favorites_repository.dart)，[行情收藏调用](../lib/msx_apis/msx_quota/msx_futures_quota_repo.dart)，[本地 key](../lib/msx_quota_futures/msx_data/msx_futures_quota_prefs.dart) |
| 杠杆模式 | [市场 Provider](../lib/msx_futures/msx_core/msx_futures_lever_model_provider.dart)，交易表单/盘口/仓位及保证金弹窗按市场读取 |
| 交易页 | [主交易视图](../lib/msx_home_futures/msx_futures_page_list.dart)，共享子组件的市场参数、配置和收藏入口 |
| 跟单边界 | [RWA 市场策略](../lib/msx_rwa/msx_rwa_market_policy.dart)，交易刷新、申请状态、跟单代理和页签的共同限制 |

## 7. 测试和实际验证

新增 19 项直接相关回归测试，全部以注入的配置加载器、收藏读写函数或 Provider override 隔离真实网络、登录存储和原生插件：

- [配置/收藏隔离测试](../test/msx_futures/msx_rwa_market_isolation_test.dart)：市场精度隔离、直接详情解析、并发合并、失败重试和保留快照；匿名添加/删除/排序/批量操作，登录/退出、账号切换、服务端失败、非法及不可展示币对。
- [杠杆隔离测试](../test/msx_futures/msx_rwa_leverage_isolation_test.dart)：U/C/模拟/RWA 独立状态、登录/退出、旧响应、新请求和 WS 更新、账户变化、清理/销毁、刷新失败、未开通账户。
- [跟单边界测试](../test/msx_futures/msx_rwa_market_policy_test.dart)：RWA 禁用普通跟单、保留其它市场原策略，并补充调用链连接检查。

执行项目锁定的 FVM Flutter SDK：

```bash
fvm flutter test \
  test/msx_futures/msx_rwa_market_isolation_test.dart \
  test/msx_futures/msx_rwa_leverage_isolation_test.dart \
  test/msx_futures/msx_rwa_market_policy_test.dart \
  test/msx_futures/msx_rwa_futures_model_test.dart \
  test/msx_futures/msx_rwa_trade_pages_test.dart \
  test/msx_futures/msx_rwa_page_refresh_policy_test.dart \
  test/msx_home_futures/msx_futures_account_data_reset_test.dart \
  test/msx_home_futures/msx_futures_position_snapshot_guard_test.dart \
  test/msx_futures/msx_position_math_price_type_test.dart \
  test/msx_futures/msx_order_maximum_validation_test.dart \
  test/msx_futures/msx_integer_order_quantity_test.dart
```

撤销前验证记录：57 项全部通过。新 Dart 文件执行 `fvm dart format`；当时涉及的 Dart 文件执行 `fvm dart analyze`，无 error，未新增 warning/info。原有文件仍有 221 项历史诊断，已与修改前相同文件基线对照。上述结果不能作为撤销后币对列表和K线已适配的结论。

撤销后补充主交易页调用链回归检查，验证其市场配置、收藏及杠杆隔离接线仍保留；该检查属于源码连接检查，不替代页面交互或真实服务联调。

撤销后实际执行：

```bash
fvm flutter test test/msx_futures/msx_rwa_trade_pages_test.dart test/msx_futures/msx_rwa_market_isolation_test.dart test/msx_futures/msx_rwa_leverage_isolation_test.dart test/msx_futures/msx_rwa_market_policy_test.dart
```

结果：23 项全部通过。对恢复的 12 个页面/组件文件及更新的测试文件执行 `fvm dart analyze`，无 error，9 项既有 warning、29 项既有 info，均位于恢复为 HEAD 的文件；更新的测试无诊断。`git diff --check` 通过。12 个恢复文件与当前分支 HEAD 内容一致。未执行真机页面交互或后台联调。

扩大执行 `fvm flutter test test/msx_futures test/msx_home_futures` 时，175 项通过、7 项失败。对修改前 HEAD 在独立临时目录复跑对应三个测试文件，也复现相同 7 项失败：

- `msx_futures_fractional_max_test.dart` 的 3 项、`msx_futures_max_refresh_test.dart` 的 1 项：全局 `kGlobalRef` 未初始化。
- `msx_close_quantity_validation_test.dart` 的 3 项：既有可平量/冻结量断言不一致。

没有删除、禁用或跳过这些测试；本阶段未修复上述既有问题，因此不能将完整测试目录描述为全部通过。

## 8. 仍需第二阶段处理

- 币对列表、搜索历史、搜索选中市场、K线/全屏/迷你行情及预警设置的 RWA 页面适配：本阶段修改已撤销，交由其他同事维护。仍可能存在读取普通市场配置/收藏的旧行为。
- RWA 开户接口部署、地区限制及风险协议业务契约的后台联调。客户端账户市场与成功回调隔离已在下方补充实施，不代表真实后台能力已验证。
- 卡券/体验金是否支持 RWA、独立余额接口、启用条件和券下单字段。当前只补齐弹窗市场传递，现存卡券余额/启用分支尚未完成 RWA 契约适配。
- RWA 跟单能力及独立 API；本阶段停止读取普通 U 跟单数据，不新增 RWA 跟单接口。
- 反手、计划/跟踪委托等额外 RWA 字段及指数 symbol 命名规则。
- RWA WebSocket 独立地址、主题、消息归属及重连联调。
- 真实后台返回结构、App 真机交互和端到端订单联调。

本阶段不会把上述未验证能力标记为已完成，也没有改动 iOS 打包、证书或推送配置。

## 9. 补充实施：RWA 开户接口与成功回调隔离

按用户后续要求完成客户端开户适配，币对列表和K线页面仍保持已撤销状态。

| 环节 | 修改前 | 当前行为 |
|---|---|---|
| 开户前状态查询、地区校验、确认提交 | 弹窗将 RWA 当作普通 U 实盘 | 同一账户 Repository 使用 RWA 命名空间 |
| 开户状态及暂不开通状态 | RWA 与普通实盘共用 | RWA 单独保存；普通实盘和模拟盘保留原账户分组 |
| 成功后的页面刷新 | 监听共用实盘开户状态 | 交易页监听自身市场状态，RWA 成功不触发普通合约开户刷新 |
| 成功回调 | 声明的 `onTapOpen` 未调用 | 成功后更新源市场状态并调用回调；失败、过期会话不回调 |
| 弹窗可见性 | 只认普通合约分页 | 点击与路由选择 RWA 分页均更新独立可见标记，销毁时清理 |

客户端使用以下路径，沿用已有推荐码参数 `recommendCode` 和返回结构：

```text
GET  /ex/future-u/rwa/user/account/info          返回 open 布尔字段
GET  /ex/future-u/rwa/user/account/region        返回布尔值，表示是否需要推荐码
POST /ex/future-u/rwa/user/account/open          返回布尔值
POST /ex/future-u/rwa/user/notice/view-notice/INNOVATION_PLATE
```

最后一项仅在入口要求阅读风险告知书时调用。地区失败或响应格式异常不继续展示可提交的开户表单；提交失败不写入成功状态。重复点击提交被拦截；页面离开、退出登录或切换账号后不更新旧页面、不执行成功回调。退出或账户切换沿用交易页统一清理开户 Provider；查询期间已完成开户时，旧的未开户响应不会覆盖成功状态。RWA 开户不更新普通合约的全局新用户标记。

主要代码：[账户 Repository](../lib/msx_apis/msx_futures/msx_futures_account_repository.dart)、[开户校验](../lib/msx_futures/msx_dialog/msx_futures_open_dialog.dart)、[开户确认弹窗](../lib/msx_futures/msx_dialog/msx_open_futures_account_dialog.dart)、[开户状态](../lib/msx_futures/msx_core/msx_futures_open_provider.dart)。

测试通过注入请求和会话回调隔离真实网络，覆盖 RWA 路径及参数、普通/模拟账户映射、未登录、登录刷新、退出/换账号、失败及异常响应、市场状态隔离、成功监听及清理；页面回调和分页可见性另有源码连接检查。尚未执行真机弹窗交互或后台联调，后台是否已部署上述 RWA 开户及协议接口仍需验证。

实际验证命令：

```bash
fvm flutter test test/msx_futures/msx_rwa_account_open_test.dart test/msx_futures/msx_rwa_trade_pages_test.dart test/msx_futures/msx_rwa_market_isolation_test.dart test/msx_futures/msx_rwa_leverage_isolation_test.dart test/msx_futures/msx_rwa_market_policy_test.dart test/msx_home_futures/msx_futures_account_data_reset_test.dart
```

结果：36 项全部通过，其中新增开户测试 11 项。新增文件执行 `fvm dart format`；本次涉及的 9 个 Dart 文件执行 `fvm dart analyze`，无 error，3 项既有 warning、18 项既有 info。`git diff --check` 通过，此前撤销的 12 个币对列表/K线相关文件仍与 HEAD 一致。
