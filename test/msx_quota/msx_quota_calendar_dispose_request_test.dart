import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_widgets/msx_calendar.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('财报日历销毁后忽略在途结果、失败和语言事件', (tester) async {
    final first = Completer<List<MSXQuotaEarningsEvent>>();
    final second = Completer<List<MSXQuotaEarningsEvent>>();
    var calls = 0;
    final source = ScriptedEarningsSource((day, scope, release) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
        ),
      ),
    );
    await tester.pump();
    expect(calls, 1);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 11, 3))));
    await tester.pump();
    expect(calls, 2);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();
    expect(calls, 2);

    first.complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧数据'),
    ]);
    second.completeError(StateError('offline'));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
  });

  testWidgets('派息日历销毁后忽略在途结果、失败和语言事件', (tester) async {
    final first = Completer<List<MSXQuotaDividendEvent>>();
    final second = Completer<List<MSXQuotaDividendEvent>>();
    var calls = 0;
    final source = _DividendSource((day, scope) {
      calls += 1;
      return calls == 1 ? first.future : second.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
        ),
      ),
    );
    await tester.pump();
    expect(calls, 1);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 11, 3))));
    await tester.pump();
    expect(calls, 2);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    await tester.pump();
    expect(calls, 2);

    first.completeError(StateError('offline'));
    second.complete(const [
      MSXQuotaDividendEvent(displayName: 'LATE', name: '晚到'),
    ]);
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(find.text('LATE'), findsNothing);
    expect(find.text('数据加载失败'), findsNothing);
  });
}

class _DividendSource implements MSXQuotaDividendSource {
  _DividendSource(this._onFetch);

  final Future<List<MSXQuotaDividendEvent>> Function(
    DateTime day,
    MSXQuotaEarningsScope scope,
  ) _onFetch;

  @override
  Future<List<MSXQuotaDividendEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
  }) {
    return _onFetch(day, scope);
  }
}
