import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('父组件重建改变登录态才重拉派息范围，再次登录不恢复自选', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = false;
    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add('${msxQuotaEarningsStartTime(day)}/${scope.requestValue}');
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page() {
      return earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    loggedIn = true;
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL', '2026-11-02/ALL']);
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL', '2026-11-02/ALL']);

    await _pick(tester, MSXQuotaDividendCalendarPage.scopeKey, 'favorite');
    expect(calls.last, '2026-11-02/WATCH');
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/WATCH');
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '自选');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    loggedIn = true;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '范围');
  });

  testWidgets('重建退出后持仓回到 ALL，本地列表不再按自选过滤', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = true;
    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add(scope.requestValue);
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget remote() {
      return earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(remote());
    await tester.pump();
    await _pick(tester, MSXQuotaDividendCalendarPage.scopeKey, 'holding');
    expect(calls.last, 'POSITION');
    expect(find.text('发布时间'), findsNothing);

    loggedIn = false;
    await tester.pumpWidget(remote());
    await tester.pump();
    expect(calls.last, 'ALL');
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);

    loggedIn = true;
    const events = [
      MSXQuotaDividendEvent(
        displayName: 'AAPL',
        name: '苹果',
        watched: true,
      ),
      MSXQuotaDividendEvent(displayName: 'MSFT', name: '微软'),
    ];
    Widget local() {
      return earningsTestHost(
        MSXQuotaDividendCalendarPage(
          events: events,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(local());
    await tester.pumpAndSettle();
    await _pick(tester, MSXQuotaDividendCalendarPage.scopeKey, 'favorite');
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsNothing);

    loggedIn = false;
    await tester.pumpWidget(local());
    await tester.pump();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息日历未注入回调时重建才读取登录态，更换 now 不改已选日期', (tester) async {
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = null);
    MSXUserInfoCase().setUserInfoCase = null;

    var now = DateTime(2026, 11, 2, 12);
    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add('${msxQuotaEarningsStartTime(day)}/${scope.requestValue}');
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page() {
      return earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => now,
          source: source,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);

    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL', '2026-11-02/ALL']);
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);

    now = DateTime(2026, 11, 3, 12);
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL', '2026-11-02/ALL']);
    expect(find.textContaining('11/2'), findsOneWidget);
    expect(find.textContaining('11/3'), findsNothing);

    MSXUserInfoCase().setUserInfoCase = null;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.textContaining('11/3'), findsNothing);
  });
}

Future<void> _pick(WidgetTester tester, Key key, String id) async {
  await tester.tap(find.byKey(key));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(MSXPopupFilter.itemKey(id)));
  await tester.pump();
  await tester.pump();
}

String _chipText(WidgetTester tester, Key key) {
  return tester
      .widget<Text>(
          find.descendant(of: find.byKey(key), matching: find.byType(Text)))
      .data!;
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
