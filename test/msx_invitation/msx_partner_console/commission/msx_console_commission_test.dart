import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_commission_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/commission/msx_console_payout_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_date_range.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_export.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_filter.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_load_state.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';

import '../msx_console_test_app.dart';

final _now = DateTime(2026, 10, 26, 14, 30);

MSXConsoleCommissionController _commission() => MSXConsoleCommissionController(
      market: MSXCommissionMarket.contract,
      dataSource: MSXConsoleCommissionMockDataSource(now: _now),
      autoLoad: false,
    );

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);
  tearDown(Get.reset);

  group('佣金 Controller', () {
    test('加载概览和第一页详情，可继续加载更多', () async {
      final controller = _commission();
      await controller.refreshAll();
      expect(controller.overviewStatus.value, MSXConsoleLoadStatus.content);
      expect(
          controller.overview.first.source, MSXCommissionSource.directClient);
      expect(controller.items.length, 20);
      expect(controller.hasMore.value, isTrue);

      await controller.loadMore();
      await controller.loadMore();
      expect(controller.items.length, 45);
      expect(controller.hasMore.value, isFalse);
    });

    test('按 UID 和时间范围筛选详情，概览不受影响', () async {
      final controller = _commission();
      await controller.refreshAll();
      await controller.applyFilter(
        const MSXConsoleKeywordFilter(keyword: '10000002'),
      );
      expect(controller.items.map((r) => r.uid), ['10000002']);

      await controller.applyFilter(
        MSXConsoleKeywordFilter(
          range: MSXConsoleDateRange.custom(
            DateTime(2026, 10, 26),
            DateTime(2026, 10, 26),
          ),
        ),
      );
      expect(controller.items, isNotEmpty);
      expect(
        controller.items.every((r) => r.time.day == 26 && r.time.month == 10),
        isTrue,
      );
      expect(controller.overview.length, 3);
    });

    test('筛选无结果时为空状态，重置后恢复全部', () async {
      final controller = _commission();
      await controller.applyFilter(
        const MSXConsoleKeywordFilter(keyword: '99999999'),
      );
      expect(controller.status.value, MSXConsoleLoadStatus.empty);
      await controller.resetFilter();
      expect(controller.items.length, 20);
    });

    test('导出使用当前筛选条件并进入完成状态', () async {
      final controller = _commission();
      await controller.exporter.run(controller.exportRecords);
      expect(controller.exporter.status.value, MSXConsoleExportStatus.done);
    });
  });

  group('发放记录 Controller', () {
    test('修改草稿不会立即查询，点搜索后按类型筛选', () async {
      final controller = MSXConsolePayoutController(
        dataSource: MSXConsoleCommissionMockDataSource(now: _now),
        autoLoad: false,
      );
      await controller.refreshList();
      expect(controller.items.length, 20);

      controller.draft.value = controller.draft.value
          .copyWith(type: () => MSXRebateType.spotSelfRebate);
      expect(controller.filter.value.type, isNull);

      await controller.search();
      expect(controller.filter.value.type, MSXRebateType.spotSelfRebate);
      expect(
        controller.items.every((r) => r.type == MSXRebateType.spotSelfRebate),
        isTrue,
      );

      await controller.resetDraft();
      expect(controller.draft.value, const MSXPayoutFilter());
      expect(controller.filter.value, const MSXPayoutFilter());
    });
  });

  group('佣金页面', () {
    testWidgets('展示总佣金概览和佣金详情，金额带两位小数和币种', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleCommissionView(
            market: MSXCommissionMarket.contract,
            create: () => MSXConsoleCommissionController(
              market: MSXCommissionMarket.contract,
              dataSource: MSXConsoleCommissionMockDataSource(now: _now),
            ),
          ),
        ),
      );
      final l10n = consoleL10n(tester);

      expect(
          find.text(l10n.partner_console_commission_overview), findsOneWidget);
      // 与 Web bigFormat 一致：截断且不补零
      expect(find.text('42.4 USDT'), findsOneWidget);
      expect(find.text('21.2 USDT'), findsOneWidget);
      expect(find.text(l10n.partner_console_export), findsOneWidget);
      expect(find.text('10000001'), findsOneWidget);
      expect(find.text('12.8 USDT'), findsOneWidget);
    });

    testWidgets('搜索 UID 后表格只展示匹配记录', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleCommissionView(
            market: MSXCommissionMarket.spot,
            create: () => MSXConsoleCommissionController(
              market: MSXCommissionMarket.spot,
              dataSource: MSXConsoleCommissionMockDataSource(now: _now),
            ),
          ),
        ),
      );
      final l10n = consoleL10n(tester);

      await tester.enterText(
          find.byKey(MSXConsoleSearchField.inputKey), '10000003');
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();

      final table = find.byWidgetPredicate(
        (widget) =>
            widget is MSXConsoleScrollTable && widget.fixedColumnCount == 1,
      );
      expect(
        find.descendant(of: table, matching: find.text('10000003')),
        findsOneWidget,
      );
      expect(find.text('10000001'), findsNothing);
      expect(
        find.descendant(
          of: table,
          matching: find.text(l10n.partner_console_type_spot_rebate),
        ),
        findsWidgets,
      );
    });

    testWidgets('搜索不到时展示空状态', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleCommissionView(
            market: MSXCommissionMarket.contract,
            create: () => MSXConsoleCommissionController(
              market: MSXCommissionMarket.contract,
              dataSource: MSXConsoleCommissionMockDataSource(
                scenario: MSXConsoleMockScenario.empty,
              ),
            ),
          ),
        ),
      );
      final empty = find.byKey(MSXConsoleScrollTable.emptyKey);
      await tester.ensureVisible(empty);
      expect(empty, findsOneWidget);
    });
  });

  testWidgets('发放记录选择类型并搜索后按类型展示', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      Scaffold(
        body: MSXConsolePayoutView(
          create: () => MSXConsolePayoutController(
            dataSource: MSXConsoleCommissionMockDataSource(now: _now),
          ),
        ),
      ),
    );
    final l10n = consoleL10n(tester);
    expect(find.text(l10n.all), findsOneWidget);

    await tester.tap(find.byKey(MSXConsolePayoutView.typeKey));
    await tester.pumpAndSettle();
    await tester.tap(
      find.byKey(MSXPopupFilter.itemKey(MSXRebateType.contractRebate.name)),
    );
    await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
    await tester.pumpAndSettle();
    expect(
      find.descendant(
        of: find.byKey(MSXConsolePayoutView.typeKey),
        matching: find.text(l10n.partner_console_type_contract_rebate),
      ),
      findsOneWidget,
    );
    // 只改了草稿，表格仍包含其他类型
    expect(find.text(l10n.partner_console_type_spot_rebate), findsWidgets);

    await tester.tap(find.byKey(MSXConsolePayoutView.searchKey));
    await tester.pumpAndSettle();
    expect(find.text(l10n.partner_console_type_spot_rebate), findsNothing);
    expect(find.text('20000001'), findsOneWidget);
  });
}
