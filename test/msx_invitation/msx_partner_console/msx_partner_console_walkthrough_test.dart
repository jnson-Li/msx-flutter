import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

/// 走查：每个二级页在深色主题、英文长文案和 320 宽小屏下都能正常渲染，不出现布局溢出。
void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);
  tearDown(Get.reset);

  Future<void> pumpTab(
    WidgetTester tester,
    MSXConsoleTab tab, {
    required MSXAppThemeData theme,
    required Locale locale,
  }) async {
    await Lokalise.initMock();
    tester.view.physicalSize = const Size(960, 1704);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MSXAppTheme(
        theme: theme,
        child: MaterialApp(
          locale: locale,
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: MSXPartnerConsolePage(initialTab: tab),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  final visibleTabs = [
    for (final module in MSXConsoleModule.values) ...module.tabs,
  ];
  for (final tab in visibleTabs) {
    testWidgets('${tab.id} 深色主题 + 英文 + 小屏渲染无异常', (tester) async {
      await pumpTab(
        tester,
        tab,
        theme: MSXAppThemeData.dark(),
        locale: const Locale('en'),
      );
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(MSXPartnerConsolePage.tabSlotKey(tab)),
        findsOneWidget,
      );
    });
  }

  testWidgets('浅色主题 + 简体中文小屏渲染数据看板无异常', (tester) async {
    await pumpTab(
      tester,
      MSXConsoleTab.dashboard,
      theme: MSXAppThemeData.light(),
      locale: const Locale('zh', 'CN'),
    );
    expect(tester.takeException(), isNull);
  });
}
