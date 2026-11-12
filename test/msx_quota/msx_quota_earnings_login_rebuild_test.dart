import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('父组件重建改变登录态才重拉，相同状态和再次登录不恢复筛选', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = false;
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add(
        '${msxQuotaEarningsStartTime(day)}/${scope.requestValue}/${release.requestValue}',
      );
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    Widget page() {
      return earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);

    // 回调变了但父组件没重建时，didUpdateWidget 不会跑。
    loggedIn = true;
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL', '2026-11-02/ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '发布时间');

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL', '2026-11-02/ALL/ALL']);

    await _pick(tester, MSXQuotaEarningsCalendarPage.scopeKey, 'favorite');
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'preMarket');
    expect(calls.last, '2026-11-02/WATCH/PRE_MARKET');

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/WATCH/PRE_MARKET');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '自选');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '盘前');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');

    loggedIn = true;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '发布时间');
  });

  testWidgets('重建退出后持仓、盘后和盘中都回到 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = true;
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page() {
      return earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    await _pick(tester, MSXQuotaEarningsCalendarPage.scopeKey, 'holding');
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'afterHours');
    expect(calls.last, 'POSITION/AFTER_HOURS');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, 'ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);

    loggedIn = true;
    await tester.pumpWidget(page());
    await tester.pump();
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'regular');
    expect(calls.last, 'ALL/REGULAR');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, 'ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
  });

  testWidgets('本地财报在重建退出后不再按自选和盘前过滤', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = true;
    const events = [
      MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        session: MSXQuotaEarningsSession.preMarket,
        watched: true,
      ),
      MSXQuotaEarningsEvent(
        displayName: 'MSFT',
        name: '微软',
        session: MSXQuotaEarningsSession.afterHours,
      ),
    ];
    Widget page() {
      return earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          events: events,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    await _pick(tester, MSXQuotaEarningsCalendarPage.scopeKey, 'favorite');
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'preMarket');
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(find.text('MSFT'), findsNothing);

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
  });

  testWidgets('未注入回调时重建才读取登录态，更换 now 不改已选日期', (tester) async {
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = null);
    MSXUserInfoCase().setUserInfoCase = null;

    var now = DateTime(2026, 11, 2, 12);
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add(
        '${msxQuotaEarningsStartTime(day)}/${scope.requestValue}/${release.requestValue}',
      );
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page() {
      return earningsTestHost(
        MSXQuotaEarningsCalendarPage(
          now: () => now,
          source: source,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);

    // 内存登录态变了，父组件不重建时页面仍按旧状态。
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL', '2026-11-02/ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');

    now = DateTime(2026, 11, 3, 12);
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL', '2026-11-02/ALL/ALL']);
    expect(find.textContaining('11/2'), findsOneWidget);
    expect(find.textContaining('11/3'), findsNothing);

    MSXUserInfoCase().setUserInfoCase = null;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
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
