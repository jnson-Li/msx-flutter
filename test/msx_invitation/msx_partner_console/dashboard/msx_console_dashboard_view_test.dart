import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_format.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_state_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_invite_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_invite_share.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_summary_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_trend_section.dart';

import '../msx_console_test_app.dart';

final _now = DateTime(2026, 10, 26, 10);

Widget _view({
  MSXConsoleMockScenario scenario = MSXConsoleMockScenario.normal,
  VoidCallback? onMore,
}) {
  return Scaffold(
    body: MSXConsoleDashboardView(
      onMoreRegistrations: onMore ?? () {},
      create: () => MSXConsoleDashboardController(
        dataSource: MSXConsoleDashboardMockDataSource(scenario: scenario),
        now: () => _now,
      ),
    ),
  );
}

/// 滚动到目标并重新布局；只调用 ensureVisible 不推进帧，点击会落在旧坐标上。
Future<void> _scrollTo(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  testWidgets('展示我的 / 好友返佣比例（与 Web 一致按接口原值）、数据总览和最近注册', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _view());
    final l10n = consoleL10n(tester);

    expect(find.text(l10n.partner_console_rebate_title), findsOneWidget);
    expect(
        find.text(l10n.partner_console_rebate_mine_contract), findsOneWidget);
    expect(
        find.text(l10n.partner_console_rebate_friend_contract), findsOneWidget);
    expect(find.text(l10n.partner_console_rebate_mine_spot), findsOneWidget);
    expect(find.text(l10n.partner_console_rebate_friend_spot), findsOneWidget);
    expect(find.text('45%'), findsNWidgets(2));
    expect(find.text('40%'), findsNWidgets(2));
    expect(find.text('12,486.32'), findsOneWidget);
    // 与 Web bigFormat(x, 2) 一致：整数不补小数位
    expect(find.text('1,248,632'), findsOneWidget);
    expect(find.text('548'), findsOneWidget);
    expect(
        find.text(l10n.partner_console_uid_value('10023861')), findsOneWidget);
    expect(
      find.text(l10n.partner_console_contract_trade_status(
        l10n.partner_console_not_traded,
      )),
      findsOneWidget,
    );
    expect(find.text('2026-09-27 — 2026-10-26'), findsOneWidget);
  });

  testWidgets('四张趋势图依次展示，周期默认近 30 天', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _view());
    final l10n = consoleL10n(tester);

    for (final kind in MSXDashboardTrendKind.values) {
      final card = find.byKey(MSXDashboardTrendSection.cardKey(kind));
      // 下方卡片尚未被懒加载列表创建，需要逐段滚动纵向列表直到出现
      await tester.scrollUntilVisible(
        card,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(card, findsOneWidget);
    }
    expect(find.text(l10n.partner_console_recent_days(30)), findsWidgets);
  });

  testWidgets('返佣比例两行两列：合约行、现货行，好友返佣与 Web 一致复用同一字段', (tester) async {
    await setUpConsoleTest(tester);
    var refreshed = 0;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXDashboardRebateCard(
          rebate: const MSXDashboardRebate(contract: '45%', spot: '40%'),
          onRefresh: () => refreshed++,
        ),
      ),
    );
    final l10n = consoleL10n(tester);

    Offset at(String text) => tester.getTopLeft(find.text(text));
    final mineContract = at(l10n.partner_console_rebate_mine_contract);
    final friendContract = at(l10n.partner_console_rebate_friend_contract);
    final mineSpot = at(l10n.partner_console_rebate_mine_spot);
    final friendSpot = at(l10n.partner_console_rebate_friend_spot);
    expect(friendContract.dy, mineContract.dy);
    expect(friendContract.dx, greaterThan(mineContract.dx));
    expect(mineSpot.dy, greaterThan(mineContract.dy));
    expect(mineSpot.dx, mineContract.dx);
    expect(friendSpot.dy, mineSpot.dy);
    expect(friendSpot.dx, friendContract.dx);

    final contractValues = find.text('45%');
    final spotValues = find.text('40%');
    expect(contractValues, findsNWidgets(2));
    expect(spotValues, findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      expect(tester.getTopLeft(contractValues.at(i)).dy,
          lessThan(mineContract.dy));
      final spotDy = tester.getTopLeft(spotValues.at(i)).dy;
      expect(spotDy, greaterThan(mineContract.dy));
      expect(spotDy, lessThan(mineSpot.dy));
    }

    await tester.tap(find.byKey(MSXDashboardRebateCard.refreshKey));
    expect(refreshed, 1);
  });

  testWidgets('返佣比例缺失时四格都展示占位符', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXDashboardRebateCard(
          rebate: const MSXDashboardRebate(contract: '', spot: '  '),
          onRefresh: () {},
        ),
      ),
    );
    expect(find.text(MSXConsoleFormat.placeholder), findsNWidgets(4));
  });

  testWidgets('切换全局周期后统计区间随之更新', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _view());

    await tester.tap(
      find.byKey(MSXDashboardPeriodBar.itemKey(MSXDashboardPeriod.last7Days)),
    );
    await tester.pumpAndSettle();
    expect(find.text('2026-10-20 — 2026-10-26'), findsOneWidget);
  });

  testWidgets('点击更多回调跳转，点击二维码和邀请好友打开对应浮层', (tester) async {
    await setUpConsoleTest(tester);
    var more = 0;
    await pumpConsoleApp(tester, _view(onMore: () => more++));

    await _scrollTo(tester, find.byKey(MSXDashboardRegistrationCard.moreKey));
    await tester.tap(find.byKey(MSXDashboardRegistrationCard.moreKey));
    expect(more, 1);

    await _scrollTo(tester, find.byKey(MSXDashboardInviteCard.qrKey));
    await tester.tap(find.byKey(MSXDashboardInviteCard.qrKey));
    await tester.pumpAndSettle();
    expect(find.byType(MSXDashboardInviteQrPanel), findsOneWidget);
    await tester.tap(find.byKey(MSXDashboardInviteQrPanel.closeKey));
    await tester.pumpAndSettle();
    expect(find.byType(MSXDashboardInviteQrPanel), findsNothing);

    await tester.tap(find.byKey(MSXDashboardInviteCard.shareKey));
    await tester.pumpAndSettle();
    expect(find.byType(MSXDashboardInviteSharePanel), findsOneWidget);
    expect(find.textContaining('JW1SDU'), findsWidgets);
  });

  testWidgets('空数据时最近注册展示空状态，总览为 0', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _view(scenario: MSXConsoleMockScenario.empty));
    final l10n = consoleL10n(tester);

    expect(find.text('0'), findsWidgets);
    expect(find.text(l10n.no_data), findsOneWidget);
  });

  testWidgets('加载失败展示重试入口', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _view(scenario: MSXConsoleMockScenario.error));
    expect(find.byKey(MSXConsoleStateView.errorKey), findsOneWidget);
    expect(find.byKey(MSXConsoleStateView.retryKey), findsOneWidget);
  });
}
