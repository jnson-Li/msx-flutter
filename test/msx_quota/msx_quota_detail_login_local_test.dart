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
import 'package:msx/msx_quota/msx_quota_earnings_detail_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings_list.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  setUp(() {
    MSXUserInfoCase().setUserInfoCase = MSXUserInfoModel(token: 'fixture');
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  testWidgets('财报详情已登录时按入口筛选收窄，退出事件后两条都显示', (tester) async {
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

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaEarningsDetailPage(
          day: DateTime(2026, 11, 2),
          events: events,
          scope: MSXQuotaEarningsScope.favorite,
          release: MSXQuotaEarningsRelease.preMarket,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsNothing);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '自选');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '盘前',
    );

    _emitLogin(false);
    await tester.pump();
    await tester.pump();

    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.text('盘后'), findsOneWidget);
    expect(find.byKey(MSXQuotaEarningsFilterBar.defaultScopeKey), findsNothing);
    expect(
      find.byKey(MSXQuotaEarningsFilterBar.defaultReleaseKey),
      findsNothing,
    );

    // 退出后再次登录，不恢复入口的自选和盘前，被藏起来的微软仍在。
    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(find.text('MSFT'), findsOneWidget);
    expect(_chipText(tester, MSXQuotaEarningsFilterBar.defaultScopeKey), '范围');
    expect(
      _chipText(tester, MSXQuotaEarningsFilterBar.defaultReleaseKey),
      '发布时间',
    );
  });

  testWidgets('派息详情已登录时按入口持仓收窄，退出事件后两条都显示', (tester) async {
    const events = [
      MSXQuotaDividendEvent(
        displayName: 'AAPL',
        name: '苹果',
        holding: true,
      ),
      MSXQuotaDividendEvent(displayName: 'MSFT', name: '微软'),
    ];

    await tester.pumpWidget(
      earningsTestHost(
        MSXQuotaDividendDetailPage(
          day: DateTime(2026, 11, 2),
          events: events,
          scope: MSXQuotaEarningsScope.holding,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsNothing);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '持仓');
    expect(find.text('发布时间'), findsNothing);

    _emitLogin(false);
    await tester.pump();
    await tester.pump();

    expect(find.text('AAPL'), findsOneWidget);
    expect(find.text('MSFT'), findsOneWidget);
    expect(find.byKey(MSXQuotaDividendFilterBar.defaultScopeKey), findsNothing);
    expect(find.text('发布时间'), findsNothing);

    _emitLogin(true);
    await tester.pump();
    await tester.pump();
    expect(find.text('MSFT'), findsOneWidget);
    expect(_chipText(tester, MSXQuotaDividendFilterBar.defaultScopeKey), '范围');
    expect(find.text('发布时间'), findsNothing);
  });
}

void _emitLogin(bool loggedIn) {
  MSXUserInfoCase().setUserInfoCase =
      loggedIn ? MSXUserInfoModel(token: 'fixture') : null;
  eventBus.fire(MSXUserLoginStatusEvent(isLogin: loggedIn));
}

String _chipText(WidgetTester tester, Key key) {
  return tester
      .widget<Text>(
          find.descendant(of: find.byKey(key), matching: find.byType(Text)))
      .data!;
}
