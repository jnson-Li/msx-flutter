import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_scroll_table.dart';
import 'package:msx/msx_invitation/msx_partner_console/dashboard/widgets/msx_dashboard_invite_cards.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_page.dart';

import 'msx_console_shell_test_helpers.dart';
import 'msx_console_test_app.dart';

Rect _contentRect(WidgetTester tester) {
  final scaffoldBody = tester.getRect(find.byType(Scaffold).first);
  final moduleTabs =
      tester.getRect(find.byKey(MSXPartnerConsolePage.moduleTabsKey));
  return Rect.fromLTRB(
    scaffoldBody.left,
    moduleTabs.bottom,
    scaffoldBody.right,
    scaffoldBody.bottom,
  );
}

/// 内容区内的拖动起点：取底部或顶部，避开横向滚动表格（表格内横滑只滚动表格）。
Offset _dragStart(WidgetTester tester) {
  final rect = _contentRect(tester);
  final tables = find.byKey(MSXConsoleScrollTable.scrollAreaKey);
  final tableRects = [
    for (var i = 0; i < tables.evaluate().length; i++)
      tester.getRect(tables.at(i)),
  ];
  return [
    Offset(rect.center.dx, rect.bottom - 24),
    Offset(rect.center.dx, rect.top + 60),
  ].firstWhere((point) => tableRects.every((t) => !t.contains(point)));
}

Future<void> _swipe(WidgetTester tester, {required bool toNext}) async {
  final width = _contentRect(tester).width;
  await tester.dragFrom(
    _dragStart(tester),
    Offset(toNext ? -width * 0.8 : width * 0.8, 0),
  );
  await tester.pumpAndSettle();
}

/// 断言一级、二级 Tab 的选中项和可见内容都指向 [tab]。
void _expectCurrent(WidgetTester tester, MSXConsoleTab tab) {
  expect(consoleModuleController(tester).index, tab.module.index);
  if (tab.module.hasSubTabs) {
    expect(
      consoleSubController(tester).index,
      tab.module.tabs.indexOf(tab),
    );
  } else {
    expect(find.byKey(MSXPartnerConsolePage.subTabsKey), findsNothing);
  }
  expect(find.byKey(MSXPartnerConsolePage.tabSlotKey(tab)), findsOneWidget);
}

Finder _slot(MSXConsoleTab tab) => find.byKey(
      MSXPartnerConsolePage.tabSlotKey(tab),
      skipOffstage: false,
    );

Finder _moduleTab(MSXConsoleModule module) =>
    find.byKey(MSXPartnerConsolePage.moduleTabKey(module));

/// 在数据看板点「最近 30 天注册 · 更多」，页面内跳到我的表现 · 直属直客。
Future<void> _tapDashboardMore(WidgetTester tester) async {
  final more = find.byKey(MSXDashboardRegistrationCard.moreKey);
  await tester.ensureVisible(more);
  await tester.pumpAndSettle();
  await tester.tap(more);
  await tester.pumpAndSettle();
}

