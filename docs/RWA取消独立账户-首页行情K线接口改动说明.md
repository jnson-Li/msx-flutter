# RWA 取消独立账户 — 首页 Rank / 行情页 / K 线页接口改动说明

依据：后端技术方案《取消独立RWA账户与合约7×24交易技术方案》及后端答复。改造清单见 [RWA取消独立账户-首页行情K线接口改造清单.md](RWA取消独立账户-首页行情K线接口改造清单.md)。

本文只记录**已经完成**的代码改动，内容以最终代码和实际执行的测试为准。

## 1. 背景与范围

- 后端取消独立 RWA 账户，RWA 变为交易对属性，由 `assetType` 区分：不传表示全部，`0` 表示 Crypto，`1` 表示 RWA。
- 之前列表类接口不传 `assetType` 只返回币币或币合约，现在不传会把 RWA 一并返回，所以币币、币合约请求必须显式带 `assetType=0`。
- 范围：首页 Rank、行情页、K 线详情页。交易、持仓、委托、开户、划转、钱包、私有 WebSocket 由其他同事负责，本次没有改动。
- 类型约定（按后端答复，不统一）：
  - 现货 `assetType` 为整数：币币 `0`，RWA 现货 `1`。
  - 合约 `assetType` 为字符串：币合约 `'0'`，RWA 合约 `'1'`。
- 只处理 U 本位币合约。币本位、模拟盘不带 `assetType`，保持原请求。

## 2. 修改前后对比

| 对象 | 修改前 | 修改后 |
| --- | --- | --- |
| RWA 合约 `assetType` | 字符串 `'rwa'` | 字符串 `'1'` |
| 币合约 `assetType` | 不传 | 字符串 `'0'` |
| 币币现货 `assetType` | 不传 | 整数 `0` |
| RWA 现货 `assetType` | 整数 `1` | 不变 |
| 合约收藏 add / cancel | 请求体只有 `symbol` | 请求体增加 `assetType` |

用户感知的变化：

- 币币、币合约的行情列表、榜单、自选、板块不再混入 RWA 品种。
- RWA 合约请求带 `'1'`，与后端新约定一致。

## 3. 接口改动明细

默认值统一放在仓库层，调用方不用逐个修改，RWA 调用方原本就显式传值。

### 3.1 现货（币币）

| 业务 | 方法 | 之前接口路径及参数 | 改动后接口路径及参数 | 备注（修改点） |
| --- | --- | --- | --- | --- |
| 现货 24h 行情（首页榜单、行情页） | GET | `/ex/spot/market/public/ticker/24h`，参数 `symbol`、`symbols`，RWA 另带 `assetType=1` | 路径不变，增加 `assetType=0`，RWA 仍为 `1` | `MSXSpotRepository._ticker24hResult` 默认 `assetType ?? 0` |
| 现货今开 | GET | `/ex/spot/market/public/kline/open-price`，参数 `timezone`，RWA 另带 `assetType=1` | 路径不变，增加 `assetType=0` | `MSXQuotaApi.getSpotOpenPrice` |
| 现货收藏列表（首页自选、K 线星标） | GET | `/ex/spot/account/symbol-star/list`，无参数，RWA 带 `assetType=1` | 路径不变，增加 `assetType=0` | `MSXSpotRepository.getSymbolStar` |
| 现货收藏整表覆盖 | POST | `/ex/spot/account/symbol-star/edit`，请求体 `symbols`，RWA 另带 `assetType=1` | 路径不变，请求体增加 `assetType=0` | `editSymbolStar`、`add2SymbolStar`、`edit2SymbolStar`；不带会覆盖 RWA 收藏 |
| 现货收藏单条添加 / 取消 | POST / DELETE | `/ex/spot/account/symbol-star/add`、`cancel/{symbol}` | 不变 | 按产品决定先不加 `assetType` |
| 现货交易对配置 | GET | `/ex/spot/market/public/symbol`，参数 `symbol`、`symbols`、`version` | 路径不变，增加 `assetType=0` | `MSXHomeRepository.symbolQuery`；RWA 现货目录仍传 `1` |
| 现货币种配置 | GET | `/ex/spot/balance/public/currencies`，参数 `version`（RWA 为 `assetType`） | 路径不变，币币增加 `assetType=0`，保留 `version` | `MSXHomeRepository.currenciesQuery`；合约图标用的 `assetType=3` 不变 |
| 现货板块 | GET | `/ex/spot/market/public/plate`、`/ex/spot/market/public/plate/v2/list`，无参数 | 路径不变，增加 `assetType=0` | `MSXSpotRepository.plate`、`MSXQuotaRepo.obtainPlateList`、`obtainPlateListV2`；K 线页也调用 `plate()` |

### 3.2 合约（U 本位）

