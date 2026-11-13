import 'package:extended_tabs/extended_tabs.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_quota/msx_data/msx_lan_change_notify.dart';
import 'package:msx/msx_quota/msx_quota_dividend.dart';
import 'package:msx/msx_quota/msx_quota_dividend_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';
import 'package:msx/msx_quota/msx_quota_earnings_calendar_page.dart';
import 'package:msx/msx_quota/msx_quota_text_tab_bar.dart';

import 'support/msx_quota_earnings_test_support.dart';

void main() {
  setUpEarningsTests();

  setUp(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  testWidgets('日历 Tab 保活后，语言和登录事件各只重拉一次', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final earnings = _EarningsCounter();
    final dividend = _DividendCounter();
    await tester.pumpWidget(
      earningsTestHost(
        _CalendarTabs(earnings: earnings, dividend: dividend),
      ),
    );
    await tester.pumpAndSettle();
    expect(earnings.calls, 0);
    expect(dividend.calls, 0);

    await tester.tap(find.text('财报日历'));
    await tester.pumpAndSettle();
    expect(earnings.calls, 1);
    expect(dividend.calls, 0);

    await tester.tap(find.text('派息日历'));
    await tester.pumpAndSettle();
    expect(earnings.calls, 1);
    expect(dividend.calls, 1);

    await tester.tap(find.text('财报日历'));
    await tester.pumpAndSettle();
    // 离开后再回来会新建页面并请求一次。隐藏中的派息日历已经释放，不会留下第二份监听。
    expect(earnings.calls, 2);
    expect(dividend.calls, 1);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pumpAndSettle();
    expect(earnings.calls, 3);
    expect(dividend.calls, 1);

    eventBus.fire(MSXLanChangeNotify());
    await tester.pumpAndSettle();
    expect(earnings.calls, 4);
    expect(dividend.calls, 1);

    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(earnings.calls, 5);
    expect(dividend.calls, 1);

    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true, toLoginPage: true));
    await tester.pumpAndSettle();
    expect(earnings.calls, 5);
    expect(dividend.calls, 1);

    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(earnings.calls, 6);
    expect(dividend.calls, 1);

    await tester.pumpWidget(earningsTestHost(const SizedBox.shrink()));
    await tester.pump();
    eventBus.fire(MSXLanChangeNotify());
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pump();
    expect(earnings.calls, 6);
    expect(dividend.calls, 1);
    expect(tester.takeException(), isNull);
  });
}

/// 和美股行情页相同的文字 Tab 加 ExtendedTabBarView。总览用空占位，避免带入自选和行情连接。
class _CalendarTabs extends StatefulWidget {
  const _CalendarTabs({required this.earnings, required this.dividend});

  final MSXQuotaEarningsSource earnings;
  final MSXQuotaDividendSource dividend;

  @override
  State<_CalendarTabs> createState() => _CalendarTabsState();
}

class _CalendarTabsState extends State<_CalendarTabs>
    with TickerProviderStateMixin {
  late final TabController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        MSXQuotaTextTabBar(
          controller: _controller,
          underlined: true,
          labels: [
            context.l10n().wallet_overview,
            context.l10n().quota_earnings_calendar,
            context.l10n().quota_dividend_calendar,
          ],
        ),
        Expanded(
          child: ExtendedTabBarView(
            controller: _controller,
            children: [
              const SizedBox.shrink(),
              MSXQuotaEarningsCalendarPage(source: widget.earnings),
              MSXQuotaDividendCalendarPage(source: widget.dividend),
            ],
          ),
        ),
      ],
    );
  }
}

class _EarningsCounter implements MSXQuotaEarningsSource {
  int calls = 0;

  @override
  Future<List<MSXQuotaEarningsEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
    required MSXQuotaEarningsRelease release,
  }) {
    calls += 1;
    return Future.value(const [
      MSXQuotaEarningsEvent(displayName: 'AAPL', name: '苹果'),
    ]);
  }
}

class _DividendCounter implements MSXQuotaDividendSource {
  int calls = 0;

  @override
  Future<List<MSXQuotaDividendEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
  }) {
    calls += 1;
    return Future.value(const [
      MSXQuotaDividendEvent(displayName: 'AAPL', name: '苹果'),
    ]);
  }
}
