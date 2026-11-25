import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_data/msx_funding_history_orders.dart';

/// 公司行动记录类型：目前设计稿覆盖现金派息与碎股补偿。
enum MSXCorporateActionRecordKind {
  /// 现金派息
  cashDividend,

  /// 碎股补偿
  fractionalCompensation,
}

/// 公司行动记录状态。
enum MSXCorporateActionRecordStatus {
  /// 已完成
  completed,
}

/// 资金记录「公司行动」Tab 的单条记录。
///
/// 金额保持后端原始十进制字符串，展示时再拼接符号与币种，避免浮点误差。
class MSXCorporateActionRecord extends MSXFundingHistoryItem {
  const MSXCorporateActionRecord({
    required this.id,
    required this.symbol,
    required this.kind,
    required this.amount,
    required this.currency,
    required this.timestamp,
    required this.status,
  });

  final String id;

  /// 股票代码，例如「APPL」
  final String symbol;

  final MSXCorporateActionRecordKind kind;

  /// 后端原始金额字符串（不带正负号），例如「0.02400000」
  final String amount;

  final String currency;

  /// 记录时间，毫秒时间戳
  final int timestamp;

  final MSXCorporateActionRecordStatus status;

  @override
  String? get itemId => id;
}
