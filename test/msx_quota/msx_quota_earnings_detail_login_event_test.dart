import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  setUp(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  testWidgets('财报详情未登录时丢掉入口筛选，登录事件按 ALL 请求', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add(
        '${msxQuotaEarningsStartTime(day)}/${scope.requestValue}/${release.requestValue}',
      );
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.preMarket,
          source: source,
        ),
      ),
    );
    await tester.pump();

    // 详情不在首帧请求。未登录即使入口是自选和盘前，也不展示筛选。
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );

    _emitLogin(true);
    await tester.pump();
    await tester.pump();

    expect(calls, ['2026-11-02/ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '发布时间',
    );

    await _pick(tester, MSXQuotaEarningsFilterBar.defaultScopeKey, 'favorite');
    await _pick(
      tester,
      MSXQuotaEarningsFilterBar.defaultReleaseKey,
      'preMarket',
    );
    expect(calls.last, '2026-11-02/WATCH/PRE_MARKET');

    final beforeSame = calls.length;
    _emitLogin(true, toLoginPage: true);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeSame);

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);

    final beforeLogout = calls.length;
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeLogout);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL/ALL');
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '发布时间',
    );
  });

  testWidgets('财报详情已登录时保留入口筛选，退出后持仓和盘后回到 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');

    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.holding,
          release: MSXQuotaEarningsRelease.afterHours,
          source: source,
        ),
      ),
    );
    await tester.pump();

    expect(calls, isEmpty);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '持仓');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '盘后',
    );

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls, isEmpty);

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls, ['ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );
  });

  testWidgets('财报详情没有数据源时，登录事件只切换筛选', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(
              displayName: 'AAPL',
              name: '苹果',
              watched: true,
            ),
            MSXQuotaEarningsEvent(displayName: 'MSFT', name: '微软'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.preMarket,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
  });

  testWidgets('财报详情销毁后登录事件不再请求', (tester) async {
    final calls = <int>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add(1);
      return Future.value(const []);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.all,
          release: MSXQuotaEarningsRelease.all,
          source: source,
        ),
      ),
    );
    await tester.pump();
    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    _emitLogin(true);
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls, isEmpty);
  });

  testWidgets('财报详情注入登录回调后不订阅登录事件', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return Future.value(const [
        MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.regular,
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(calls, isEmpty);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '自选');
    expect(
        _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey), '盘中');

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls, isEmpty);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '自选');
    expect(
        _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey), '盘中');
  });

  testWidgets('财报详情注入未登录回调后，登录事件不展示筛选', (tester) async {
    final calls = <int>[];
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.preMarket,
          source: ScriptedEarningsSource((day, scope, release) {
            calls.add(1);
            return Future.value(const []);
          }),
          isLoggedIn: () => false,
        ),
      ),
    );
    await tester.pump();
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );
  });
}

void _emitLogin(bool loggedIn, {bool? toLoginPage}) {
  MSXUserInfoCase().setUserInfoCase =
      loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
  eventBus.fire(
    MSXUserLoginStatusEvent(isLogin: loggedIn, toLoginPage: toLoginPage),
  );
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
