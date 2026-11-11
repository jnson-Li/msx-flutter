import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_page.dart';

/// 外壳页一级 Tab 的 TabController。
TabController consoleModuleController(WidgetTester tester) =>
    _consoleTabController(tester, MSXPartnerConsolePage.moduleTabsKey);

/// 当前可见模块页里二级 Tab 的 TabController。
TabController consoleSubController(WidgetTester tester) =>
    _consoleTabController(tester, MSXPartnerConsolePage.subTabsKey);

TabController _consoleTabController(WidgetTester tester, Key key) {
  final tabBar = find.descendant(
    of: find.byKey(key),
    matching: find.byType(TabBar),
  );
  return tester.widget<TabBar>(tabBar).controller!;
}
