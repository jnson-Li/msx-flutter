import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/msx_partner_console_menu.dart';

import 'msx_console_test_app.dart';

void main() {
  group('合伙人后台模块配置', () {
    test('六个一级模块按设计稿顺序排列', () {
      expect(MSXConsoleModule.values, [
        MSXConsoleModule.dashboard,
        MSXConsoleModule.promotion,
        MSXConsoleModule.commission,
        MSXConsoleModule.performance,
        MSXConsoleModule.dataQuery,
        MSXConsoleModule.riskRule,
      ]);
    });

    test('每个模块的二级页与设计稿一致', () {
      expect(MSXConsoleModule.dashboard.tabs, [MSXConsoleTab.dashboard]);
      expect(MSXConsoleModule.promotion.tabs, [
        MSXConsoleTab.inviteCode,
      ]);
      expect(MSXConsoleModule.commission.tabs, [
        MSXConsoleTab.contractCommission,
        MSXConsoleTab.spotCommission,
        MSXConsoleTab.payoutRecord,
      ]);
      expect(MSXConsoleModule.performance.tabs, [
        MSXConsoleTab.directClient,
        MSXConsoleTab.partner,
        MSXConsoleTab.performanceInviteCode,
      ]);
      expect(MSXConsoleModule.dataQuery.tabs, [
        MSXConsoleTab.position,
        MSXConsoleTab.depositWithdraw,
        MSXConsoleTab.asset,
        MSXConsoleTab.contractOrder,
        MSXConsoleTab.spotOrder,
      ]);
      expect(MSXConsoleModule.riskRule.tabs, [MSXConsoleTab.riskRule]);
    });

    test('我的注册页暂时隐藏，不在推广工具的二级 Tab 中，打开时回落到邀请码', () {
      expect(MSXConsoleTab.registerPage.isHidden, isTrue);
      expect(
        MSXConsoleModule.promotion.tabs,
        isNot(contains(MSXConsoleTab.registerPage)),
      );
      expect(MSXConsoleTab.registerPage.visible, MSXConsoleTab.inviteCode);
    });

    test('短链接暂时隐藏：推广工具和我的表现都不展示，打开时回落到各自模块默认页', () {
      expect(MSXConsoleTab.shortLink.isHidden, isTrue);
      expect(MSXConsoleTab.performanceShortLink.isHidden, isTrue);
      expect(
        MSXConsoleModule.promotion.tabs,
        isNot(contains(MSXConsoleTab.shortLink)),
      );
      expect(
        MSXConsoleModule.performance.tabs,
        isNot(contains(MSXConsoleTab.performanceShortLink)),
      );
      expect(MSXConsoleTab.shortLink.visible, MSXConsoleTab.inviteCode);
      expect(
        MSXConsoleTab.performanceShortLink.visible,
        MSXConsoleTab.directClient,
      );
    });

    test('只有单页的模块不展示二级 Tab', () {
      expect(MSXConsoleModule.dashboard.hasSubTabs, isFalse);
      expect(MSXConsoleModule.riskRule.hasSubTabs, isFalse);
      // 短链接隐藏后推广工具只剩邀请码，但仍保留二级 Tab 栏
      expect(MSXConsoleModule.promotion.hasSubTabs, isTrue);
      expect(MSXConsoleModule.performance.hasSubTabs, isTrue);
      expect(MSXConsoleModule.dataQuery.hasSubTabs, isTrue);
    });

    test('路由标识唯一，且可以反查', () {
      final moduleIds = MSXConsoleModule.values.map((e) => e.id).toSet();
      final tabIds = MSXConsoleTab.values.map((e) => e.id).toSet();
      expect(moduleIds.length, MSXConsoleModule.values.length);
      expect(tabIds.length, MSXConsoleTab.values.length);
      for (final tab in MSXConsoleTab.values) {
        expect(MSXConsoleTab.fromId(tab.id), tab);
      }
      for (final module in MSXConsoleModule.values) {
        expect(MSXConsoleModule.fromId(module.id), module);
      }
    });
  });

  group('合伙人后台路由参数解析', () {
    test('二级页与模块匹配时打开该二级页', () {
      expect(
        MSXConsoleTab.resolve(module: 'commission', tab: 'payout_record'),
        MSXConsoleTab.payoutRecord,
      );
    });

    test('只传二级页时按二级页打开', () {
      expect(MSXConsoleTab.resolve(tab: 'spot_order'), MSXConsoleTab.spotOrder);
    });

    test('只传模块时打开模块第一个二级页', () {
      expect(
        MSXConsoleTab.resolve(module: 'performance'),
        MSXConsoleTab.directClient,
      );
    });

    test('二级页与模块不匹配时打开模块默认页', () {
      expect(
        MSXConsoleTab.resolve(module: 'promotion', tab: 'spot_order'),
        MSXConsoleTab.inviteCode,
      );
    });

    test('链接指向隐藏的我的注册页时打开推广工具默认页', () {
      expect(
        MSXConsoleTab.resolve(tab: 'register_page'),
        MSXConsoleTab.inviteCode,
      );
      expect(
        MSXConsoleTab.resolve(module: 'promotion', tab: 'register_page'),
        MSXConsoleTab.inviteCode,
      );
    });

    test('链接指向隐藏的短链接时打开所属模块默认页', () {
      expect(
        MSXConsoleTab.resolve(tab: 'short_link'),
        MSXConsoleTab.inviteCode,
      );
      expect(
        MSXConsoleTab.resolve(module: 'promotion', tab: 'short_link'),
        MSXConsoleTab.inviteCode,
      );
      expect(
        MSXConsoleTab.resolve(tab: 'performance_short_link'),
        MSXConsoleTab.directClient,
      );
      expect(
        MSXConsoleTab.resolve(
            module: 'performance', tab: 'performance_short_link'),
        MSXConsoleTab.directClient,
      );
    });

    test('缺失或非法参数回落到数据看板', () {
      expect(MSXConsoleTab.resolve(), MSXConsoleTab.dashboard);
      expect(
        MSXConsoleTab.resolve(module: 'unknown', tab: 'unknown'),
        MSXConsoleTab.dashboard,
      );
      expect(
          MSXConsoleTab.resolve(module: '', tab: ''), MSXConsoleTab.dashboard);
    });
  });

  testWidgets('所有模块和二级页都有中文文案', (tester) async {
    await setUpConsoleTest(tester);
    await pumpConsoleApp(tester, const Scaffold());
    final l10n = consoleL10n(tester);

    for (final module in MSXConsoleModule.values) {
      expect(module.label(l10n), isNotEmpty);
    }
    for (final tab in MSXConsoleTab.values) {
      expect(tab.label(l10n), isNotEmpty);
    }
    expect(MSXConsoleTab.contractCommission.label(l10n), '合约');
    expect(MSXConsoleModule.dataQuery.label(l10n), '数据查询');
  });
}
