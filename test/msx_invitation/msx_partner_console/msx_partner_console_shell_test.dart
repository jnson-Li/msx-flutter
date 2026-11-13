import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_controller_scope.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_page.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_shell_controller.dart';
import 'msx_console_shell_test_helpers.dart';
import 'msx_console_test_app.dart';

class _LifecycleController extends GetxController {
  int initCount = 0;
  int closeCount = 0;

  @override
  void onInit() {
    super.onInit();
    initCount++;
  }

  @override
  void onClose() {
    closeCount++;
    super.onClose();
  }
}

Finder _moduleTab(MSXConsoleModule module) =>
    find.byKey(MSXPartnerConsolePage.moduleTabKey(module));

Finder _subTab(MSXConsoleTab tab) =>
    find.byKey(MSXPartnerConsolePage.subTabKey(tab));

void main() {
  tearDown(Get.reset);

  group('外壳导航状态', () {
    test('默认打开数据看板', () {
      final controller = MSXPartnerConsoleShellController();
      expect(controller.current.value, MSXConsoleTab.dashboard);
    });

    test('首次切换模块打开模块默认页', () {
      final controller = MSXPartnerConsoleShellController();
      controller.selectModule(MSXConsoleModule.commission);
      expect(controller.current.value, MSXConsoleTab.contractCommission);
    });

    test('切回模块时恢复上次停留的二级页', () {
      final controller = MSXPartnerConsoleShellController();
      controller.selectTab(MSXConsoleTab.payoutRecord);
      controller.selectModule(MSXConsoleModule.dashboard);
      controller.selectModule(MSXConsoleModule.commission);
      expect(controller.current.value, MSXConsoleTab.payoutRecord);
    });

    test('隐藏的二级页不会成为当前页，回落到所属模块默认页', () {
      final controller = MSXPartnerConsoleShellController(
        initialTab: MSXConsoleTab.registerPage,
      );
      expect(controller.current.value, MSXConsoleTab.inviteCode);

      controller.selectTab(MSXConsoleTab.shortLink);
      controller.selectTab(MSXConsoleTab.registerPage);
      expect(controller.current.value, MSXConsoleTab.inviteCode);

      controller.selectModule(MSXConsoleModule.dashboard);
      controller.selectModule(MSXConsoleModule.promotion);
      expect(controller.current.value, MSXConsoleTab.inviteCode);
    });

    test('带关键词跳转时切到目标页，关键词只能取走一次', () {
      final controller = MSXPartnerConsoleShellController();
      controller.openWithKeyword(MSXConsoleTab.contractOrder, '329648558131');
      expect(controller.current.value, MSXConsoleTab.contractOrder);
      expect(
          controller.takeKeyword(MSXConsoleTab.contractOrder), '329648558131');
      expect(controller.takeKeyword(MSXConsoleTab.contractOrder), isNull);
    });

    test('指定初始二级页时直接打开', () {
      final controller =
          MSXPartnerConsoleShellController(initialTab: MSXConsoleTab.asset);
      expect(controller.currentModule, MSXConsoleModule.dataQuery);
      controller.selectModule(MSXConsoleModule.promotion);
      controller.selectModule(MSXConsoleModule.dataQuery);
      expect(controller.current.value, MSXConsoleTab.asset);
    });
  });

  testWidgets('Controller 随 Widget 注册和释放', (tester) async {
    final controller = _LifecycleController();
    final show = ValueNotifier<bool>(true);
    await tester.pumpWidget(
      ValueListenableBuilder<bool>(
        valueListenable: show,
        builder: (context, visible, _) => visible
            ? MSXConsoleControllerScope<_LifecycleController>(
                create: () => controller,
                builder: (context, c) => const SizedBox(),
              )
            : const SizedBox(),
      ),
    );
    expect(controller.initCount, 1);
    expect(controller.closeCount, 0);

    show.value = false;
    await tester.pump();
    expect(controller.closeCount, 1);
    expect(Get.isRegistered<_LifecycleController>(), isFalse);
  });

  group('外壳页', () {
    testWidgets('数据看板没有二级 Tab，切到多页模块后展示二级 Tab', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const MSXPartnerConsolePage());
      final l10n = consoleL10n(tester);

      expect(find.text(l10n.partner_console_title), findsOneWidget);
      expect(
        find.byKey(const Key('partner_console_menu_button')),
        findsNothing,
      );
      expect(find.byKey(MSXPartnerConsolePage.subTabsKey), findsNothing);

      await tester.tap(_moduleTab(MSXConsoleModule.commission));
      await tester.pumpAndSettle();

      expect(find.byKey(MSXPartnerConsolePage.subTabsKey), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(MSXPartnerConsolePage.subTabsKey),
          matching: find.text(l10n.partner_console_tab_payout_record),
        ),
        findsOneWidget,
      );
    });

    testWidgets('推广工具只展示邀请码一个二级 Tab 且默认选中，短链接和我的注册页都不可见', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.registerPage),
      );
      final l10n = consoleL10n(tester);
      final subTabs = find.byKey(MSXPartnerConsolePage.subTabsKey);

      // 隐藏页回落到邀请码；二级 Tab 栏保留，只有邀请码一项且选中
      expect(consoleSubController(tester).length, 1);
      expect(consoleSubController(tester).index, 0);
      expect(
        find.descendant(
          of: subTabs,
          matching: find.text(l10n.partner_console_tab_invite_code),
        ),
        findsOneWidget,
      );
      expect(
        find.byKey(
          MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.inviteCode),
          skipOffstage: false,
        ),
        findsOneWidget,
      );
      expect(find.text(l10n.partner_console_tab_short_link), findsNothing);
      expect(find.text(l10n.partner_console_tab_register_page), findsNothing);
      for (final hidden in [
        MSXConsoleTab.shortLink,
        MSXConsoleTab.registerPage,
      ]) {
        expect(
          find.byKey(
            MSXPartnerConsolePage.tabSlotKey(hidden),
            skipOffstage: false,
          ),
          findsNothing,
          reason: '${hidden.id} 不应被创建',
        );
      }
    });

    testWidgets('我的表现只展示直属直客、合伙人、邀请码三个二级 Tab，不展示短链接', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(
          initialTab: MSXConsoleTab.performanceShortLink,
        ),
      );
      final l10n = consoleL10n(tester);
      final subTabs = find.byKey(MSXPartnerConsolePage.subTabsKey);

      // 指向隐藏的短链接表现时回落到我的表现默认页（直属直客）
      expect(consoleSubController(tester).length, 3);
      expect(consoleSubController(tester).index, 0);
      expect(
        find.byKey(
          MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.directClient),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: subTabs,
          matching: find.text(l10n.partner_console_tab_invite_code),
        ),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: subTabs,
          matching: find.text(l10n.partner_console_tab_short_link),
        ),
        findsNothing,
      );
      expect(
        find.byKey(
          MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.performanceShortLink),
          skipOffstage: false,
        ),
        findsNothing,
      );
    });

    testWidgets('通过初始参数直接打开指定二级页', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.spotOrder),
      );
      final l10n = consoleL10n(tester);

      expect(consoleModuleController(tester).index,
          MSXConsoleModule.dataQuery.index);
      expect(consoleSubController(tester).index, 4);
      expect(
        find.byKey(MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.spotOrder)),
        findsOneWidget,
      );
      expect(find.text(l10n.partner_console_tab_spot_order), findsWidgets);
    });

    testWidgets('二级页切走再回来保留同一个页面状态', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const MSXPartnerConsolePage(initialTab: MSXConsoleTab.directClient),
      );
      final slot = find.byKey(
        MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.directClient),
        skipOffstage: false,
      );
      final stateBefore = tester.state(slot);

      await tester.tap(_subTab(MSXConsoleTab.partner));
      await tester.pumpAndSettle();
      expect(
        find.byKey(MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.partner)),
        findsOneWidget,
      );

      await tester.tap(_subTab(MSXConsoleTab.directClient));
      await tester.pumpAndSettle();
      expect(identical(tester.state(slot), stateBefore), isTrue);
    });

    testWidgets('未访问过的二级页不会提前创建', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(tester, const MSXPartnerConsolePage());
      expect(
        find.byKey(
          MSXPartnerConsolePage.tabSlotKey(MSXConsoleTab.contractOrder),
          skipOffstage: false,
        ),
        findsNothing,
      );
    });
  });
}