| 业务 | 方法 | 之前接口路径及参数 | 改动后接口路径及参数 | 备注（修改点） |
| --- | --- | --- | --- | --- |
| 合约行情快照 | GET | `/ex/future-u/market/public/q/tickers`，`isDelivery`、`isPredict`，RWA 另带 `assetType='rwa'` | 路径不变，币合约增加 `assetType='0'`，RWA 为 `'1'` | `MSXFuturesTickerStore._fetch`；币本位不带 |
| 合约今开 | GET | `/ex/future-u/market/public/q/open-price`，参数 `timezone`，RWA 另带 `assetType='rwa'` | 路径不变，币合约增加 `assetType='0'`，RWA 为 `'1'` | `MSXQuotaApi.getFutureOpenPrice` |
| 合约交易对配置（币合约） | GET | `/ex/future-u/market/public/symbol/list`，参数 `version` | 路径不变，增加 `assetType='0'` | `MSXHomeRepository.futuresSymbol`，仅 U 本位；币本位 `future-c` 不带 |
| 合约交易对配置（RWA、通用参数） | GET | 同路径，RWA 参数 `assetType='rwa'` | 同路径，RWA 为 `'1'`，U 本位在 `isPredict`、`isDelivery` 之外增加 `'0'` | `futuresMarketSymbolListParams`；模拟盘、币本位保持原参数 |
| 合约板块 | GET | `/ex/future-u/market/public/plate/list`（无参数）、`plate/v2/list`（RWA 带 `assetType='rwa'`） | 路径不变，币合约 `'0'`，RWA `'1'` | `MSXFuturesQuotaRepo.obtainPlateList`、`obtainPlateListV2`；币本位不带 |
| 合约收藏列表（首页自选、行情页、K 线页） | GET | `/ex/future-u/user/user/collection/list`，币合约无参数，RWA `assetType='rwa'` | 路径不变，币合约 `'0'`，RWA `'1'` | `MSXFuturesFavoritesRepository._readRemote`、`getFuturesOptionalListService`、`MSXFuturesRepository.collectionList` |
| 合约收藏整表更新 | POST | `/ex/future-u/user/user/collection/update`，请求体 `symbols`，RWA 另带 `assetType='rwa'` | 路径不变，请求体币合约 `assetType='0'`，RWA `'1'` | `_writeRemote`、`updateFuturesOptionalListService`、RWA 仓库 `replace` |
| 合约收藏添加 / 取消 | POST | `/ex/future-u/user/user/collection/add`、`cancel`，请求体仅 `symbol` | 路径不变，请求体增加 `assetType`（币合约 `'0'`，RWA `'1'`） | `_mutateRemote`、`MSXRwaFuturesStarHttpClient.add/remove`、`MSXFuturesRepository.collectionAdd/collectionCancel` |
| RWA 合约其他公共行情 | GET | `assetType='rwa'` | `assetType='1'` | 随常量 `msxRwaFuturesAssetType` 一起修改，含杠杆分层、RWA 行情和收藏仓库等引用点 |

### 3.3 常量与辅助

| 位置 | 内容 |
| --- | --- |
| `lib/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart` | `msxRwaFuturesAssetType` 由 `'rwa'` 改为 `'1'`；新增 `msxCryptoFuturesAssetType = '0'`；新增 `msxFuturesAssetTypeForMarketKey`，`future-u` 返回 `'0'`、`rwa-futures` 返回 `'1'`、其他市场返回 null |
| `lib/msx_k_line/msx_rwa/msx_rwa_spot_asset.dart` | 新增 `msxCryptoSpotAssetType = 0` |

## 4. 没有改动的内容

- 行情和 K 线公共路径、7×24 休市展示、时段标签、停牌按钮：保持原行为。
- 现货收藏单条 `add`、`cancel`：先不加 `assetType`。
- 公司行动接口、币本位、模拟盘：不改。
- 公共行情 WebSocket 订阅参数：不改。代码核对币合约不接收 RWA 推送，没有联网实测。
- 搜索接口（`/ex/app/public/search-market/hot`、`newest-market`）：技术方案未列出这两个接口，无法确认后端是否支持 `assetType`，暂未修改，需要向后端确认。
- RWA 私有交易路径 `/ex/future-u/trade/rwa/*`：dev 环境已验证返回 404，去掉 `/rwa` 后返回 200。该部分属于交易侧，由其他同事处理。

## 5. 风险与需要确认

- 默认值放在仓库层后，`ticker24h()` 等方法的默认调用只返回币币。`msx_global_var.dart` 等处的全局行情缓存如需包含 RWA 现货价格，需显式传 `1`。
- `MSXFuturesRepository.tickers()` 没有调用方，未修改。
- 上述接口的实际返回内容未联网验证，测试均为请求参数和本地行为层面。

## 6. 测试

| 测试文件 | 内容 |
| --- | --- |
| `test/msx_futures/msx_futures_asset_type_constants_test.dart`（新增） | 常量类型和取值，三个请求参数方法的 RWA 取值 |
| `test/msx_futures/msx_crypto_asset_type_requests_test.dart`（新增） | 用 dio 拦截器检查现货 24h、收藏、今开、板块、整表编辑、币种和交易对配置、合约板块、合约收藏 list / update / add / cancel、K 线页收藏的实际请求参数 |
| `test/msx_futures/msx_asset_type_favorites_login_test.dart`（新增） | 已登录、未登录、退出登录、刷新场景下，币合约、RWA 合约、现货币币、RWA 现货自选互不串数据 |
| 已更新的既有测试 | `msx_futures_ticker_http_test`、`msx_currencies_query_test`、`msx_rwa_history_config_test`、`msx_rwa_gzip_requests_test`、`msx_rwa_star_repository_test`、`msx_futures_history_symbol_filter_test` 等，把 `'rwa'` 改为 `'1'`，币币和币合约改为带 `0` / `'0'` |

执行结果：

- 涉及的定向测试均通过；`test/msx_futures` 全目录只有 `msx_position_math_price_type_test.dart` 的浮动盈亏用例失败，暂存本次改动后同样失败，与本次无关。
- 涉及文件的 `fvm dart analyze` 无 error。
- 本地化生成文件已按项目规范用 `fvm dart run tool/ensure_l10n_generated.dart --force` 重新生成，该目录被 gitignore，不在提交范围。
