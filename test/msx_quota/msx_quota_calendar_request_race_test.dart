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
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('财报日期和筛选交错时，只保留最后一次结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final gates = <Completer<List<MSXQuotaEarningsEvent>>>[];
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add(
        '${msxQuotaEarningsStartTime(day)}/${scope.requestValue}/${release.requestValue}',
      );
      final gate = Completer<List<MSXQuotaEarningsEvent>>();
      gates.add(gate);
      return gate.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 11, 3))));
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL', '2026-11-03/ALL/ALL']);

    await tester.tap(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('favorite')));
    await tester.pump();
    expect(calls, [
      '2026-11-02/ALL/ALL',
      '2026-11-03/ALL/ALL',
      '2026-11-03/WATCH/ALL',
    ]);

    gates[0].complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧日期'),
    ]);
    gates[1].complete(const [
      MSXQuotaEarningsEvent(displayName: 'MID', name: '旧筛选'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);
    expect(find.text('MID'), findsNothing);

    gates[2].complete(const [
      MSXQuotaEarningsEvent(displayName: 'NEW', name: '新结果'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
    expect(find.text('MID'), findsNothing);
  });

  testWidgets('派息日期和范围交错时，只保留最后一次结果', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final gates = <Completer<List<MSXQuotaDividendEvent>>>[];
    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add('${msxQuotaEarningsStartTime(day)}/${scope.requestValue}');
      final gate = Completer<List<MSXQuotaDividendEvent>>();
      gates.add(gate);
      return gate.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);

    await tester.tap(find.byKey(MSXQuotaDividendCalendarPage.scopeKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(MSXPopupFilter.itemKey('holding')));
    await tester.pump();
    expect(calls, ['2026-11-02/ALL', '2026-11-02/POSITION']);

    await tester.tap(find.byKey(MSXCalendar.dayKey(DateTime(2026, 11, 3))));
    await tester.pump();
    expect(calls.last, '2026-11-03/POSITION');

    gates[0].complete(const [
      MSXQuotaDividendEvent(displayName: 'OLD', name: '旧范围'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);

    gates[2].complete(const [
      MSXQuotaDividendEvent(displayName: 'NEW', name: '新日期'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);

    gates[1].complete(const [
      MSXQuotaDividendEvent(displayName: 'MID', name: '旧日期'),
    ]);
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('MID'), findsNothing);
  });

  testWidgets('财报和派息加载中切语言，旧请求结果被丢掉', (tester) async {
    final earningsGates = <Completer<List<MSXQuotaEarningsEvent>>>[];
    var earningsCalls = 0;
    final earnings = ScriptedEarningsSource((day, scope, release) {
      earningsCalls += 1;
      final gate = Completer<List<MSXQuotaEarningsEvent>>();
      earningsGates.add(gate);
      return gate.future;
    });
    final dividendGates = <Completer<List<MSXQuotaDividendEvent>>>[];
    var dividendCalls = 0;
    final dividend = _DividendSource((day, scope) {
      dividendCalls += 1;
      final gate = Completer<List<MSXQuotaDividendEvent>>();
      dividendGates.add(gate);
      return gate.future;
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: earnings,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(earningsCalls, 1);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(earningsCalls, 2);
    earningsGates[0].complete(const [
      MSXQuotaEarningsEvent(displayName: 'OLD', name: '旧语言'),
    ]);
    await tester.pump();
    expect(find.text('OLD'), findsNothing);
    earningsGates[1].complete(const [
      MSXQuotaEarningsEvent(displayName: 'NEW', name: '新语言'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: dividend,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(dividendCalls, 1);
    eventBus.fire(MSXLanChangeNotify());
    await tester.pump();
    expect(dividendCalls, 2);
    dividendGates[1].complete(const [
      MSXQuotaDividendEvent(displayName: 'NEW', name: '新语言'),
    ]);
    dividendGates[0].complete(const [
      MSXQuotaDividendEvent(displayName: 'OLD', name: '旧语言'),
    ]);
    await tester.pump();
    await tester.pump();
    expect(find.text('NEW'), findsOneWidget);
    expect(find.text('OLD'), findsNothing);
    expect(tester.takeException(), isNull);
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
