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
    // mock 数据四格各不相同：合约 我的 11.50% / 好友 33.50%，现货 我的 10.00% / 好友 30.00%
    expect(find.text('11.50%'), findsOneWidget);
    expect(find.text('33.50%'), findsOneWidget);
    expect(find.text('10.00%'), findsOneWidget);
    expect(find.text('30.00%'), findsOneWidget);
    // 数据总览八项：金额 truncate 两位不补零，人数 plain
    expect(find.text('12,486.32'), findsOneWidget);
    expect(find.text('986.54'), findsOneWidget);
    expect(find.text('27,747.38'), findsOneWidget);
    expect(find.text('548'), findsOneWidget);
    expect(find.text('1,248,632'), findsOneWidget);
    expect(find.text('482,150'), findsOneWidget);
    expect(find.text('486'), findsOneWidget);
    expect(find.text('62'), findsOneWidget);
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

  testWidgets('返佣比例两行两列：合约行、现货行，我的与好友各取自己的字段', (tester) async {
    await setUpConsoleTest(tester);
    var refreshed = 0;
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXDashboardRebateCard(
          rebate: const MSXDashboardRebate(
            contractSelf: '0.115',
            contractFriend: '0.385',
            spotSelf: '0.1',
            spotFriend: '0.4',
          ),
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

    // 四格数值各自唯一：位于对应标签上方，合约行在上、现货行在下，左侧我的、右侧好友
    Offset value(String text) {
      expect(find.text(text), findsOneWidget);
      return tester.getTopLeft(find.text(text));
    }

    final contractSelf = value('11.50%');
    final contractFriend = value('38.50%');
    final spotSelf = value('10.00%');
    final spotFriend = value('40.00%');
    expect(contractSelf.dy, lessThan(mineContract.dy));
    // 同一行的左右两格用 FittedBox 缩放，文字顶端允许有小于半行的差异
    expect((contractFriend.dy - contractSelf.dy).abs(), lessThan(10));
    expect(contractFriend.dx, greaterThan(contractSelf.dx));
    expect(spotSelf.dy, greaterThan(mineContract.dy));
    expect(spotSelf.dy, lessThan(mineSpot.dy));
    expect((spotFriend.dy - spotSelf.dy).abs(), lessThan(10));
    expect(spotFriend.dx, greaterThan(spotSelf.dx));

    await tester.tap(find.byKey(MSXDashboardRebateCard.refreshKey));
    expect(refreshed, 1);
  });

  test('返佣比例展示：小数比例精确转百分比，带 % 的值原样展示', () {
    // 0.58 按 Decimal 乘 100，不能出现 57.99 之类的浮点误差
    expect(MSXDashboardRebateCard.display('0.58'), '58.00%');
    expect(MSXDashboardRebateCard.display(' 0.115 '), '11.50%');
    expect(MSXDashboardRebateCard.display('0'), '0.00%');
    expect(MSXDashboardRebateCard.display('45%'), '45%');
    expect(MSXDashboardRebateCard.display(''), MSXConsoleFormat.placeholder);
    expect(MSXDashboardRebateCard.display('abc'), MSXConsoleFormat.placeholder);
  });

  testWidgets('返佣比例缺失时四格都展示占位符', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXDashboardRebateCard(
          rebate: const MSXDashboardRebate(
            contractSelf: '',
            contractFriend: '  ',
            spotSelf: '',
            spotFriend: '',
          ),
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

  testWidgets('toTrendData：人数 plain，金额 separated，曲线数按最短裁剪', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, _view());
    final l10n = consoleL10n(tester);

    final users = MSXDashboardTrendSection.toTrendData(
      l10n,
      MSXDashboardTrendKind.newUsers,
      const MSXDashboardTrend(
        dates: [],
        totals: ['548.9', '100'],
        values: [
          ['1'],
          ['2'],
        ],
      ),
    );
    expect(users.series, hasLength(2));
    expect(users.series[0].total, MSXConsoleFormat.plain('548.9'));
    expect(users.series[1].total, MSXConsoleFormat.plain('100'));

    final volume = MSXDashboardTrendSection.toTrendData(
      l10n,
      MSXDashboardTrendKind.volume,
      const MSXDashboardTrend(
        dates: [],
        totals: ['82055.005', '0', '0', 'extra'],
        values: [
          ['1'],
          ['2'],
          ['3'],
        ],
      ),
    );
    // totals 多一条时按 names/values 最短裁到 3
    expect(volume.series, hasLength(3));
    expect(volume.series.first.total, '82,055.01');
  });
}
