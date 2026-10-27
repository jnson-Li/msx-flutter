# 合约币本位与 U 本位小数精度现状盘点

## 1. 范围与结论

本文按当前 Flutter 工作区代码梳理币本位与 U 本位合约的数量输入、数量单位换算、余额/保证金/盈亏金额、持仓与订单展示、确认弹窗和历史详情的精度规则。这里的“精度”指小数位数；它不等于最小交易步长、最小下单量或计算内部精度。

**结论：两类合约的核心选择逻辑大体遵从结算币种，但精度使用尚未完全统一。**主交易表单通过 `getCountPrecision` 随单位切换，结算币金额多数通过 `coinPrecision` 取 U 本位计价币显示精度、币本位标的币显示精度；但部分组件直接使用 `coinPrecision`，部分使用原始市场字段或单位精度，还有旧版 `MSXUnitHelper` 走另一套规则。特别是 `amount` 单位使用 `parPrecision`（合约面值精度），并不必然等于对应基础币/报价币的市场显示精度。历史详情还会把报价币显示精度用于强平价字段，需核对该字段单位。故不能概括为“币本位固定 N 位、U 本位固定 M 位”，必须同时看金额语义、输入单位和场景。

本文是代码现状盘点，不修改业务行为。服务端市场配置字段的权威业务定义需要结合 API schema 确认；客户端按字段名和调用语义推导的部分会明确标记。

## 2. 精度字段与单位映射

| 字段/能力 | 当前用途 | 说明 |
| --- | --- | --- |
| `pricePrecision` | 价格输入/显示小数位 | 价格精度；不是金额或数量精度。价格 tick 另由 `minStepPrice` 决定。 |
| `quantityPrecision` | 订单簿深度数量展示等 | 在当前代码中不是统一的下单步长。订单数量提交由整数张校验保护。 |
| `baseCoinDisplayPrecision` | 币本位结算币/标的币金额及 U 本位基础币展示精度 | 具体语义随页面金额单位变化，不能仅凭字段名推断。 |
| `quoteCoinDisplayPrecision` | U 本位结算币金额及币本位报价币展示精度 | 同上。 |
| `baseCoinPrecision` / `quoteCoinPrecision` | 市场配置精度字段 | 本次搜索未发现其作为主要 UI 格式化精度的广泛调用；主要展示取 `*DisplayPrecision`。 |
| `contractSize` → `parPrecision` | 面值小数位；`amount` 数量单位输入/展示精度 | `parPrecision` 根据面值字符串计算小数位，面值 >= 1 时固定返回 0。它不是按市场币种显示精度取值。 |
| `MSXFuturesSymbolModel.coinPrecision` | 结算币精度快捷入口 | U 本位返回 `quoteCoinDisplayPrecision`；币本位返回 `baseCoinDisplayPrecision`。常被用于余额、保证金、PnL、成本金额。 |
| `MSXFuturesDataCenter.getCountPrecision` | 当前选中数量单位精度 | 默认 U 本位取 quote display、币本位取 base display；张=0；币数量=parPrecision；名义/成本价值沿用默认结算币精度。 |
| `MSXUnitHelper.contUnitPrecision` | 旧/另一套单位精度入口 | 张使用 `minQty` 小数位，币数量使用 `parPrecision`，名义/成本沿用结算币 display precision；与当前订单整张规则及 DataCenter 张精度=0 的规则存在分歧。 |

### 单位与换算

- **U 本位**：`amount` 是基础币数量，名义价值为 `张 × 面值 × 价格`（报价/结算币），成本价值当前换算器按保证金口径处理；结算币通常为报价币。
- **币本位**：`amount` 是基础币数量，名义价值/成本相关金额按反向合约换算到结算币（代码注释中成本价值实现存在历史差异，具体以 `MSXUnitConverter` 当前实现为准）；结算币通常为标的币。
- **张**：主交易输入与最终下单数量是合约张数。当前 `MSXFuturesOrderQuantity` 要求整数张并检查最小张数；页面允许后台回显小数张的路径是展示兼容，不能据此认定可下小数张。

