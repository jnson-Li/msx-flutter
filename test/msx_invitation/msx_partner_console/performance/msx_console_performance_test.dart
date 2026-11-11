import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_direct_client_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_export_task.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_partner_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_promotion_performance_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_cells.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import '../msx_console_test_app.dart';

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);
  tearDown(Get.reset);

  group('我的表现 Controller', () {
    test('直属直客按 UID 筛选并可导出', () async {
      final controller = MSXConsoleDirectClientController(autoLoad: false);
      await controller.refreshList();
      expect(controller.items.length, 20);
      expect(controller.hasMore.value, isTrue);

      await controller.applyFilter(
        const MSXConsoleKeywordFilter(keyword: '329648558131'),
      );
      expect(controller.items.single.uid, '329648558131');

      // 导出为异步任务：创建后可在任务列表中查到直客数据
      final range = MSXConsoleDateRange.custom(
          DateTime(2026, 10, 1), DateTime(2026, 10, 7));
      expect(await controller.exportTasks.create(range),
          MSXConsoleExportCreateResult.created);
      final task = (await controller.exportTasks.fetch()).single;
      expect(task.biz, MSXConsoleExportBiz.director);
      expect(task.start, DateTime(2026, 10, 1));
      expect(task.end, DateTime(2026, 10, 7));
    });

    test('合伙人关键词同时匹配名称和 UID，可按代理级别筛选', () async {
      final controller = MSXConsolePartnerController(autoLoad: false);
      await controller.applyFilter(const MSXPartnerFilter(keyword: '示例'));
      expect(controller.items.single.uid, '10000001');

      await controller.applyFilter(const MSXPartnerFilter(keyword: '10000002'));
      expect(controller.items.single.name, 'Partner 2');

      await controller.applyFilter(const MSXPartnerFilter(level: 3));
      expect(controller.items, isNotEmpty);
      expect(controller.items.every((p) => p.level == 3), isTrue);
    });

    test('合伙人直客按所属合伙人筛选，选项来自合伙人列表', () async {
      final controller = MSXConsolePartnerClientController(autoLoad: false);
      final options = await controller.partnerOptions();
      expect(options.first.name, '示例合伙人');

      await controller.applyFilter(
        const MSXPartnerClientFilter(partnerUid: '10000001'),
      );
      expect(controller.items, isNotEmpty);
      expect(
        controller.items.every((r) => r.partnerUid == '10000001'),
        isTrue,
      );
    });

    test('邀请码和短链接表现分别加载各自数据', () async {
      final codes = MSXConsolePromotionPerformanceController(
        kind: MSXPromotionPerformanceKind.inviteCode,
        autoLoad: false,
      );
      await codes.refreshList();
      expect(codes.items.single.title, 'JW1SDU');

      final links = MSXConsolePromotionPerformanceController(
        kind: MSXPromotionPerformanceKind.shortLink,
        autoLoad: false,
        dataSource: MSXConsolePerformanceMockDataSource(
          scenario: MSXConsoleMockScenario.empty,
        ),
      );
      await links.refreshList();
      expect(links.status.value, MSXConsoleLoadStatus.empty);
    });
  });

  group('我的表现页面', () {
    testWidgets('直属直客点击查看订单回调对应 UID', (tester) async {
      await setUpConsoleTest(tester);
      String? viewed;
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleDirectClientView(onViewOrders: (uid) => viewed = uid),
        ),
      );
      final l10n = consoleL10n(tester);
      expect(find.text(l10n.partner_console_export), findsOneWidget);

      final action = find.byKey(
        MSXConsoleDirectClientView.viewOrdersKey('329648558131'),
      );
      await tester.ensureVisible(action);
      await tester.pumpAndSettle();
      await tester.tap(action);
      expect(viewed, '329648558131');
    });

    testWidgets('直属直客类型列与 Web 一致：DIRECTOR 展示直属直客', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleDirectClientView(onViewOrders: (_) {})),
      );
      final l10n = consoleL10n(tester);

      expect(
          find.text(l10n.partner_console_metric_direct_clients), findsWidgets);
      expect(find.text(l10n.partner_console_role_direct_client), findsNothing);
      expect(
        MSXPerformanceColumns.role(l10n, MSXDirectClientRole.director),
        '直属直客',
      );
      expect(
        MSXPerformanceColumns.role(l10n, MSXDirectClientRole.channel),
        '渠道',
      );
      expect(
        MSXPerformanceColumns.role(l10n, MSXDirectClientRole.selfCommission),
        '自返佣',
      );
    });

    testWidgets('合伙人页可切换到合伙人直客，各自保留搜索条件', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
          tester, const Scaffold(body: MSXConsolePartnerView()));

      expect(find.text('示例合伙人'), findsOneWidget);
      await tester.enterText(
        find.byKey(MSXConsoleSearchField.inputKey).first,
        'Partner 2',
      );
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
      expect(find.text('示例合伙人'), findsNothing);

      await tester.tap(find.byKey(MSXConsoleSegmented.itemKey(1)).first);
      await tester.pumpAndSettle();
      expect(find.text('30000001'), findsOneWidget);

      await tester.tap(find.byKey(MSXConsoleSegmented.itemKey(0)).last);
      await tester.pumpAndSettle();
      expect(find.text('Partner 2'), findsWidgets);
      expect(find.text('示例合伙人'), findsNothing);
    });

    testWidgets('合伙人筛选面板选择代理级别后按级别查询', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
          tester, const Scaffold(body: MSXConsolePartnerView()));
      final l10n = consoleL10n(tester);

      await tester.tap(find.byKey(MSXConsoleFilterBar.filterKey).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXConsolePartnerViewKeys.levelBox));
      await tester.pumpAndSettle();
      // 与 Web agentLevel 一致：全部 + 一级至十七级合伙人
      expect(find.byKey(MSXPopupFilter.itemKey('0')), findsOneWidget);
      for (var level = 1; level <= 17; level++) {
        expect(find.byKey(MSXPopupFilter.itemKey('$level')), findsOneWidget);
      }
      expect(find.byKey(MSXPopupFilter.itemKey('18')), findsNothing);
      expect(
        find.descendant(
          of: find.byKey(MSXPopupFilter.itemKey('17')),
          matching: find.text('十七级合伙人'),
        ),
        findsOneWidget,
      );
      expect(msxConsoleAgentLevelLabel(l10n, 12), '十二级合伙人');

      await tester.tap(find.byKey(MSXPopupFilter.itemKey('2')));
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey).last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(MSXConsolePartnerViewKeys.levelBox),
          matching: find.text('二级合伙人'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('Lv.1'), findsNothing);
      expect(find.text('Lv.2'), findsWidgets);
    });

    testWidgets('短链接表现展示名称和短链接列', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const Scaffold(
          body: MSXConsolePromotionPerformanceView(
            kind: MSXPromotionPerformanceKind.shortLink,
          ),
        ),
      );
      final l10n = consoleL10n(tester);
      expect(find.text(l10n.partner_console_click_count), findsOneWidget);
      expect(find.text('活动邀请'), findsOneWidget);
      // 与 Web bigFormat 一致：零值不补小数位；预计、我的、受邀人三列佣金
      expect(find.text('0 USDT'), findsNWidgets(3));
      expect(find.text(l10n.partner_console_depositors), findsOneWidget);
      expect(find.text('国庆活动'), findsOneWidget);
    });
  });
}
