import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('财报详情重建改变登录态才请求，不恢复入口筛选', (tester) async {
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
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.preMarket,
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );

    loggedIn = true;
    await tester.pump();
    expect(calls, isEmpty);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '发布时间',
    );

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL/ALL']);

    await _pick(tester, MSXQuotaEarningsFilterBar.defaultScopeKey, 'holding');
    await _pick(
      tester,
      MSXQuotaEarningsFilterBar.defaultReleaseKey,
      'afterHours',
    );
    expect(calls.last, '2026-11-02/POSITION/AFTER_HOURS');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );

    loggedIn = true;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '发布时间',
    );
  });

  testWidgets('财报详情登录态不变时换日期不重拉，退出才按新日期请求', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    var loggedIn = true;
    var day = DateTime(2026, 11, 2);
    final calls = <String>[];
    final source = ScriptedEarningsSource((requestDay, scope, release) {
      calls.add(
        '${msxQuotaEarningsStartTime(requestDay)}/${scope.requestValue}/${release.requestValue}',
      );
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page({
      MSXQuotaEarningsScope scope = MSXQuotaEarningsScope.holding,
      MSXQuotaEarningsRelease release = MSXQuotaEarningsRelease.preMarket,
    }) {
      return earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: day,
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: scope,
          release: release,
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, isEmpty);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '持仓');
    expect(
        _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey), '盘前');

    day = DateTime(2026, 11, 3);
    await tester.pumpWidget(
      page(
        scope: MSXQuotaEarningsScope.all,
        release: MSXQuotaEarningsRelease.regular,
      ),
    );
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.textContaining('11/3'), findsOneWidget);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '持仓');
    expect(
        _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey), '盘前');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-03/ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );
  });

  testWidgets('财报详情没有数据源时重建退出取消本地筛选，未注入回调时重建才请求', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = null);
    MSXUserInfoCase().setUserInfoCase = null;

    var loggedIn = true;
    const events = [
      MSXQuotaEarningsEvent(
        displayName: 'AAPL',
        name: '苹果',
        watched: true,
      ),
      MSXQuotaEarningsEvent(displayName: 'MSFT', name: '微软'),
    ];
    Widget local() {
      return earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: events,
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.all,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(local());
    await tester.pumpAndSettle();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsNothing);

    loggedIn = false;
    await tester.pump();
    expect(find.text('MSFT'), findsNothing);

    await tester.pumpWidget(local());
    await tester.pump();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);

    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget remote() {
      return earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.regular,
          source: source,
        ),
      );
    }

    await tester.pumpWidget(remote());
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);

    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    await tester.pump();
    expect(calls, isEmpty);

    await tester.pumpWidget(remote());
    await tester.pump();
    expect(calls, ['ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '发布时间',
    );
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
