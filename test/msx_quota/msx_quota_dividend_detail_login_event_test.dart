import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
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

  testWidgets('派息详情未登录时丢掉入口范围，登录事件按 ALL 请求', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add('${msxQuotaEarningsStartTime(day)}/${scope.requestValue}');
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          source: source,
        ),
      ),
    );
    await tester.pump();

    // 详情不在首帧请求。未登录即使入口是自选，也不展示范围，更没有发布时间。
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();

    expect(calls, ['2026-11-02/ALL']);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);

    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'favorite');
    expect(calls.last, '2026-11-02/WATCH');
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '自选');
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsOneWidget);

    final beforeSame = calls.length;
    _emitLogin(true, toLoginPage: true);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeSame);

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.byKey(MSXQuotaEarningsClearButton.buttonKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    final beforeLogout = calls.length;
    _emitLogin(false, toLoginPage: false);
    await tester.pump();
    await tester.pump();
    expect(calls.length, beforeLogout);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
  });

  testWidgets('派息详情已登录时保留入口范围，退出后持仓回到 ALL', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');

    final calls = <String>[];
    final source = _DividendSource((day, scope) {
      calls.add(scope.requestValue);
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.holding,
          source: source,
        ),
      ),
    );
    await tester.pump();
    expect(calls, isEmpty);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '持仓');
    expect(find.text('发布时间'), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(calls, isEmpty);

    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(calls, ['ALL']);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息详情没有数据源时，登录事件只切换范围', (tester) async {
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(
              displayName: 'AAPL',
              name: '苹果',
              watched: true,
            ),
            MSXQuotaDividendEvent(displayName: 'MSFT', name: '微软'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
        ),
      ),
    );
    await tester.pump();
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息详情销毁后登录事件不再请求', (tester) async {
    final calls = <int>[];
    final source = _DividendSource((day, scope) {
      calls.add(1);
      return Future.value(const []);
    });

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.all,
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

  testWidgets('派息详情注入登录回调后不订阅登录事件', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final loggedOutCalls = <String>[];
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          source: _DividendSource((day, scope) {
            loggedOutCalls.add(scope.requestValue);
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
    expect(loggedOutCalls, isEmpty);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);

    final loggedInCalls = <String>[];
    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.holding,
          source: _DividendSource((day, scope) {
            loggedInCalls.add(scope.requestValue);
            return Future.value(const []);
          }),
          isLoggedIn: () => true,
        ),
      ),
    );
    await tester.pump();
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '持仓');
    _emitLogin(false);
    await tester.pump();
    await tester.pump();
    expect(loggedInCalls, isEmpty);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '持仓');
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
