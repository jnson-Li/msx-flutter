import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

void main() {
  const earnings = [
    MSXQuotaEarningsEvent(
      displayName: 'AAPL',
      name: '苹果',
      session: MSXQuotaEarningsSession.preMarket,
      watched: true,
      holding: true,
    ),
    MSXQuotaEarningsEvent(
      displayName: 'MSFT',
      name: '微软',
      session: MSXQuotaEarningsSession.regular,
      holding: true,
    ),
    MSXQuotaEarningsEvent(
      displayName: 'NVDA',
      name: '英伟达',
      session: MSXQuotaEarningsSession.afterHours,
      watched: true,
    ),
    MSXQuotaEarningsEvent(
      displayName: 'TBD',
      name: '待定',
      session: MSXQuotaEarningsSession.pending,
    ),
    MSXQuotaEarningsEvent(displayName: 'NONE', name: '无时段'),
  ];

  test('财报截断覆盖空上限、零上限、持仓和时段互斥', () {
    final unlimited = msxQuotaEarningsSlice(
      events: earnings,
      scope: MSXQuotaEarningsScope.all,
      release: MSXQuotaEarningsRelease.all,
    );
    expect(unlimited.visible, hasLength(5));
    expect(unlimited.total, 5);
    expect(unlimited.hasMore, isFalse);

    final exact = msxQuotaEarningsSlice(
      events: earnings,
      scope: MSXQuotaEarningsScope.all,
      release: MSXQuotaEarningsRelease.all,
      limit: 5,
    );
    expect(exact.visible, hasLength(5));
    expect(exact.hasMore, isFalse);

    final none = msxQuotaEarningsSlice(
      events: earnings,
      scope: MSXQuotaEarningsScope.all,
      release: MSXQuotaEarningsRelease.all,
      limit: 0,
    );
    expect(none.visible, isEmpty);
    expect(none.total, 5);
    expect(none.hasMore, isTrue);

    final empty = msxQuotaEarningsSlice(
      events: const [],
      scope: MSXQuotaEarningsScope.holding,
      release: MSXQuotaEarningsRelease.regular,
      limit: 0,
    );
    expect(empty.visible, isEmpty);
    expect(empty.total, 0);
    expect(empty.hasMore, isFalse);

    final holding = msxQuotaEarningsSlice(
      events: earnings,
      scope: MSXQuotaEarningsScope.holding,
      release: MSXQuotaEarningsRelease.all,
    );
    expect(holding.visible.map((event) => event.symbol), ['AAPL', 'MSFT']);

    expect(
      _symbols(MSXQuotaEarningsRelease.preMarket),
      ['AAPL'],
    );
    expect(_symbols(MSXQuotaEarningsRelease.regular), ['MSFT']);
    expect(_symbols(MSXQuotaEarningsRelease.afterHours), ['NVDA']);
    expect(_symbols(MSXQuotaEarningsRelease.all), [
      'AAPL',
      'MSFT',
      'NVDA',
      'TBD',
      'NONE',
    ]);
  });

  test('派息截断覆盖空上限、零上限和持仓', () {
    const events = [
      MSXQuotaDividendEvent(
        displayName: 'AAPL',
        name: '苹果',
        watched: true,
        holding: true,
      ),
      MSXQuotaDividendEvent(displayName: 'MSFT', name: '微软', holding: true),
      MSXQuotaDividendEvent(displayName: 'NVDA', name: '英伟达', watched: true),
      MSXQuotaDividendEvent(displayName: 'NONE', name: '无标签'),
    ];

    final unlimited = msxQuotaDividendSlice(
      events: events,
      scope: MSXQuotaEarningsScope.all,
    );
    expect(unlimited.total, 4);
    expect(unlimited.hasMore, isFalse);

    final exact = msxQuotaDividendSlice(
      events: events,
      scope: MSXQuotaEarningsScope.all,
      limit: 4,
    );
    expect(exact.visible, hasLength(4));
    expect(exact.hasMore, isFalse);

    final none = msxQuotaDividendSlice(
      events: events,
      scope: MSXQuotaEarningsScope.favorite,
      limit: 0,
    );
    expect(none.visible, isEmpty);
    expect(none.total, 2);
    expect(none.hasMore, isTrue);

    final holding = msxQuotaDividendSlice(
      events: events,
      scope: MSXQuotaEarningsScope.holding,
    );
    expect(holding.visible.map((event) => event.symbol), ['AAPL', 'MSFT']);
    expect(holding.hasMore, isFalse);

    final empty = msxQuotaDividendSlice(
      events: const [],
      scope: MSXQuotaEarningsScope.holding,
      limit: 0,
    );
    expect(empty.total, 0);
    expect(empty.hasMore, isFalse);
  });
}

List<String> _symbols(MSXQuotaEarningsRelease release) {
  return msxQuotaEarningsSlice(
    events: const [
      MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.preMarket,
        watched: true,
        holding: true,
      ),
      MSXQuotaEarningsEvent(
        displayName: 'MSFT',
        name: '微软',
        session: MSXQuotaEarningsSession.regular,
        holding: true,
      ),
      MSXQuotaEarningsEvent(
        displayName: 'NVDA',
        name: '英伟达',
        session: MSXQuotaEarningsSession.afterHours,
        watched: true,
      ),
      MSXQuotaEarningsEvent(
        displayName: 'TBD',
        name: '待定',
        session: MSXQuotaEarningsSession.pending,
      ),
      MSXQuotaEarningsEvent(displayName: 'NONE', name: '无时段'),
    ],
    scope: MSXQuotaEarningsScope.all,
    release: release,
  ).visible.map((event) => event.symbol).toList();
}
