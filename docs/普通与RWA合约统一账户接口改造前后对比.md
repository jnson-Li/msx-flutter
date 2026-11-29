# 普通与 RWA 合约统一账户接口改造前后对比

## 背景与范围

普通 U 本位和 RWA 合约交易页改用统一账户的交易接口。首批范围是 Lark 表中标为「提到」的 22 条路径，包括交易页、相关订单页及复用接口的 K 线入口。路径统一后，交易对、行情目录和市场时段仍按实际品种解析。[Lark 接口表](https://hsgdbub3nusy.sg.larksuite.com/wiki/QYCrw4udzieKA0k9PFVlyWCYgFe)

后续按后端统一账户方案迁移剩余 24 条 HTTP 路径。资产页的独立 RWA 账本和 `FUTURES_RWA_U` 划转入口继续使用既有接入逻辑。[后端统一账户方案](https://hsgdbub3nusy.sg.larksuite.com/wiki/RawBwfzXfiozDPkUXWhlP2RxgeI)

## 用户可见变化

| 场景 | 改动前 | 改动后 |
| --- | --- | --- |
| 底部持仓、ADL | 由进入的合约 Tab 决定账户接口 | 普通和 RWA 仓位一起展示。打开「隐藏其他合约」后按当前品种和币对筛选 |
| 持仓行操作 | 操作沿用当前 Tab 的品种 | 使用该持仓实际品种的币对配置、市场时段与交易参数。持仓列表面板提供行情和显示单位 |
| 当前委托 | 按顶部合约 Tab 查询 | 两个 Tab 都汇总普通和 RWA 的未完成委托，委托行显示合约期限。改单、撤单、追单使用委托实际品种 |
| 全部撤单 | 撤销当前委托分类 | 撤销统一账户内全部限价／市价、计划、追踪及止盈止损委托，覆盖普通和 RWA，包括未加载的委托 |
| 历史委托 | RWA 由专属 URL 区分 | 「交易记录」共用查询并默认显示两类合约 |
| 全部平仓 | 根据当前 Tab 路径区分。隐藏其他合约时不可用 | 平掉统一账户内两类合约仓位。开启「隐藏其他合约」也执行全部平仓 |

## 请求路径及参数

下表省略共同前缀 `/ex/future-u`。首批 22 条和后续 24 条接口共用普通 U 本位路径。账户接口需要指定资产范围时按表中约定传数字 `assetType`。共用路径且需要区分品种的公开行情接口使用字符串 `assetType`，普通合约传 `"0"`，RWA 合约传 `"1"`。

| 接口 | 数量 | 参数 |
| --- | ---: | --- |
| `/user/account/info`、`/user/account/open`、`/user/balance/detail`、`/user/balance/list`、`/user/user/listen-key` | 5 | 省略 `assetType`。余额详情保留 `coin` |
| `/trade/position/list`、`/trade/position/adl`、`/trade/position/list-history` | 3 | 省略 `assetType`。按币对查询持仓时保留 `symbol`，历史持仓沿用后端分页 |
| `/trade/position/change-type`、`/trade/position/adjust-leverage`、`/trade/position/margin` | 3 | 省略 `assetType`，按持仓的 `symbol`、方向及操作字段处理 |
| `/trade/position/close-all` | 1 | 统一账户全平省略 `symbol` 和 `assetType` |
| `/trade/order/create`、`/trade/order/update`、`/trade/order/follow-up`、`/trade/order/release-margin`、`/trade/order/cancel`、`/trade/order-entrust/cancel` | 6 | 省略 `assetType`，按操作使用实际 `symbol` 或订单／委托 ID |
| `/trade/order/list-history`、`/trade/order-entrust/list`、`/trade/order/cancel-all` | 3 | 历史、当前委托和单笔复核查询省略 `assetType`。账户全撤使用 JSON `{"symbol":""}` 表示不限币对 |
| `/trade/order/trade-list` | 1 | 省略 `assetType`，按入口保留 `symbol` 或 `orderId` |

共用 URL 后，已有单笔请求字段仍按场景构造。RWA 单笔平仓明确发送 `reduceOnly=true`。普通合约按场景发送体验金和来源字段，RWA 的标准下单仍由构造器过滤这些字段。持仓模型保留 HTTP 和 WebSocket 下发的 `assetType`、`stockType` 与 `instrumentId`，兼容没有品种字段的旧快照，通过实际交易目录识别。最新价、标记价、持仓数量及结算币种仍使用仓位本身的配置。总盈亏、保本价和止盈止损回填使用原始十进制价格及金额，保本价到最终价格档位才按买卖方向取整。

全平在确认时复核账户及完整仓位。全平和全撤由后端按仓位或委托判断交易时段并跳过受限项，其余继续处理。客户端直接提交整账户批量请求，单笔市价操作继续校验时段。筛选变化只影响列表展示，持仓的品种、币对、多空方向或体验金身份变化会使本轮确认失效。后端全平会纳入已存在的福利账户。单个仓位的平仓及该仓位下的止盈止损撤销按各自接口发送实际交易对和方向。

### 后续 24 条路径

| 路径 | 数量 | 请求范围 |
| --- | ---: | --- |
| `/trade/entrust/create-plan`、`/trade/entrust/create-track`、`/trade/entrust/create-profit`、`/trade/entrust/update-profit-stop`、`/trade/entrust/cancel-track`、`/trade/entrust/cancel-profit-stop`、`/trade/entrust/batch/cancel-profit-stop` | 7 | 省略 `assetType`，按原字段定位委托或仓位 |
| `/trade/entrust/track-list`、`/trade/entrust/profit-list`、`/trade/entrust/plan-list-history`、`/trade/entrust/track-list-history` | 4 | 当前和历史条件委托统一按账户查询，省略 `assetType` |
| `/trade/entrust/cancel-all-plan`、`/trade/entrust/cancel-all-track`、`/trade/entrust/cancel-all-profit-stop` | 3 | 账户全撤省略 `assetType`，用 JSON 空 `symbol` 表示所有币对 |
| `/user/balance/bills`、`/user/auto-deleverage/history`、`/user/taker-over/list` | 3 | 省略 `assetType`，沿用各查询条件。统一账户自动减仓历史通过游标翻页 |
| `/user/user/setting/price-protection`、`/user/user/setting/notify/funding-rate-clearing`、`/user/user/setting/notify/order-execution`、`/user/user/setting/notify/profit-trigger`、`/user/user/setting/notify/profit-trigger/update` | 5 | 省略 `assetType`，写入用 URL 参数 `enable` |
| `/user/fee-deduction/overview`、`/user/fee-deduction/preference` | 2 | 省略 `assetType`，概览传 `symbolId`，保存传产品线、期望版本和幂等键 |

四条公开行情继续走 `/market/public/rwa/`，后缀分别是 `contract/session`、`content/page`、`content/detail`、`financial/latest`。

## 混合委托和同名合约

- 后端已确认同一张数据库表内，普通合约和 RWA 合约的订单号唯一。不同类型的委托按各自的 `orderId`、`entrustId`、`trackId` 或 `profitId` 定位。两类合约的展示名称可以相同，原始 `symbol` 跨两类唯一。
- 交易页和全部订单页使用默认的批量撤单确认文案。四类全撤请求均成功解包时沿用原有成功提示。部分请求抛错时逐类提示已确认和未确认的请求，并刷新委托供用户核对。
- 委托按品种、委托类型、原始 `symbol` 和该类型的编号匹配。持仓额外按方向及是否体验金账户匹配。缓存或接口数据与唯一性约定冲突时，前端保留防御性检查。缺少品种且无法归属的 WebSocket 推送等待 HTTP 快照校正。

## 主要实现

- 交易与 K 线 Repository 负责共享路径和请求参数，账户 Repository 负责开户路径，私有订阅 Repository 复用统一账户的 `/user` 连接，用登录 Token 订阅，HTTP `/user/user/listen-key` 作为专用 key 的后端兼容路由。
- 钱包的 RWA 合约开户查询和开户复用交易页的账户 Repository，读取统一账户的 `open`，省略 `accountType` 和 `assetType`。开户状态未知时按查询失败处理。
- 计划、追踪委托仅在后端返回肯定值或有效订单号时提示成功并清空草稿。明确拒绝时提示下单失败，结果未知时保留草稿并刷新当前委托供用户核对。
- 历史页的标题统一为「交易记录」。普通 U 本位及 RWA 实盘交易页在持仓栏点击记录，登录后直接进入「仓位历史」。当前委托和历史委托默认查询统一账户，省略 `assetType`。限价/市价、计划、止盈止损和追踪委托共用各自分页接口，币对筛选使用原始 `symbol`。单笔操作及历史详情按实际品种处理。
- 仓位历史、资金流水、接管和自动减仓历史沿用统一账户查询。仓位和流水逐条识别合约品种，自动减仓按结算币种展示实际盈亏。日期、仓位模式或委托分类切换后忽略过时响应。单币对资金费率历史仍按当前 `symbol` 查询。
- 历史委托列表和详情使用原始十进制面值换算张数。面值为 0.001 时，2 张显示为 0.002 个标的币。
- 普通和 RWA 合约交易页共用公共 `/market` 上无参数的 `fee_deduction_line_status` 频道。首次状态从概览接口读取，运营配置变更按 `data.productLine` 触发对应概览刷新。刷新结束前暂停使用旧抵扣状态，重连后补读概览，页面离开时释放订阅。
- 交易页按共同账户接收持仓与 ADL。每种委托类型各拉一次全账户快照，WebSocket 增量仍按委托实际品种归类。RWA 交易页订阅 `rwa_status@<symbol>`，按 `data.s` 或 `data.si` 匹配当前币对后刷新 HTTP 时段快照。成交仍触发同一账户的余额和持仓核对。两类行情资料和杠杆档位供统一持仓面板计算使用。
- 持仓页从完整账户持仓核对全平范围。单笔平仓、反手、止盈止损等表单按仓位品种执行操作，读取当前持仓面板的行情和单位设置。

## 首批接口改造验证

- 使用 Flutter 3.38.10 执行 `fvm flutter test --no-pub -r expanded <22 个相关测试文件>`，514 项通过。覆盖实际发出的 URL 和参数、混合持仓与 ADL、单笔反手、全部平仓、确认期间改变筛选、RWA 休市、风险和数量换算、开户、体验金、持仓刷新和 WebSocket 协议。交易请求使用内存响应。
- 使用 `fvm dart analyze <本次涉及的 Dart 文件>`，无 error。报告有 23 条 warning、26 条 info，均位于本次未改动的代码行。
- 新增 Dart 文件已用 `fvm dart format` 格式化，`git diff --check` 通过。

## 本次混合列表修复验证

- 使用 Flutter 3.38.10 执行 `fvm flutter test --no-pub -r expanded <10 个相关测试文件>`，299 项通过。覆盖跨 Tab 追单的 RWA 时段校验、四类委托按品种计数和撤单、确认后的筛选核对、部分撤单失败、重复委托编号保护、重复止盈止损取消推送、同名持仓的 HTTP／WebSocket 更新、同名币对全平参数。交易请求使用内存响应。
- 使用 `fvm dart analyze <本次涉及的 Dart 文件>`，无 error，4 条 warning 和 21 条 info 均位于未改动的代码行。新增 Dart 文件使用 `fvm dart format` 格式化，本地化生成及 `git diff --check` 通过。
- 待联调范围包括 QA 环境真实私有 WebSocket 事件，以及全平覆盖两类合约及福利账户的实际结果。

## 合约期限、同名行情和全平反馈

| 场景 | 改动前 | 改动后 |
| --- | --- | --- |
| 合约期限文案 | 部分持仓、委托、交易记录和操作弹窗显示「RWA 永续」 | 普通和 RWA 永续合约统一显示「永续」，单笔操作继续识别委托或持仓的实际品种 |
| 同名合约报价 | 补查和持仓计算可能共用同一个币对键 | 标记价、指数价、最新价和报价补查都按品种加币对隔离。风险档位及强平计算也区分品种 |

全部平仓恢复原有结果判定。成功解包即提示操作成功，请求异常时刷新持仓和委托，无自动重试。

普通和 RWA 共用的部分 WebSocket 单币频道没有品种标识。两份目录都能查到同一币对，或品种暂时不明确时，交易页忽略无法归属的推送，使用按市场查询的 HTTP 价格快照。持仓及改单等操作使用记录本身的品种读取报价。共享单笔写接口的重号拦截仍按上述规则执行。

- 此阶段使用 Flutter 3.38.10 执行 11 个相关测试文件的定向回归，317 项通过。覆盖普通与 RWA 同名价格隔离、缺少品种的推送、旧行情回包、跨品种仓位的全仓盈亏、RWA 持仓和委托标签、全平回包、风险计算及交易弹窗。请求使用测试响应。
- 使用锁定 Dart SDK 执行静态分析，8 条 warning 与 28 条 info 均位于未改动代码行，无 error。本地化生成和 `git diff --check` 通过。
- QA 待验证普通与 RWA 同名场景下 HTTP 的实际市场区分、公开行情推送结构，以及全平接口返回后的实际仓位确认。

## 单笔改单和追单提交复核

- 打开操作时记录会话、订单 ID、品种、币对及原始委托量。确认时按原始 `symbol` 查询未完成委托，省略此前附带的 `assetType`，按订单号查找并核对回包中的原始币对，必要时翻页。交易页同时复核本地最新列表。已成交、已撤销、未查到、原始委托量变化或同号歧义时拦截。回包带品种时须与目标市场一致。仍有未成交数量的部分成交委托可继续操作。
- 共享写接口目前按订单 ID 定位。查找目标订单时以分页信息和实际记录为准，重复页或查询失败时停止。服务端提交时仍需校验账户、品种及订单状态，覆盖校验和写请求之间的并发窗口。
- 改单和追单恢复原有提示规则。成功解包时提示成功并刷新委托，请求抛错时结束本次操作，无自动重试。追单接口沿用原有字符串回包兼容。
- 此阶段使用锁定 Flutter 3.38.10 执行 5 个定向测试文件，189 项通过。覆盖二次确认和免确认、切换账户、已成交与部分成交、已撤销、数据缺失、重号、查单期间推送更新和查询分页不完整。请求和行情时段使用测试响应。
- 使用锁定 Dart SDK 对涉及文件运行静态分析，无 error，5 条 warning 和 4 条 info 来自既有代码。新增文件格式、本地化生成及 `git diff --check` 通过。

## 提交前回归

- 持仓行的保证金率使用精确十进制除法，百分比进位前不经过浮点数。回归用例验证略高于 5% 的边界应显示为 5.01%。
- 使用 Flutter 3.38.10 对持仓、委托、行情、请求参数、风险及精度执行 14 个文件的定向回归，373 项通过。

## 后续 24 条接口及全平全撤验证

- Flutter 3.38.10 定向回归共 9 个文件、192 项通过。覆盖 24 条统一路径、4 条公开行情路径、数字品种过滤、只传原始 ID 的单笔请求、历史游标、手续费抵扣、两处全撤入口、隐藏合约后的全平、同名合约、休市、账户切换及部分撤单失败。
- 对改动的 Dart 文件执行静态分析，无 error。结果包含 1 条既有 warning 和 1 条既有 info。本地化生成和 `git diff --check` 通过。
- QA 待联调统一网关上的实际全平、福利账户仓位、四类全撤部分成功后的结果，以及自动减仓历史的游标翻页。

## 写操作回包兼容验证

- 使用 Flutter 3.38.10 执行 `fvm flutter test --no-pub -r expanded` 的 6 个定向测试文件，214 项通过。测试使用离线回包，覆盖两个当前委托入口、普通和 RWA 合约、`code: 200`、`code: 0`、`rc: 0`、失败业务码、布尔结果和空结果。
- 锁定 Dart SDK 对相关文件执行静态分析，无 error。实际 DEV 回包只确认了普通委托单笔撤单返回原订单号，其他写操作的响应语义仍按后端约定联调。

## P1 修复与批量操作时段验证

- 统一私有订阅具备引用计数和会话隔离。断线后按频道缓存重放，避免额外缓冲一份订阅报文。交易页收到当前 RWA 币对的时段事件后刷新 HTTP 快照。
- 两处当前委托入口都按对应委托编号和类型提交单笔撤单。普通 U 本位和 RWA 限价、市价撤单恢复原有提示规则，`code: 0` 和 `code: 200` 成功解包后均提示撤单成功并刷新列表。`data` 中的布尔值、订单 ID 或空值对提示无影响。
- Flutter 3.38.10 使用 `fvm flutter test --no-pub -r expanded <8 个定向测试文件>`，278 项通过。覆盖私有订阅共享和切账号、时段主题切换和释放、改单目标在下一页、重复分页、单笔撤单三态、休市期间整账户全平和全撤。请求和推送使用离线夹具。
- `fvm dart analyze` 检查当前涉及文件，无 error，有 5 条既有 warning 和 19 条既有 info。新增文件格式及 `git diff --check` 通过。
- 尚需在 QA 验证统一私有 WS 的网关与真实推送，以及后端跳过休市仓位或委托后继续处理其他项的实际结果。


## P2 评审修复

- 全撤分别记录限价/市价、计划、追踪和止盈止损委托的请求结果。成功解包沿用既有兼容口径。弹窗按分类说明请求确认情况，具体订单以刷新后的列表为准。
- 委托快照失败时保留该分类的列表并提示尚未同步。响应和 WebSocket 推送冲突时立即补查一次，补查成功后清除提示。交易页下拉刷新也覆盖 RWA 当前委托。
- 仓位所属品种或币对配置无法确认时，仓位行显示提示并继续阻止操作。标记价和指数价接受有效的无时间戳推送，并保留已知时间以拒绝较早的行情。无时间戳快照只在请求期间该币对行情未变化时应用。同一时间戳的快照保留缓存值。
