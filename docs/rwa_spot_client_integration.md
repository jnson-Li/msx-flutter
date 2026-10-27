# RWA 现货客户端分栏对接

## 背景与范围

Flutter 已有 RWA 现货入口，原先与币币共用交易页面、`SPOT` 业务类型及普通现货接口。本次依据产品接口文档，仅调整客户端交易对、ticker 和订单 HTTP 的分栏，以及交易页和订单中心的产品状态传递。后管交易对维护、资产管理页成本价编辑不在本次范围。

## 修改前后

| 场景 | 修改前 | 修改后 |
| --- | --- | --- |
| 进入 RWA 页 | 读取币币交易对缓存及 `spot-symbol`，可能默认显示 BTC/USDT | 独立读取 RWA 交易对列表及 `rwa-spot-symbol`；测试阶段无记录时默认请求 `aapl_usdt`，若配置不可用则沿用交易对选择规则回退 |
| 选择交易对 | 使用普通现货交易对抽屉 | 复用同一个抽屉、搜索框和列表项；RWA 只展示本栏缓存的交易对并本地搜索 |
| 24h 行情 | 普通现货 `/public/ticker/24h`，`assetType=0` | 共用 `/public/ticker/24h`，`assetType=1` |
| 下单与订单操作 | 普通现货订单路径 | RWA 路径，`bizType` 仍为 `SPOT` |
| 全部订单 | 只传 `bizType`，RWA 会进入币币订单列表 | 路由携带产品标识，当前、历史、成交及详情沿用对应产品路径 |
| 私有订单推送 | 只按业务类型处理 | 依据推送中的交易对归属过滤，避免另一栏订单进入当前列表 |
| 交易页余额 | 与币币共用 `/ex/spot/balance/balances` | RWA 使用 `/ex/spot/balance/rwa/balances`，币币保持原路径 |
| 私有余额推送 | 两栏均按 `SPOT` 处理 | 同一私有 WS 的 `balance` 消息按 `z=SPOT` 或 `z=RWA_SPOT` 分流 |

订单接口的客户端网关路径按现有前缀组合为 `/ex/spot/order/rwa/{resource}`。交易对配置与 24 小时 ticker 两栏分别共用 `/ex/spot/market/public/symbol` 和 `/ex/spot/market/public/ticker/24h`；数字货币现货显式传 `assetType=0`，RWA 现货传 `assetType=1`。两栏交易对仍分别缓存。完整网关映射仍需联调确认。

普通委托覆盖下单、改单、单笔撤单、当前委托、批量撤单和历史订单；条件单覆盖下单、撤单、当前与历史；盘前覆盖下单、撤单和当前委托；历史成交使用 RWA 路径。普通历史 Tab 在 RWA 下不传 `type`，同时展示限价与市价。盘前撤单使用文档中的 path 版本。

## 规则与边界

- RWA 和币币都是 `bizType=SPOT`；不能用 `bizType` 或订单 `type` 替代客户端产品标识。行情查询的 `assetType=0/1` 由产品标识生成。
- 两栏交易对配置和最近选中交易对独立缓存。请求 `/public/symbol` 与 `/public/ticker/24h` 时必须显式传 `assetType=0/1`；`version` 一致且返回空 `symbols` 时保留缓存，版本改变且返回空列表时清空缓存。
- 订单与余额属于登录后数据；公共交易对和行情可在未登录时展示。RWA 现货的资产列表、交易可用余额和资产页余额统一使用 `/ex/spot/balance/rwa/balances` 请求全部资产，不传 `currencies` 或 `convert`（也不传空字符串）。普通现货保持原路径和查询参数。
- 私有 WS 仍订阅现有 `order`、`trade`、`balance`；订单按交易对归属过滤，余额按消息的 `z` 字段分栏。文档未给独立的 RWA WS 地址。

## 尚未覆盖与联调风险

这份文档没有 RWA 深度快照、K 线、近期市场成交及公有 WS 的明确契约。页面这些区域仍走现有现货实现，必须确认原接口和推送是否支持 RWA 交易对；否则相关区域可能为空。手续费、价格换算、交易时段及休市规则也需要服务端确认。当前尚未执行真实环境联调，不能把路径组合视为已经验证的网关地址。

## 验证

- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart --no-pub`：通过，覆盖两栏路径、偏好键及 RWA 交易对空增量规则。
- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart test/msx_spot_trade/msx_spot_symbol_selection_test.dart test/msx_spot_trade/msx_spot_trade_asset_test.dart --no-pub`：通过，覆盖相关普通现货回归。
- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart test/msx_spot_trade/msx_spot_trade_asset_test.dart --no-pub`：通过，新增覆盖 RWA 与币币余额路径、`z` 分栏、RWA 可用额解析及现货资产展示回归。
- 对余额改动涉及的 Dart 文件执行 `fvm dart analyze`：无 error/warning，保留仓库已有的 1 条 info（未初始化变量类型）。
- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart --no-pub`：通过，覆盖共用 `/public/symbol` 的 `assetType=0/1` 选择及既有路径规则。
- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart --no-pub`：通过，新增覆盖共用 `/public/ticker/24h` 的路径和两栏查询参数。
- 对本次 ticker 修改文件执行 `fvm dart analyze`：无问题。
- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart test/msx_spot_trade/msx_spot_symbol_selection_test.dart --no-pub`：通过，覆盖测试默认 `aapl_usdt` 与既有币对选择规则。
- 对默认币对修改涉及的 Dart 文件执行 `fvm dart analyze`：未新增告警；交易页仍有仓库原有的 8 条 warning 和 12 条 info。
- `fvm flutter test test/msx_spot_trade/msx_spot_api_paths_test.dart --no-pub`：通过，新增覆盖共用现货抽屉对 RWA 本栏币对的搜索、大小写与空结果。
- 对抽屉及交易页执行 `fvm dart analyze`：未新增 error/warning；现有文件仍有原有 analyzer 提示。
- 对本次修改文件执行 `fvm dart analyze`：无 error，仍有仓库已有的 warning/info；未做原生端构建或服务端联调。
