import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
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

  setUp(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  testWidgets('未注入登录态时，登录事件只展示范围，相同状态不重拉，退出回到 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    final source = _DividendSource((scope) {
      calls.add(scope.requestValue);
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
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

    expect(calls, ['ALL']);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();

    expect(calls, ['ALL', 'ALL']);
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);

    await _pick(tester, MSXQuotaDividendCalendarPage.scopeKey, 'favorite');
    expect(calls.last, 'WATCH');
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '自选');
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    // 登录状态没变时忽略。toLoginPage 不参与判断。
    final beforeSame = calls.length;
    _emitLogin(true, toLoginPage: true);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeSame);

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.last, 'ALL');
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);

    final beforeLogout = calls.length;
    _emitLogin(false, toLoginPage: false);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeLogout);

    // 再次登录不恢复退出前的自选。
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls.last, 'ALL');
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('已登录时重复登录不重拉，退出后持仓回到 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');

    final calls = <String>[];
    final source = _DividendSource((scope) {
      calls.add(scope.requestValue);
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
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
    expect(calls, ['ALL']);
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);

    final beforeSame = calls.length;
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeSame);

    await _pick(tester, MSXQuotaDividendCalendarPage.scopeKey, 'holding');
    expect(calls.last, 'POSITION');

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.last, 'ALL');
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息日历销毁后登录事件不再请求', (tester) async {
    final calls = <String>[];
    final source = _DividendSource((scope) {
      calls.add(scope.requestValue);
      return Future.value(const []);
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
    expect(calls, ['ALL']);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    _emitLogin(true);
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls, ['ALL']);
  });

  testWidgets('注入登录回调后派息日历不订阅登录事件', (tester) async {
    final calls = <String>[];
    final source = _DividendSource((scope) {
      calls.add(scope.requestValue);
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendCalendarPage(
          now: () => DateTime(2026, 11, 2, 12),
          source: source,
          isLoggedIn: () => false,
        ),
      ),
    );
    await tester.pump();
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls, ['ALL']);
    expect(find.byKey(MSXQuotaDividendCalendarPage.scopeKey), findsNothing);
  });

  testWidgets('注入已登录回调后，退出事件不收起派息范围', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    final source = _DividendSource((scope) {
      calls.add(scope.requestValue);
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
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
    await _pick(tester, MSXQuotaDividendCalendarPage.scopeKey, 'holding');
    expect(calls.last, 'POSITION');

    final before = calls.length;
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.length, before);
    expect(_chipText(tester, MSXQuotaDividendCalendarPage.scopeKey), '持仓');
    expect(find.text('发布时间'), findsNothing);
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

class _DividendSource implements MSXQuotaDividendSource {
  _DividendSource(this._onFetch);

  final Future<List<MSXQuotaDividendEvent>> Function(
    MSXQuotaEarningsScope scope,
  ) _onFetch;

  @override
  Future<List<MSXQuotaDividendEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
  }) {
    return _onFetch(scope);
  }
}
