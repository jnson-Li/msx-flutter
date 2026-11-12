import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_dividend_list.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  testWidgets('派息详情重建改变登录态才请求，不恢复入口范围', (tester) async {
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
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    loggedIn = true;
    await tester.pump();
    expect(calls, isEmpty);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-02/ALL']);

    await _pick(tester, MSXQuotaDividendFilterBar.defaultScopeKey, 'holding');
    expect(calls.last, '2026-11-02/POSITION');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    loggedIn = true;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls.last, '2026-11-02/ALL');
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
  });

  testWidgets('派息详情登录态不变时换日期不重拉，退出才按新日期请求', (tester) async {
    var loggedIn = true;
    var day = DateTime(2026, 11, 2);
    final calls = <String>[];
    final source = _DividendSource((requestDay, scope) {
      calls.add(
          '${msxQuotaEarningsStartTime(requestDay)}/${scope.requestValue}');
      return Future.value(const [
        MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
      ]);
    });
    Widget page({MSXQuotaEarningsScope scope = MSXQuotaEarningsScope.holding}) {
      return earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: day,
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: scope,
          source: source,
          isLoggedIn: () => loggedIn,
        ),
      );
    }

    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, isEmpty);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '持仓');
    expect(find.text('发布时间'), findsNothing);

    day = DateTime(2026, 11, 3);
    await tester.pumpWidget(page(scope: MSXQuotaEarningsScope.all));
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.textContaining('11/3'), findsOneWidget);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '持仓');

    loggedIn = false;
    await tester.pumpWidget(page());
    await tester.pump();
    expect(calls, ['2026-11-03/ALL']);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);
  });

  testWidgets('派息详情没有数据源时重建退出取消本地筛选，未注入回调时重建才请求', (tester) async {
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = null);
    MSXUserInfoCase().setUserInfoCase = null;

    var loggedIn = true;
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
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: events,
          scope: MSXQuotaEarningsScope.favorite,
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
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    final calls = <String>[];
    Widget remote() {
      return earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: const [
            MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
          ],
          scope: MSXQuotaEarningsScope.favorite,
          source: _DividendSource((day, scope) {
            calls.add(scope.requestValue);
            return Future.value(const [
              MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
            ]);
          }),
        ),
      );
    }

    await tester.pumpWidget(remote());
    await tester.pump();
    expect(calls, isEmpty);

    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
    await tester.pump();
    expect(calls, isEmpty);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);

    await tester.pumpWidget(remote());
    await tester.pump();
    expect(calls, ['ALL']);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);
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
