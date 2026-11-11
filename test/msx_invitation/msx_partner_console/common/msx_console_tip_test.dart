import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_time.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_tip.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_controller.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/msx_console_dashboard_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_trend_section.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_partner_view.dart';
import 'package:msx/msx_widgets/msx_modal.dart';

import '../msx_console_test_app.dart';

/// 点击说明图标后，弹窗展示字段名和说明文案，样式与后台其他浮层一致，点遮罩关闭。
Future<void> _expectTipSheet(
  WidgetTester tester,
  Finder icon, {
  required String title,
  required String content,
}) async {
  await tester.ensureVisible(icon);
  await tester.pumpAndSettle();
  await tester.tap(icon);
  await tester.pumpAndSettle();
  expect(find.byType(MSXConsoleTipPanel), findsOneWidget);
  expect(
    find.descendant(
      of: find.byType(MSXConsoleTipPanel),
      matching: find.text(title),
    ),
    findsOneWidget,
  );
  expect(find.text(content), findsOneWidget);
  // 正文左对齐，与标题左边缘一致
  final titleLeft = tester
      .getTopLeft(find.descendant(
        of: find.byType(MSXConsoleTipPanel),
        matching: find.text(title),
      ))
      .dx;
  expect(
    tester.getTopLeft(find.byKey(MSXConsoleTipPanel.contentKey)).dx,
    titleLeft,
  );
  expectConsoleSheetChrome();
  await dismissConsoleSheetByBarrier(tester);
  expect(find.byType(MSXConsoleTipPanel), findsNothing);

  // 再次打开后点底部「好的」按钮同样关闭
  await tester.tap(icon);
  await tester.pumpAndSettle();
  expect(find.byKey(MSXModal.confirmButtonKey), findsOneWidget);
  expect(
    find.descendant(
      of: find.byKey(MSXModal.confirmButtonKey),
      matching: find.text(consoleL10n(tester).ok),
    ),
    findsOneWidget,
  );
  await tester.tap(find.byKey(MSXModal.confirmButtonKey));
  await tester.pumpAndSettle();
  expect(find.byType(MSXConsoleTipPanel), findsNothing);
}

void main() {
  tearDown(Get.reset);

  test('时区文案与 Web getUtcHourLabel 一致', () {
    expect(msxConsoleUtcHourLabel(const Duration(hours: 8)), '+8');
    expect(msxConsoleUtcHourLabel(Duration.zero), '0');
    expect(msxConsoleUtcHourLabel(const Duration(hours: -5)), '-5');
    expect(msxConsoleUtcHourLabel(const Duration(hours: 5, minutes: 30)), '+6');
  });

  testWidgets('指标卡、分区标题和表头的说明图标都能弹出说明', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          child: Column(
            children: [
              const MSXConsoleMetricCard(
                label: '返佣佣金',
                value: '0',
                tip: '指标说明',
              ),
              const MSXConsoleMetricCard(label: '无说明', value: '1'),
              MSXConsoleSectionCard(
                title: '最近注册',
                tip: '分区说明',
                child: MSXConsoleScrollTable<String>(
                  rows: const ['a'],
                  status: MSXConsoleLoadStatus.content,
                  columns: [
                    MSXConsoleTableColumn(
                      title: '交易量',
                      width: 120,
                      text: (row) => row,
                      tip: '列说明',
                    ),
                    MSXConsoleTableColumn(
                      title: 'UID',
                      width: 120,
                      text: (row) => row,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );

    // 只有带说明的指标卡、分区标题和表头列展示图标
    expect(find.byKey(MSXConsoleMetricCard.infoKey), findsOneWidget);
    expect(find.byType(MSXConsoleInfoIcon), findsNWidgets(2));

    await _expectTipSheet(
      tester,
      find.byKey(MSXConsoleMetricCard.infoKey),
      title: '返佣佣金',
      content: '指标说明',
    );
    await _expectTipSheet(
      tester,
      find.byType(MSXConsoleInfoIcon).first,
      title: '最近注册',
      content: '分区说明',
    );
    await _expectTipSheet(
      tester,
      find.byType(MSXConsoleInfoIcon).last,
      title: '交易量',
      content: '列说明',
    );
  });

  testWidgets('数据看板：总览指标和趋势图按 Web 文案展示说明', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsoleDashboardView(
          onMoreRegistrations: () {},
          create: () => MSXConsoleDashboardController(
            dataSource: MSXConsoleDashboardMockDataSource(),
            now: () => DateTime(2026, 10, 26, 10),
          ),
        ),
      ),
    );
    final l10n = consoleL10n(tester);

    // 总览 8 个指标都有说明
    expect(find.byKey(MSXConsoleMetricCard.infoKey), findsNWidgets(8));
    await _expectTipSheet(
      tester,
      find.byKey(MSXConsoleMetricCard.infoKey).first,
      title: l10n.partner_console_metric_commission,
      content: '时间段内累计已发放佣金，不包含自返佣',
    );

    // 趋势卡片由懒加载列表创建，先逐段滚动到交易量趋势图
    final card = find.byKey(
      MSXDashboardTrendSection.cardKey(MSXDashboardTrendKind.volume),
    );
    await tester.scrollUntilVisible(
      card,
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await _expectTipSheet(
      tester,
      find.descendant(of: card, matching: find.byType(MSXConsoleInfoIcon)),
      title: l10n.partner_console_trend_volume,
      content: '时间段内所有下级总累计交易量',
    );
  });

  testWidgets('合伙人页：合伙人直客说明，团队现货 / 合约交易量各自的说明', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      const Scaffold(body: MSXConsolePartnerView()),
    );
    final l10n = consoleL10n(tester);

    await _expectTipSheet(
      tester,
      find.byKey(const Key('partner_console_partner_client_tip')).first,
      title: l10n.partner_console_partner_clients,
      content: '合伙人直客为您下级链路上的所有直客（直属直客除外）',
    );

    final teamSpot = find.text(l10n.partner_console_team_spot_volume);
    await _expectTipSheet(
      tester,
      find.descendant(
        of: find.ancestor(of: teamSpot, matching: find.byType(Row)).first,
        matching: find.byType(MSXConsoleInfoIcon),
      ),
      title: l10n.partner_console_team_spot_volume,
      content: '包括该合伙人及该合伙人下直客的现货交易量',
    );
    final teamFutures = find.text(l10n.partner_console_team_futures_volume);
    await _expectTipSheet(
      tester,
      find.descendant(
        of: find.ancestor(of: teamFutures, matching: find.byType(Row)).first,
        matching: find.byType(MSXConsoleInfoIcon),
      ),
      title: l10n.partner_console_team_futures_volume,
      content: '包括该合伙人及该合伙人下直客的合约交易量',
    );
  });
}
