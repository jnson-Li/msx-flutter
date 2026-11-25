import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_record.dart';

/// 资金记录「公司行动」Tab 的测试夹具，数据口径对应设计稿。
///
/// 只给单测使用，不属于生产代码；页面数据来自 C-5 接口。
class MSXCorporateActionRecordFixture {
  MSXCorporateActionRecordFixture._();

  /// 设计稿同款三条：两条现金派息 + 一条碎股补偿，时间均为 2026-10-06 08:52:03（本地时区）。
  static List<MSXCorporateActionRecord> records() {
    final time = DateTime(2026, 10, 6, 8, 52, 3).millisecondsSinceEpoch;
    return [
      MSXCorporateActionRecord(
        id: 'mock-ca-1',
        symbol: 'APPL',
        kind: MSXCorporateActionRecordKind.cashDividend,
        amount: '0.02400000',
        currency: 'USDT',
        timestamp: time,
        status: MSXCorporateActionRecordStatus.completed,
      ),
      MSXCorporateActionRecord(
        id: 'mock-ca-2',
        symbol: 'APPL',
        kind: MSXCorporateActionRecordKind.cashDividend,
        amount: '0.02400000',
        currency: 'USDT',
        timestamp: time,
        status: MSXCorporateActionRecordStatus.completed,
      ),
      MSXCorporateActionRecord(
        id: 'mock-ca-3',
        symbol: 'APPL',
        kind: MSXCorporateActionRecordKind.fractionalCompensation,
        amount: '0.02400000',
        currency: 'USDT',
        timestamp: time,
        status: MSXCorporateActionRecordStatus.completed,
      ),
    ];
  }
}