## 3. 主交易表单与下单相关场景

| 场景 | 精度规则 | 币本位 / U 本位差别 | 评价与注意事项 |
| --- | --- | --- | --- |
| 主表单数量输入 | `getCountPrecision`：张 0 位；币数量 `parPrecision`；名义/成本金额用结算币 display precision。数量 formatter 按当前输入单位限制小数位。 | 默认结算币精度分别为 base/quote display precision。 | 规则可解释且按单位切换；输入精度只是文本约束，换算成张后仍需整数张和 minQty 校验。 |
| 输入值转换为张 | `MSXUnitConverter` 使用 Decimal 和当前价格/面值/杠杆换算；手工张数/币数量不静默截断；金额模式计算数量可能向下取整。 | U 本位和币本位使用不同价值公式。 | 内部 Decimal 计算精度应高于显示精度；不能先把用户金额格式化再用于换算。 |
| 百分比滑杆、最大开/平数量 | 系统计算的张数向下归整并检查最小张数；展示单位再按单位精度格式化。 | 金额展示分别按对应单位/结算币口径。 | 百分比是计算输入，不代表最终可提交数量；详见数量精度规范。 |
| 最小下单提示 | 最低币数量为 `contractSize × minimumContracts`；最低成本/名义提示用 `coinPrecision` 向上舍入。 | U 本位用 quote display，币本位用 base display。 | 向上舍入可避免提示金额低于真实门槛；配置精度不足时展示可能仍无法精确表示最低金额。 |
| 下单确认弹窗 | 成本/保证金提示使用 `coinPrecision`，方向为向上取位的提示路径。 | 分别取 quote/base display。 | 与结算币显示口径一致；不等于订单数量或价格精度。 |
| 订单数量接口 | Repository 序列化张数并校验整数张，不能将输入单位的小数位直接作为接口步长。 | 两类合约相同。 | 目前一致。 |

## 4. 持仓、委托及展示列表

### 4.1 数量显示

持仓、当前委托、止盈止损委托、跟踪委托等展示可把后台张数换算到当前用户选定单位。后台原始数量用 Decimal 参与换算，张单位可按原值回显；非张单位再按对应精度展示。常用入口为 `zhangDecimalToShowAmounts` 与 `getCountPrecision`。

- 张：订单/持仓字段原值可能显示小数以忠实回显；手工提交和本地新建订单仍由整数张规则拦截。
- 币数量：按 `parPrecision` 显示。该规则来源于合约面值的小数位，并非 `baseCoinDisplayPrecision` / `quoteCoinDisplayPrecision`。
- 名义/成本价值：按所选市场结算币 display precision 显示。
- 订单簿深度：部分路径直接采用 `quantityPrecision`，盘口 WS 转换路径又强调使用原始数量避免精度截断。因此订单簿显示精度与主表单单位精度并非同一套规则。

### 4.2 持仓金额、保证金、PnL

持仓列表、保证金调整、可用余额、部分风险与 PnL 组件广泛使用 `symbol.coinPrecision`。因此 U 本位按报价币显示位数，币本位按标的/结算币显示位数。资金费、已实现/未实现盈亏等若接口金额单位确为结算币，这个映射合理。

**注意：**`coinPrecision` 表达“合约结算币金额精度”，不适用于所有带有数字的字段。例如价格应使用 `pricePrecision`；数量应使用当前单位数量精度；百分比应使用产品定义的百分比位数。代码中 `msx_futures_share.dart`、基准价选择和持仓列表另有直接按 quote/base display 取精度的逻辑，应按字段单位判断，不可批量替换成 `coinPrecision`。

## 5. 止盈止损、计算器、平仓历史等

