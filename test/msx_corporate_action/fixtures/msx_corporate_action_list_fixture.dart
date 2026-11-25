import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_item.dart';

/// 公司行动主页「进行中」「已结束」列表及详情的测试夹具，数据口径对应设计稿。
///
/// 只给单测使用，不属于生产代码；页面数据来自 C-1 / C-2 接口。
class MSXCorporateActionListFixture {
  MSXCorporateActionListFixture._();

  /// 设计稿同款三条：苹果拆股执行中、微软待派息、英伟达派息处理中。
  static List<MSXCorporateActionItem> ongoing() {
    return const [
      MSXCorporateActionItem(
        id: 'mock-ongoing-1',
        companyName: '苹果',
        symbol: 'AAPL',
        type: MSXCorporateActionType.split,
        status: MSXCorporateActionStatus.executing,
        ratio: '1:10',
        suspendWindow: '2026-10-06 04:00 - 09:00',
        noteTone: MSXCorporateActionNoteTone.warning,
        positionBefore: '10',
        positionAfter: '100',
        // 详情：与设计稿「拆股」详情同口径，进行中尚未完成但已知调整方案
        detail: MSXCorporateActionDetail(
          snapshotTime: '2026-10-06 04:00',
          sharesBefore: '10.0000',
          sharesAfter: '100.0000',
          avgCostBefore: '200.00',
          avgCostAfter: '20.00',
          exDate: '2026-10-06',
          suspendWindow: '2026-10-06 04:00 - 09:00',
        ),
      ),
      MSXCorporateActionItem(
        id: 'mock-ongoing-2',
        companyName: '微软',
        symbol: 'MSFT',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.pendingDividend,
        snapshotShares: '100',
        dividendPerShare: '0.25',
        noteTone: MSXCorporateActionNoteTone.neutral,
        expectedPayout: '175.00',
        expectedPayoutCurrency: 'USDT',
        expectedArrivalDate: '10-15',
        withholdingTaxPercent: '30',
        // 详情：设计稿「待派息」详情的数值口径（1,000 股、每股 $0.25、预扣 30%）
        detail: MSXCorporateActionDetail(
          snapshotShares: '1000.0000',
          dividendPerShare: '0.25',
          grossDividend: '250.00',
          withholdingTaxAmount: '75.00',
          expectedPayout: '175.0000',
          expectedPayoutCurrency: 'USDT',
          exDate: '2026-10-06',
          payDate: '2026-10-15',
        ),
      ),
      MSXCorporateActionItem(
        id: 'mock-ongoing-3',
        companyName: '英伟达',
        symbol: 'NVDA',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.processing,
        originalPayDate: '2026-10-06',
        noteTone: MSXCorporateActionNoteTone.error,
        withholdingTaxPercent: '30',
        detail: MSXCorporateActionDetail(
          snapshotShares: '100.0000',
          dividendPerShare: '0.10',
          grossDividend: '10.00',
          withholdingTaxAmount: '3.00',
          expectedPayout: '7.0000',
          expectedPayoutCurrency: 'USDT',
          exDate: '2026-10-05',
          payDate: '2026-10-06',
        ),
      ),
    ];
  }

  /// 「已结束」列表：设计稿同款四条，均为苹果。
  /// 拆股、合股、含预扣税的现金派息已完成，以及一条被上游取消的现金派息。
  static List<MSXCorporateActionItem> ended() {
    return const [
      MSXCorporateActionItem(
        id: 'mock-ended-1',
        companyName: '苹果',
        symbol: 'AAPL',
        type: MSXCorporateActionType.split,
        status: MSXCorporateActionStatus.completed,
        ratio: '1:10',
        endDate: '2026-10-06',
        resultSharesBefore: '10.0000',
        resultSharesAfter: '100.0000',
        // 详情：对应设计稿 9051:435821
        detail: MSXCorporateActionDetail(
          snapshotTime: '2026-10-13 04:00',
          sharesBefore: '10.0000',
          sharesAfter: '100.0000',
          avgCostBefore: '200.00',
          avgCostAfter: '20.00',
          exDate: '2026-10-13',
          suspendWindow: '2026-10-13 04:00 - 09:00',
        ),
      ),
      MSXCorporateActionItem(
        id: 'mock-ended-2',
        companyName: '苹果',
        symbol: 'AAPL',
        type: MSXCorporateActionType.reverseSplit,
        status: MSXCorporateActionStatus.completed,
        ratio: '10:1',
        endDate: '2026-10-06',
        resultSharesBefore: '15.0000',
        resultSharesAfter: '1.0000',
        fractionalCompensation: '10.00',
        fractionalCompensationCurrency: 'USDT',
        // 详情：对应设计稿 9051:436144
        detail: MSXCorporateActionDetail(
          snapshotTime: '2026-10-05 04:00',
          sharesBefore: '15.0000',
          wholeSharesAfter: '1.0000',
          fractionalShares: '0.5000',
          fractionalReferencePrice: '20.00',
          fractionalCompensation: '10.0000',
          fractionalCompensationCurrency: 'USDT',
          exDate: '2026-10-05',
        ),
      ),
      MSXCorporateActionItem(
        id: 'mock-ended-3',
        companyName: '苹果',
        symbol: 'AAPL',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.completed,
        endDate: '2026-10-06',
        actualPayout: '105.00',
        actualPayoutCurrency: 'USDT',
        withholdingTaxPercent: '30',
        // 详情：对应设计稿 9051:436568（已到账，多一行到账时间）
        detail: MSXCorporateActionDetail(
          snapshotShares: '1000.0000',
          dividendPerShare: '0.25',
          grossDividend: '250.00',
          withholdingTaxAmount: '75.00',
          expectedPayout: '175.0000',
          expectedPayoutCurrency: 'USDT',
          exDate: '2026-10-06',
          payDate: '2026-10-15',
          arrivedAt: '2026-10-15 09:05:12',
        ),
      ),
      MSXCorporateActionItem(
        id: 'mock-ended-4',
        companyName: '苹果',
        symbol: 'AAPL',
        type: MSXCorporateActionType.cashDividend,
        status: MSXCorporateActionStatus.cancelled,
        endDate: '2026-10-06',
        cancelReason: MSXCorporateActionCancelReason.upstreamCancelled,
        // 设计稿没有「已取消」的详情页，这里只放基础字段，详情页只展示已有行
        detail: MSXCorporateActionDetail(
          snapshotShares: '1000.0000',
          dividendPerShare: '0.25',
          exDate: '2026-10-06',
          payDate: '2026-10-15',
        ),
      ),
    ];
  }
}