void main() {
  tearDown(Get.reset);

  group('内容区左右滑动', () {
    testWidgets('模块内左滑只切换二级 Tab', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(
            initialTab: MSXConsoleTab.contractCommission),
      );

      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.spotCommission);

      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.payoutRecord);
    });

    testWidgets('推广工具只有邀请码一页时继续左滑，直接切到下一模块', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.inviteCode),
      );

      // 推广工具只剩邀请码一页（短链接已隐藏），左滑直接进入佣金明细
      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.contractCommission);
    });

    testWidgets('二级 Tab 在开头时继续右滑回到上一模块，落在该模块停留过的二级页', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.inviteCode),
      );

      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.contractCommission);

      await _swipe(tester, toNext: false);
      _expectCurrent(tester, MSXConsoleTab.inviteCode);
    });

    testWidgets('首次滑入的模块落在它的第一个二级页', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(
          initialTab: MSXConsoleTab.contractCommission,
        ),
      );

      await _swipe(tester, toNext: false);
      _expectCurrent(tester, MSXConsoleTab.inviteCode);
    });

    testWidgets('多页模块与单页模块之间来回滑动', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.inviteCode),
      );

      await _swipe(tester, toNext: false);
      _expectCurrent(tester, MSXConsoleTab.dashboard);

      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.inviteCode);
    });

    testWidgets('数据看板继续右滑时停在原页', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const MSXPartnerConsolePage());

      await _swipe(tester, toNext: false);
      _expectCurrent(tester, MSXConsoleTab.dashboard);
    });

    testWidgets('风控规则继续左滑时停在原页', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.riskRule),
      );

      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.riskRule);
    });

    testWidgets('拖动过程中一级 Tab 指示动画跟随手指，未过半松手回弹', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const MSXPartnerConsolePage());
      final width = _contentRect(tester).width;
      final animation = consoleModuleController(tester).animation!;

      final gesture = await tester.startGesture(_dragStart(tester));
      await gesture.moveBy(Offset(-width * 0.1, 0));
      await tester.pump();
      await gesture.moveBy(Offset(-width * 0.2, 0));
      await tester.pump();

      expect(animation.value, greaterThan(0.1));
      expect(animation.value, lessThan(0.5));
      expect(consoleModuleController(tester).index, 0);

      await tester.pump(const Duration(seconds: 1));
      await gesture.up();
      await tester.pumpAndSettle();

      expect(animation.value, 0);
      _expectCurrent(tester, MSXConsoleTab.dashboard);
    });

    testWidgets('在横向表格内滑动只滚动表格，不切换 Tab', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(
          initialTab: MSXConsoleTab.contractCommission,
        ),
      );
      final table = find.byKey(MSXConsoleScrollTable.scrollAreaKey).first;
      final position = tester
          .state<ScrollableState>(
            find.descendant(of: table, matching: find.byType(Scrollable)),
          )
          .position;
      expect(position.maxScrollExtent, greaterThan(0));

      await tester.drag(table, const Offset(-200, 0));
      await tester.pumpAndSettle();

      _expectCurrent(tester, MSXConsoleTab.contractCommission);
      expect(position.pixels, greaterThan(0));
    });

    testWidgets('滑走再滑回来保留同一个页面状态', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.inviteCode),
      );
      final stateBefore = tester.state(_slot(MSXConsoleTab.inviteCode));

      await _swipe(tester, toNext: false);
      _expectCurrent(tester, MSXConsoleTab.dashboard);
      await _swipe(tester, toNext: true);

      _expectCurrent(tester, MSXConsoleTab.inviteCode);
      expect(
        identical(tester.state(_slot(MSXConsoleTab.inviteCode)), stateBefore),
        isTrue,
      );
    });

    testWidgets('滑动切页时收起输入框键盘', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.contractOrder),
      );
      final input = find.byType(EditableText).first;
      await tester.tap(input);
      await tester.pump();
      final focusNode = tester.widget<EditableText>(input).focusNode;
      expect(focusNode.hasFocus, isTrue);

      await _swipe(tester, toNext: true);

      _expectCurrent(tester, MSXConsoleTab.spotOrder);
      expect(focusNode.hasFocus, isFalse);
    });
  });

  group('点击切换', () {
    testWidgets('点击远处的一级 Tab 时不创建中间模块的页面', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const MSXPartnerConsolePage());

      final riskRuleTab = _moduleTab(MSXConsoleModule.riskRule);
      await tester.ensureVisible(riskRuleTab);
      await tester.pumpAndSettle();
      await tester.tap(riskRuleTab);
      await tester.pumpAndSettle();

      _expectCurrent(tester, MSXConsoleTab.riskRule);
      for (final tab in MSXConsoleTab.values) {
        if (tab == MSXConsoleTab.dashboard || tab == MSXConsoleTab.riskRule) {
          continue;
        }
        expect(_slot(tab), findsNothing, reason: '${tab.id} 不应被创建');
      }
    });

    testWidgets('点击一级 Tab 回到该模块上次停留的二级页，之后可继续滑动', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.payoutRecord),
      );

      await tester.tap(_moduleTab(MSXConsoleModule.dashboard));
      await tester.pumpAndSettle();
      _expectCurrent(tester, MSXConsoleTab.dashboard);

      await tester.tap(_moduleTab(MSXConsoleModule.commission));
      await tester.pumpAndSettle();
      _expectCurrent(tester, MSXConsoleTab.payoutRecord);

      await _swipe(tester, toNext: false);
      _expectCurrent(tester, MSXConsoleTab.spotCommission);
    });

    testWidgets('二级 Tab 在末尾时继续左滑带动一级切到下一模块', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(
            initialTab: MSXConsoleTab.performanceInviteCode),
      );

      // 我的表现的最后一个可见二级页是邀请码（短链接已隐藏），继续左滑进入数据查询
      await _swipe(tester, toNext: true);
      _expectCurrent(tester, MSXConsoleTab.position);
    });

    testWidgets('页面内跳到其他模块的二级页，一级、二级同时切换', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.inviteCode),
      );
      await tester.tap(_moduleTab(MSXConsoleModule.dashboard));
      await tester.pumpAndSettle();

      await _tapDashboardMore(tester);
      _expectCurrent(tester, MSXConsoleTab.directClient);

      await tester.tap(_moduleTab(MSXConsoleModule.promotion));
      await tester.pumpAndSettle();
      _expectCurrent(tester, MSXConsoleTab.inviteCode);
    });
  });

  group('Tab 栏样式与跟随', () {
    testWidgets('一级 Tab 选中项与未选中项字号、字重一致', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const MSXPartnerConsolePage());

      TextStyle? styleOf(MSXConsoleModule module) => tester
          .widget<RichText>(
            find.descendant(
              of: _moduleTab(module),
              matching: find.byType(RichText),
            ),
          )
          .text
          .style;

      final selected = styleOf(MSXConsoleModule.dashboard);
      final unselected = styleOf(MSXConsoleModule.promotion);
      expect(selected?.fontSize, 16);
      expect(unselected?.fontSize, selected?.fontSize);
      expect(unselected?.fontWeight, selected?.fontWeight);
      expect(unselected?.color, isNot(selected?.color));
    });

    testWidgets('初始打开屏幕外的模块时一级 Tab 直接定位到可视区', (tester) async {
      await setUpConsoleTest(tester);
      tester.view.physicalSize = const Size(900, 2532);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.riskRule),
      );
      final screenWidth =
          tester.view.physicalSize.width / tester.view.devicePixelRatio;

      final riskRuleTab = tester.getRect(_moduleTab(MSXConsoleModule.riskRule));
      expect(riskRuleTab.right, lessThanOrEqualTo(screenWidth));
    });
  });
}
