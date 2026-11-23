import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_filter_bar.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_keyword_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_select_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_direct_client_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_order_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/query/msx_console_query_views.dart';
import 'package:msx/msx_widgets/msx_popup_filter.dart';
import '../msx_console_shell_test_helpers.dart';
import '../msx_console_test_app.dart';

/// 手动触发的关键词来源，模拟外壳跳转。
class _FakeKeywordSource implements MSXConsoleKeywordSource {
  _FakeKeywordSource(this.pending);

  String? pending;
  VoidCallback? _listener;

  void push(String keyword) {
    pending = keyword;
    _listener?.call();
  }

  @override
  String? takeKeyword() {
    final value = pending;
    pending = null;
    return value;
  }

  @override
  void Function() listen(VoidCallback onKeyword) {
    _listener = onKeyword;
    return () => _listener = null;
  }
}

String _searchText(WidgetTester tester) => tester
    .widget<TextField>(find.byKey(MSXConsoleSearchField.inputKey))
    .controller!
    .text;

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);
  tearDown(Get.reset);

  group('数据查询 Controller', () {
    test('合约持仓选择用户后点搜索才按该用户查询，数量保留原始张数', () async {
      final controller = MSXConsolePositionController(autoLoad: false);
      await controller.refreshList();
      expect(controller.items.length, 6);

      final users = await controller.users('zack');
      controller.pendingUser.value = users.single;
      expect(controller.filter.value, isNull);
      await controller.search();
      expect(controller.items.every((r) => r.uid == '329648558131'), isTrue);
      expect(controller.items.first.contracts, '1000');
    });

    test('充提汇总跟随筛选条件，用 Decimal 精确累加', () async {
      final controller = MSXConsoleTransferController(autoLoad: false);
      await controller.applyFilter(
        const MSXTransferFilter(opType: 0, uid: '329648558131'),
      );
      await pumpEventQueue();
      expect(
        controller.items.every((r) => r.type == MSXTransferType.deposit),
        isTrue,
      );
      // 第 1、7、13、19 条充值：100.5 + 700.5 + 1300.5 + 1900.5
      expect(controller.summary.value?.deposit, '4002');
      expect(controller.summary.value?.withdraw, '0');
    });

    test('资产按用户类型和上级合伙人筛选', () async {
      final controller = MSXConsoleAssetController(autoLoad: false);
      await controller.applyFilter(
        const MSXAssetFilter(userType: MSXQueryUserType.partner),
      );
      expect(controller.items.single.nickname, 'bob');

      await controller.applyFilter(const MSXAssetFilter(parentUid: '10000001'));
      expect(controller.items.single.uid, '329648558131');
    });

    test('订单可带入初始 UID，交易类型和交易对按市场区分', () async {
      final controller = MSXConsoleOrderController(
        market: MSXOrderMarket.contract,
        initialKeyword: '329648558148',
        autoLoad: false,
      );
      expect(controller.filter.value.keyword, '329648558148');
      await controller.refreshList();
      expect(controller.items.every((r) => r.uid == '329648558148'), isTrue);

      await controller.applyFilter(const MSXOrderFilter(
        side: MSXOrderSide.openLong,
        symbol: 'BTCUSDT',
      ));
      expect(
        controller.items.every(
          (r) => r.side == MSXOrderSide.openLong && r.symbol == 'BTCUSDT',
        ),
        isTrue,
      );
      expect(await controller.symbols(), contains('AAPLUSDT'));
      expect(MSXOrderSideX.of(MSXOrderMarket.spot), [
        MSXOrderSide.buy,
        MSXOrderSide.sell,
      ]);
    });
  });

  group('数据查询页面', () {
    testWidgets('资产查询不展示理财账户列', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const Scaffold(body: MSXConsoleAssetView()));
      final l10n = consoleL10n(tester);
      expect(find.text('理财账户'), findsNothing);
      expect(find.text('10.5'), findsNothing);

      final scrollArea = find.byKey(MSXConsoleScrollTable.scrollAreaKey);
      for (var i = 0; i < 2; i++) {
        await tester.timedDrag(
          scrollArea,
          const Offset(-220, 0),
          const Duration(milliseconds: 600),
        );
        await tester.pumpAndSettle();
      }

      // 横滑后仍无理财账户；用户类型列仍可展示
      expect(find.text('理财账户'), findsNothing);
      expect(find.text('10.5'), findsNothing);
      expect(
        find.text(l10n.partner_console_user_type).hitTestable(),
        findsOneWidget,
      );
    });

    testWidgets('合约持仓：与 Web 一致展示持仓量/可平（原始张数），选择用户后搜索', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
          tester, const Scaffold(body: MSXConsolePositionView()));
      final l10n = consoleL10n(tester);
      expect(
          find.text(l10n.partner_console_position_size_close), findsOneWidget);
      // 与 Web thousandSeparator 一致：大于 100 的数保留两位小数
      expect(find.text('1,000.00 / 800.00'), findsOneWidget);
      expect(find.text(l10n.partner_console_margin), findsOneWidget);
      expect(find.text('329648558148'), findsWidgets);

      await tester.tap(find.byKey(MSXConsolePositionView.userFieldKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXPopupFilter.itemKey('329648558131')));
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('329648558131(zackwu)'), findsOneWidget);

      await tester.tap(find.byKey(MSXConsolePositionView.searchKey));
      await tester.pumpAndSettle();
      expect(find.text('329648558148'), findsNothing);
    });

    testWidgets('合约持仓选择 UID：与 Web 一致没有「全部」，包含自己，无名称不带括号', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
          tester, const Scaffold(body: MSXConsolePositionView()));
      final l10n = consoleL10n(tester);

      await tester.tap(find.byKey(MSXConsolePositionView.userFieldKey));
      await tester.pumpAndSettle();
      expect(find.text(l10n.partner_console_select_user), findsOneWidget);
      expect(find.text('选择 UID'), findsOneWidget);
      expect(find.byKey(MSXPopupFilter.itemKey('')), findsNothing);
      expect(find.text(l10n.all), findsNothing);
      expect(find.text('328424962186'), findsOneWidget);
      expect(find.text('329648558148(alice)'), findsOneWidget);
      expect(find.textContaining('()'), findsNothing);

      // 选中自己后确定，再打开浮层重置并确定会清空选择
      await tester.tap(find.byKey(MSXPopupFilter.itemKey('328424962186')));
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('328424962186'), findsOneWidget);

      await tester.tap(find.byKey(MSXConsolePositionView.userFieldKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXConsoleSheetFooter.resetKey));
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text(l10n.partner_console_uid_partner_hint), findsOneWidget);
    });

    testWidgets('订单筛选的 UID 保留「全部」并包含自己', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const Scaffold(
          body: MSXConsoleOrderView(market: MSXOrderMarket.contract),
        ),
      );
      await tester.tap(find.byKey(MSXConsoleFilterBar.filterKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXConsoleOrderView.uidBoxKey));
      await tester.pumpAndSettle();
      expect(find.byKey(MSXPopupFilter.itemKey('')), findsOneWidget);
      expect(
          find.byKey(MSXPopupFilter.itemKey('328424962186')), findsOneWidget);
    });

    testWidgets('资产查询上级合伙人选项与 Web 一致不包含自己', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const Scaffold(body: MSXConsoleAssetView()));
      final l10n = consoleL10n(tester);
      await tester.tap(find.byKey(MSXConsoleFilterBar.filterKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXConsoleAssetView.parentBoxKey));
      await tester.pumpAndSettle();
      expect(find.text(l10n.partner_console_parent_partner), findsWidgets);
      expect(
          find.byKey(MSXPopupFilter.itemKey('329648558131')), findsOneWidget);
      expect(find.byKey(MSXPopupFilter.itemKey('328424962186')), findsNothing);
    });

    testWidgets('充提筛选操作类型与 Web 一致：全部 + 7 种，选中后按 opType 原值筛选', (tester) async {
      await setUpConsoleTest(tester);
      late MSXConsoleTransferController controller;
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleTransferView(
            create: () => controller = MSXConsoleTransferController(),
          ),
        ),
      );
      final l10n = consoleL10n(tester);

      await tester.tap(find.byKey(MSXConsoleFilterBar.filterKey));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(MSXConsoleTransferView.typeBoxKey));
      await tester.pumpAndSettle();
      expect(find.byKey(MSXPopupFilter.itemKey('')), findsOneWidget);
      final labels = [
        l10n.partner_console_deposit,
        l10n.partner_console_withdraw,
        l10n.partner_console_op_buy,
        l10n.partner_console_op_sell,
        l10n.partner_console_op_transfer_in,
        l10n.partner_console_op_transfer_out,
        l10n.partner_console_op_jupay_sell,
      ];
      expect(MSXTransferLabels.opTypes, [0, 1, 2, 3, 4, 5, 6]);
      for (final opType in MSXTransferLabels.opTypes) {
        expect(
          find.descendant(
            of: find.byKey(MSXPopupFilter.itemKey('$opType')),
            matching: find.text(labels[opType]),
          ),
          findsOneWidget,
        );
      }

      await tester.tap(find.byKey(MSXPopupFilter.itemKey('5')));
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey).last);
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(MSXConsoleTransferView.typeBoxKey),
          matching: find.text(l10n.partner_console_op_transfer_out),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey).last);
      await tester.pumpAndSettle();
      expect(controller.filter.value.opType, 5);
    });

    testWidgets('充提查询展示汇总卡片', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
          tester, const Scaffold(body: MSXConsoleTransferView()));
      final l10n = consoleL10n(tester);
      expect(find.text(l10n.partner_console_total_deposit), findsOneWidget);
      expect(find.text(l10n.partner_console_total_withdraw), findsOneWidget);
      expect(find.text('--'), findsNothing);
    });

    testWidgets('资产查询筛选条左侧为用户类型，切换后重新查询', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const Scaffold(body: MSXConsoleAssetView()));
      final l10n = consoleL10n(tester);
      expect(find.text(l10n.partner_console_all_users), findsOneWidget);

      await tester.tap(find.byKey(MSXConsoleFilterBar.timeKey));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(MSXPopupFilter.itemKey(MSXQueryUserType.partner.name)),
      );
      await tester.tap(find.byKey(MSXConsoleSheetFooter.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('bob'), findsOneWidget);
      expect(find.text('zackwu'), findsNothing);
    });

    testWidgets('订单页使用带入的关键词，页面存在时再次带入会替换查询', (tester) async {
      await setUpConsoleTest(tester);
      final source = _FakeKeywordSource('329648558131');
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleOrderView(
            market: MSXOrderMarket.contract,
            keywordSource: source,
          ),
        ),
      );
      expect(_searchText(tester), '329648558131');
      expect(find.text('329648558148'), findsNothing);

      source.push('329648558148');
      await tester.pumpAndSettle();
      expect(_searchText(tester), '329648558148');
      expect(source.pending, isNull);
    });
  });

  testWidgets('直属直客点击查看订单，切到合约订单并预填 UID', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(
      tester,
      const MSXPartnerConsolePage(initialTab: MSXConsoleTab.directClient),
    );

    final action = find.byKey(
      MSXConsoleDirectClientView.viewOrdersKey('329648558131'),
    );
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();

    expect(consoleModuleController(tester).index,
        MSXConsoleModule.dataQuery.index);
    expect(consoleSubController(tester).index,
        MSXConsoleModule.dataQuery.tabs.indexOf(MSXConsoleTab.contractOrder));
    final slot = find.byKey(
      MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.contractOrder),
    );
    final search = find.descendant(
      of: slot,
      matching: find.byKey(MSXConsoleSearchField.inputKey),
    );
    expect(tester.widget<TextField>(search).controller!.text, '329648558131');
  });
}