| 场景 | 当前精度选择 | 已识别问题/验证点 |
| --- | --- | --- |
| 持仓止盈止损数量输入/回显 | 数量路径用 `getCountPrecision`；PnL 类型输入使用 `coinPrecision`，其它百分比类输入固定 2 位。 | PnL 金额依结算币显示精度合理；数量应与当前输入单位一致。后台数量回填和系统计算量须区别处理。 |
| 止盈止损预估/持仓 PnL 展示 | 多处格式化取 `coinPrecision`。 | 结算币口径合理；检查个别值是否为百分比或价格，避免同用金额精度。 |
| 盈亏/收益计算器 | 数量输入取 `getCountPrecision`；结果利润和保证金在部分页面按 `coinPrecision`。 | 结果金额用结算币精度合理；金额单位切换时格式化和输入重置路径值得回归检查。 |
| 强平价/开仓价计算器 | 计算器价格输入应按 `pricePrecision`；数量按单位精度。 | 任何按 `coinPrecision` 格式化的结果若实际是价格则不合理，需按结果字段语义逐项核验。 |
| 平仓利润历史详情 | 盈亏/强平资金按 `coinPrecision`；强平价、破产价字段目前按 `quoteCoinDisplayPrecision` 格式化。 | 高风险不一致候选：币本位市场的价格通常是报价币价格，其精度应取 `pricePrecision`（或接口指定的价格精度），不应直接用 quote 币金额 display precision。须以历史接口字段 schema 核实。另有日志输出精度值的调试日志。 |
| 跟单平仓收益 | PnL 使用 `coinPrecision`。 | 若接口值为结算币金额则合理；需确认不同账户/合约类型都提供结算币口径。 |

## 6. 是否合理、是否统一

### 合理且相对统一的部分

1. 结算币金额按结算币显示精度：U 本位取 quote display，币本位取 base display。这符合金额单位语义，适用于保证金、余额、盈亏等金额字段。
2. 输入单位改变时，数量精度跟随单位变化；张数为 0 位，币数量按面值精度，价值金额按结算币精度。
3. 计算使用 Decimal，显示层再按精度格式化；下单数量的整数张校验与显示精度分离。

### 已确认/高置信度的不统一点

1. **存在两套单位精度能力。**`MSXFuturesDataCenter.getCountPrecision` 将张固定 0 位；`MSXUnitHelper.contUnitPrecision` 将张精度取 `minQty` 小数位。对当前整数张提交能力而言，前者更符合现状，旧 helper 可能遗留或适用于不同市场；调用方需逐一确认，避免 UI 输入允许小数张。
2. **币数量精度统一取 `parPrecision`，但市场币种精度字段独立存在。**这可能是产品定义（数量增量由面值决定），但并非自然等同于币种显示精度；应确认服务端 `minQty`、面值和币数量最大小数位的关系，特别是 `parPrecision` 对面值 >=1 返回 0 的情况。
3. **深度数量走 `quantityPrecision`/原始 WS 精度，主表单则按当前显示单位走另一套精度。**场景本身不同可以合理，但目前字段命名和注释容易让人误认为是一套“合约数量精度”。
4. **历史详情强平价/破产价精度候选错配。**字段展示用了 quote display precision 而非市场价格 precision；需要根据接口 schema 定性，币本位尤其应确认。
5. **`coinPrecision` 的语义容易误用。**它只适合作为结算币金额快捷精度；若字段是价格、基础币数量、百分比，直接复用可能不合理。已发现历史价格路径和部分组件混用候选。
6. **legacy `MSXUnitHelper` 使用 `double` 返回换算值，而新主链多使用 Decimal。**这不仅是小数位显示不统一，也存在二进制浮点舍入风险；涉及金额/下单的调用链应优先确认是否仍被使用。
7. **默认值差异。**例如平仓利润详情的 `coinPrecision` 缺失回退 8 位，而其它组件常回退 2 位或直接取模型字段（默认 0）。市场配置缺失时，同一币对可能出现 0、2、8 位不同回退结果。

## 7. 建议的精度规则表（供统一实现参考）

