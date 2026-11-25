/// 公司行动类型。
enum MSXCorporateActionType {
  /// 拆股
  split,

  /// 合股
  reverseSplit,

  /// 现金派息
  cashDividend,
}

/// 公司行动的状态，决定右上角标签文案和颜色。
enum MSXCorporateActionStatus {
  /// 执行中（橙色）
  executing,

  /// 待派息（灰色）
  pendingDividend,

  /// 处理中（红色）
  processing,

  /// 已完成（绿色，已结束列表）
  completed,

  /// 已取消（灰色，已结束列表）
  cancelled,
}

/// 公司行动被取消的原因，由页面按语言展示对应说明文案。
enum MSXCorporateActionCancelReason {
  /// 上游公司行动取消，本次不再派发
  upstreamCancelled,
}

/// 底部提示条的语义，决定底色和文字色。
enum MSXCorporateActionNoteTone {
  /// 橙色提示
  warning,

  /// 中性提示
  neutral,

  /// 红色提示
  error,
}

/// 公司行动的一条记录，同时用于「进行中」「已结束」列表和详情页。
///
/// 数值字段保持后端原始字符串（比例、股数、金额），展示时再拼接单位，避免浮点误差。
/// 时间字段使用美东时区已格式化文本由页面层负责，这里只保存原始值。
class MSXCorporateActionItem {
  const MSXCorporateActionItem({
    required this.id,
    required this.companyName,
    required this.symbol,
    required this.type,
    required this.status,
    this.ratio,
    this.suspendWindow,
    this.snapshotShares,
    this.dividendPerShare,
    this.originalPayDate,
    this.noteTone = MSXCorporateActionNoteTone.neutral,
    this.positionBefore,
    this.positionAfter,
    this.expectedPayout,
    this.expectedPayoutCurrency,
    this.expectedArrivalDate,
    this.endDate,
    this.resultSharesBefore,
    this.resultSharesAfter,
    this.fractionalCompensation,
    this.fractionalCompensationCurrency,
    this.actualPayout,
    this.actualPayoutCurrency,
    this.withholdingTaxPercent,
    this.cancelReason,
    this.detail,
  });

  final String id;

  /// 公司中文名，例如「苹果」
  final String companyName;

  /// 股票代码，例如「AAPL」（展示时追加 `.M` 后缀）
  final String symbol;

  final MSXCorporateActionType type;

  final MSXCorporateActionStatus status;

  /// 拆合股比例，例如「1:10」
  final String? ratio;

  /// 停牌窗口（美东），例如「2026-10-06 04:00 - 09:00」，缺失的一端为「—」；
  /// 不含 `ET` 后缀，由展示处追加
  final String? suspendWindow;

  /// 快照持仓（股），原始字符串
  final String? snapshotShares;

  /// 每股派息（USD），原始字符串
  final String? dividendPerShare;

  /// 原定派息日，例如「2026-10-06」
  final String? originalPayDate;

  final MSXCorporateActionNoteTone noteTone;

  /// 持仓变动：变动前股数
  final String? positionBefore;

  /// 持仓变动：变动后股数
  final String? positionAfter;

  /// 预计实发金额，原始字符串
  final String? expectedPayout;

  final String? expectedPayoutCurrency;

  /// 预计到账日，例如「10-15」
  final String? expectedArrivalDate;

  // ---------------- 已结束列表专用字段 ----------------

  /// 结束日期，例如「2026-10-06」
  final String? endDate;

  /// 拆合股的持仓变动结果：变动前股数（原始字符串，保留 4 位小数）
  final String? resultSharesBefore;

  /// 拆合股的持仓变动结果：变动后股数
  final String? resultSharesAfter;

  /// 合股碎股补偿金额（不含正负号，原始字符串）
  final String? fractionalCompensation;

  /// 碎股补偿币种
  final String? fractionalCompensationCurrency;

  /// 现金派息实发金额（不含正负号，原始字符串）
  final String? actualPayout;

  /// 实发币种
  final String? actualPayoutCurrency;

  /// 预扣税比例的整数百分比文本，例如「30」表示已扣 30% 预扣税；为空表示不展示
  final String? withholdingTaxPercent;

  /// 已取消记录的原因，说明文案由本地化资源提供，模型不保存展示文本
  final MSXCorporateActionCancelReason? cancelReason;

  /// 详情页展示的数据；与列表字段独立，没有详情时点击进入详情页只展示已有的基础信息。
  final MSXCorporateActionDetail? detail;
}

/// 公司行动详情页专用数据。
///
/// 详情和列表的展示口径不同（例如列表的「变动结果」在详情里拆成变动前、变动后两行），
/// 所以不复用列表字段，由接口单独返回。数值全部保持后端原始字符串。
class MSXCorporateActionDetail {
  const MSXCorporateActionDetail({
    this.snapshotTime,
    this.sharesBefore,
    this.sharesAfter,
    this.avgCostBefore,
    this.avgCostAfter,
    this.exDate,
    this.suspendWindow,
    this.wholeSharesAfter,
    this.fractionalShares,
    this.fractionalReferencePrice,
    this.fractionalCompensation,
    this.fractionalCompensationCurrency,
    this.snapshotShares,
    this.dividendPerShare,
    this.grossDividend,
    this.withholdingTaxAmount,
    this.expectedPayout,
    this.expectedPayoutCurrency,
    this.payDate,
    this.arrivedAt,
  });

  /// 快照时间（美东），例如「2026-10-13 04:00」
  final String? snapshotTime;

  /// 拆合股变动前股数
  final String? sharesBefore;

  /// 拆股变动后股数
  final String? sharesAfter;

  /// 拆股前的持仓均价（USD）
  final String? avgCostBefore;

  /// 拆股后调整的持仓均价（USD）
  final String? avgCostAfter;

  /// 除权（除息）日（美东），例如「2026-10-13」
  final String? exDate;

  /// 停牌窗口（美东），格式同 [MSXCorporateActionItem.suspendWindow]
  final String? suspendWindow;

  /// 合股后的整股数
  final String? wholeSharesAfter;

  /// 合股产生的碎股数
  final String? fractionalShares;

  /// 碎股参考价（USD）
  final String? fractionalReferencePrice;

  /// 碎股补偿金额（不含正负号）及币种
  final String? fractionalCompensation;
  final String? fractionalCompensationCurrency;

  /// 现金派息快照股数
  final String? snapshotShares;

  /// 每股派息（USD）
  final String? dividendPerShare;

  /// 应得毛额（USD）
  final String? grossDividend;

  /// 预扣税金额（USD，不含负号）
  final String? withholdingTaxAmount;

  /// 预计实发金额（不含正负号）及币种
  final String? expectedPayout;
  final String? expectedPayoutCurrency;

  /// 派息日（美东），例如「2026-10-15」
  final String? payDate;

  /// 实际到账时间；仅已完成的现金派息有值
  final String? arrivedAt;
}
