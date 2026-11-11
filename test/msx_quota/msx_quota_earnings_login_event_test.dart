import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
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

  testWidgets('未注入登录态时，登录事件展示两个筛选，相同状态不重拉，退出回到 ALL', (tester) async {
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
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
        ),
      ),
    );
    await tester.pump();

    expect(calls, ['ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();

    expect(calls, ['ALL/ALL', 'ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '发布时间');

    await _pick(tester, MSXQuotaEarningsCalendarPage.scopeKey, 'favorite');
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'preMarket');
    expect(calls.last, 'WATCH/PRE_MARKET');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '自选');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '盘前');
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    // 登录状态没变时忽略，避免重复请求。toLoginPage 不参与判断。
    final beforeSame = calls.length;
    _emitLogin(true, toLoginPage: true);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeSame);
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '自选');

    _emitLogin(false);
    await tester.pump();
    await tester.pump();

    expect(calls.last, 'ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);

    final beforeLogout = calls.length;
    _emitLogin(false, toLoginPage: false);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeLogout);

    // 再次登录不恢复退出前的自选和盘前。
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls.last, 'ALL/ALL');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '发布时间');
  });

  testWidgets('已登录时重复登录不重拉，退出后持仓和盘后都回到 ALL', (tester) async {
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
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
        ),
      ),
    );
    await tester.pump();

    expect(calls, ['ALL/ALL']);
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '发布时间');

    final beforeSame = calls.length;
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeSame);

    await _pick(tester, MSXQuotaEarningsCalendarPage.scopeKey, 'holding');
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'afterHours');
    expect(calls.last, 'POSITION/AFTER_HOURS');

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.last, 'ALL/ALL');
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
  });

  testWidgets('财报日历销毁后登录事件不再请求', (tester) async {
    final calls = <String>[];
    final source = ScriptedEarningsSource((day, scope, release) {
      calls.add('${scope.requestValue}/${release.requestValue}');
      return Future.value(const []);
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
    expect(calls, ['ALL/ALL']);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    _emitLogin(true);
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls, ['ALL/ALL']);
  });

  testWidgets('注入登录回调后不订阅登录事件', (tester) async {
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
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => false,
        ),
      ),
    );
    await tester.pump();
    expect(calls, ['ALL/ALL']);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls, ['ALL/ALL']);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsCalendarPage.releaseKey), findsNothing);
  });

  testWidgets('注入已登录回调后，退出事件不收起筛选也不重拉', (tester) async {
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
        MSXQuotaEarningsCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    await _pick(tester, MSXQuotaEarningsCalendarPage.releaseKey, 'regular');
    expect(calls.last, 'ALL/REGULAR');

    final before = calls.length;
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.length, before);
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.scopeKey), '范围');
    expect(_chipText(tester, MSXQuotaEarningsCalendarPage.releaseKey), '盘中');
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