| 数值语义 | 建议精度来源 | 适用币本位 | 适用 U 本位 |
| --- | --- | --- | --- |
| 市场价格、触发价、强平价、破产价 | `pricePrecision`；合法性另校验 `minStepPrice` | quote 计价价格精度 | quote 计价价格精度 |
| 合约张数输入/新订单提交 | 整数张规则（精度 0、步长 1）及 `minQty` 下限 | 相同 | 相同 |
| 后台张数回显 | 保留接口原始 Decimal 字符串；不据此放开提交规则 | 相同 | 相同 |
| 基础币数量 | 明确按市场数量规则或单位精度字段；确认是否为 `parPrecision` | 通常涉及标的币 | 基础币 |
| 结算币金额（余额、保证金、PnL、费用） | 结算币对应 display precision | `baseCoinDisplayPrecision` | `quoteCoinDisplayPrecision` |
| 名义价值 | 按其计价币 display precision | 通常 base/结算币口径，按接口定义 | quote display precision |
| 百分比、ROI、保证金率 | 统一产品百分比精度（当前常见 2 位，逐项确认） | 相同 | 相同 |
| 盘口每档数量 | 明确 WS 原始单位及深度显示 precision，不借用下单步长 | 单独规则 | 单独规则 |

## 8. 建议后续整改优先级

1. 先确认后台 schema：`baseCoinDisplayPrecision`、`quoteCoinDisplayPrecision`、`quantityPrecision`、`minQty` 的单位/含义，以及历史强平价字段单位。
2. 建立按数值语义命名的统一入口，例如价格精度、结算金额精度、基础币数量精度、订单张数精度；逐步替换含义不清的 `coinPrecision` 直接调用。
3. 明确 `amount` 币数量精度究竟是 `parPrecision`、`minQty` 派生位数还是市场币种数量精度，并覆盖面值 >=1、小数面值、非整数量最小值市场。
4. 盘点并收敛 `MSXUnitHelper.contUnitPrecision` 与 `MSXFuturesDataCenter.getCountPrecision` 的实际调用。不要只统一格式化位数，还需维持接口整张提交约束。
5. 为缺失市场配置制定一致、安全的回退策略；避免相同字段按页面回退到 0、2、8 不同位数。
6. 核实 legacy `double` 换算调用，交易相关路径尽量统一 Decimal。
7. 修正确认属于价格的字段精度后，为该业务行为补充相应 Flutter 单测并运行项目锁定 SDK 验证。

## 9. 主要代码依据

- `lib/msx_futures/msx_models/msx_futures_symbol_model.dart`：精度字段、`coinPrecision`、`parPrecision`。
- `lib/msx_futures/msx_core/msx_futures_data_center.dart`：当前单位 `getCountPrecision`、张数与显示单位转换。
- `lib/msx_futures/msx_unit_helper.dart`：旧/辅助精度规则和单位换算。
- `lib/msx_futures/msx_math/msx_futures_unit.dart`：Decimal 单位换算。
- `lib/msx_futures/msx_widgets/msx_futures_quantity_text.dart`：最小数量/价值提示格式化。
- `lib/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart`、`msx_current_tracking_cell.dart`：持仓与跟踪单展示。
- `lib/msx_futures/msx_tpsl/`、`msx_dialog/msx_stopPL_settings_form_widget.dart`：止盈止损数量、PnL 及输入。
- `lib/msx_futures/msx_dialog/msx_futures_close_profit_dialog.dart`：历史平仓金额和价格展示。
- `lib/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_order_confirm_dialog.dart`：下单确认中的金额提示。

## 10. 验证范围与限制

本盘点通过静态检索和阅读上述实现完成，未修改业务代码、未运行单测。文中将明确代码使用方式称为“当前规则”，将接口 schema 尚未确认之处称为“候选/待确认”。因此，是否属于后台配置错误或仅为产品定义，仍需服务端字段契约及产品规则确认。
