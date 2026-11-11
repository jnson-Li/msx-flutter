import 'package:decimal/decimal.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_mock.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_direct_client_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_partner_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/msx_console_performance_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/performance/widgets/msx_performance_sheets.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_invite_code_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_short_link_view.dart';

import '../msx_console_test_app.dart';
import '../promotion/msx_console_promotion_test_helpers.dart';

/// 数据源调用记录：校验升级 / 修改提交的内容
class _RecordingSource extends MSXConsolePerformanceMockDataSource {
  final List<MSXPartnerRateDraft> upgrades = [];
  final List<MSXPartnerRateDraft> edits = [];

  @override
  Future<void> upgradeToPartner(MSXPartnerRateDraft draft) {
    upgrades.add(draft);
    return super.upgradeToPartner(draft);
  }

  @override
  Future<void> updatePartner(MSXPartnerRateDraft draft) {
    edits.add(draft);
    return super.updatePartner(draft);
  }
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  setUp(() => MSXConsoleMock.latency = Duration.zero);
  tearDown(Get.reset);

  group('返佣比例输入规则（与 Web 升级 / 修改合伙人一致）', () {
    MSXRateError? check(String input, {String min = '0'}) =>
        MSXPartnerRateRules.validate(
          input,
          maxRate: '0.45',
          minRate: min,
          platformRate: '0.4',
        );

    test('必填、格式、上下限和平台上限', () {
      expect(check(''), MSXRateError.required);
      expect(check('abc'), MSXRateError.invalid);
      expect(check('1.234'), MSXRateError.invalid);
      expect(check('10', min: '0.2'), MSXRateError.belowMin);
      expect(check('46'), MSXRateError.aboveMax);
      expect(check('42'), MSXRateError.unsupported);
      expect(check('40'), isNull);
      expect(check('20', min: '0.2'), isNull);
    });

    test('百分数与小数比例精确互转', () {
      expect(MSXPartnerRateRules.rateOf('12.5'), Decimal.parse('0.125'));
      expect(MSXPartnerRateRules.rateOf('30'), Decimal.parse('0.3'));
      expect(MSXPartnerRateRules.percentOf('0.455'), Decimal.parse('45.5'));
      expect(MSXPartnerRateRules.percentOf('abc'), Decimal.zero);
    });
  });

  group('我的表现 Controller', () {
    test('自己不能升级也不能查看余额，非直客不能升级', () async {
      final controller = MSXConsoleDirectClientController(
        currentUid: () => '329648558131',
        autoLoad: false,
      );
      await controller.refreshList();
      final self = controller.items[0];
      final client = controller.items[1];
      final channel = controller.items[2];
      expect(controller.ops.isSelf(self.uid), isTrue);
      expect(controller.canUpgrade(self), isFalse);
      expect(controller.canUpgrade(client), isTrue);
      expect(channel.role, MSXDirectClientRole.channel);
      expect(controller.canUpgrade(channel), isFalse);
    });

    test('修改备注成功后重新加载列表', () async {
      final controller = MSXConsoleDirectClientController(autoLoad: false);
      await controller.refreshList();
      final uid = controller.items[1].uid;
      expect(await controller.saveRemark(uid, '重点客户'), isTrue);
      expect(controller.items[1].remark, '重点客户');
    });

    test('合伙人逐级查看下级并返回上级，重置时回到第一层', () async {
      final controller = MSXConsolePartnerController(autoLoad: false);
      await controller.refreshList();
      await controller.viewLower('10000002');
      expect(controller.filter.value.uid, '10000002');
      expect(controller.superiors, ['']);
      await controller.viewLower('10000003');
      expect(controller.superiors, ['', '10000002']);

      await controller.backToSuperior();
      expect(controller.filter.value.uid, '10000002');
      await controller.resetFilter();
      expect(controller.superiors, isEmpty);
      expect(controller.filter.value.uid, '');
    });

    test('写操作失败返回 false', () async {
      final controller = MSXConsoleDirectClientController(
        dataSource: MSXConsolePerformanceMockDataSource(
          scenario: MSXConsoleMockScenario.error,
        ),
        autoLoad: false,
      );
      expect(await controller.saveRemark('1', 'x'), isFalse);
    });
  });

  group('我的表现页面操作', () {
    testWidgets('非直客的升级按钮置灰；升级表单校验上限后提交', (tester) async {
      await setUpConsoleTest(tester);
      final source = _RecordingSource();
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleDirectClientView(
            onViewOrders: (_) {},
            create: () => MSXConsoleDirectClientController(dataSource: source),
          ),
        ),
      );
      final l10n = consoleL10n(tester);

      // 第三行是渠道，不能升级
      await _tapVisible(
        tester,
        find.byKey(MSXConsoleDirectClientView.upgradeKey('329648558165')),
      );
      expect(find.byType(MSXPartnerRatePanel), findsNothing);

      await _tapVisible(
        tester,
        find.byKey(MSXConsoleDirectClientView.upgradeKey('329648558148')),
      );
      expect(find.byType(MSXPartnerRatePanel), findsOneWidget);
      await tester.enterText(
          promotionField(MSXPartnerRatePanel.nameKey), '新合伙人');
      await tester.enterText(promotionField(MSXPartnerRatePanel.spotKey), '50');
      await tester.enterText(
          promotionField(MSXPartnerRatePanel.futuresKey), '20');
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pump();
      // 现货上限 40%
      expect(find.text(l10n.partner_console_max_rebate('40%')), findsOneWidget);
      expect(source.upgrades, isEmpty);

      await tester.enterText(promotionField(MSXPartnerRatePanel.spotKey), '30');
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.byType(MSXPartnerRatePanel), findsNothing);
      final draft = source.upgrades.single;
      expect(draft.uid, '329648558148');
      expect(draft.name, '新合伙人');
      expect(draft.spotPercent, '30');
      expect(draft.futuresPercent, '20');
    });

    testWidgets('查看余额弹窗展示总资产、现货和合约账户', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleDirectClientView(onViewOrders: (_) {})),
      );
      final l10n = consoleL10n(tester);
      await _tapVisible(
        tester,
        find.byKey(MSXConsoleDirectClientView.viewAssetKey('329648558148')),
      );
      expect(find.byType(MSXUserBalancePanel), findsOneWidget);
      expect(find.text(l10n.partner_console_asset_detail), findsOneWidget);
      expect(find.text('1,250.36 USDT'), findsOneWidget);
      expect(find.text('500.16 USDT'), findsOneWidget);
      // 与 Web thousandSeparator 一致：大于 100 保留两位小数
      expect(find.text('750.20 USDT'), findsOneWidget);
    });

    testWidgets('合伙人：只有一级可修改，修改时预填当前比例；查看下级后可返回上级', (tester) async {
      await setUpConsoleTest(tester);
      final source = _RecordingSource();
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsolePartnerView(
            createPartner: () =>
                MSXConsolePartnerController(dataSource: source),
          ),
        ),
      );
      final l10n = consoleL10n(tester);

      // 10000002 为二级合伙人，修改按钮置灰
      await _tapVisible(
          tester, find.byKey(MSXConsolePartnerViewKeys.edit('10000002')));
      expect(find.byType(MSXPartnerRatePanel), findsNothing);

      await _tapVisible(
          tester, find.byKey(MSXConsolePartnerViewKeys.edit('10000001')));
      expect(find.byType(MSXPartnerRatePanel), findsOneWidget);
      expect(find.text('示例合伙人'), findsWidgets);
      // 当前比例 20% / 30%，不能调低
      await tester.enterText(promotionField(MSXPartnerRatePanel.spotKey), '10');
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pump();
      expect(find.text(l10n.partner_console_min_rebate('20%')), findsOneWidget);
      await tester.enterText(promotionField(MSXPartnerRatePanel.spotKey), '25');
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(source.edits.single.spotPercent, '25');
      expect(source.edits.single.futuresPercent, '30');

      await _tapVisible(
          tester, find.byKey(MSXConsolePartnerViewKeys.lower('10000001')));
      expect(find.byKey(MSXConsolePartnerViewKeys.back), findsOneWidget);
      await _tapVisible(tester, find.byKey(MSXConsolePartnerViewKeys.back));
      expect(find.byKey(MSXConsolePartnerViewKeys.back), findsNothing);
    });

    testWidgets('合伙人查看详情展示基本信息、数据概览和返佣比例', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        const Scaffold(body: MSXConsolePartnerView()),
      );
      final l10n = consoleL10n(tester);
      await _tapVisible(
          tester, find.byKey(MSXConsolePartnerViewKeys.detail('10000001')));
      expect(find.byType(MSXPartnerDetailPanel), findsOneWidget);
      expect(find.text(l10n.partner_console_base_info), findsOneWidget);
      expect(find.text(l10n.partner_console_data_overview), findsOneWidget);
      expect(find.text('20.00%'), findsWidgets);
      expect(find.text('30.00%'), findsWidgets);
    });
  });

  group('推广工具操作', () {
    testWidgets('默认邀请码没有操作；其他邀请码可设为默认、确认后删除', (tester) async {
      await setUpConsoleTest(tester);
      final source = MSXConsolePromotionMockDataSource();
      await source.createInviteCode(
        code: 'MSX2026',
        remark: '',
        split: MSXInviteCodeSplit(
          contract: MSXRebateShare('0.45', 30),
          spot: MSXRebateShare('0.45', 30),
        ),
      );
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleInviteCodeView(
            onPerformance: () {},
            create: () => MSXConsoleInviteCodeController(dataSource: source),
          ),
        ),
      );
      expect(find.byKey(MSXConsoleInviteCodeView.deleteKey('1')), findsNothing);

      await _tapVisible(
          tester, find.byKey(MSXConsoleInviteCodeView.setDefaultKey('2')));
      // 设为默认后原默认邀请码出现操作，新默认邀请码不再有操作
      expect(
          find.byKey(MSXConsoleInviteCodeView.deleteKey('1')), findsOneWidget);
      expect(find.byKey(MSXConsoleInviteCodeView.deleteKey('2')), findsNothing);

      await _tapVisible(
          tester, find.byKey(MSXConsoleInviteCodeView.deleteKey('1')));
      expect(find.byType(MSXConsoleFormSheet), findsOneWidget);
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('JW1SDU'), findsNothing);
      expect(find.text('MSX2026'), findsOneWidget);
    });

    testWidgets('短链接编辑名称和备注、确认后删除', (tester) async {
      await setUpConsoleTest(tester);
      final source = MSXConsolePromotionMockDataSource();
      await source.createShortLink(const MSXShortLinkDraft(
        inviteCode: 'JW1SDU',
        name: '活动邀请',
        domain: 'https://test.msxzcun.click/pro/',
        suffix: 'msx2026',
        targetUrl: 'https://test.msxzcun.click/act',
      ));
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleShortLinkView(
            onPerformance: () {},
            create: () => MSXConsoleShortLinkController(dataSource: source),
          ),
        ),
      );

      await _tapVisible(
          tester, find.byKey(MSXConsoleShortLinkView.editKey('1')));
      expect(find.byType(MSXEditShortLinkSheet), findsOneWidget);
      await tester.enterText(
          promotionField(MSXEditShortLinkSheet.nameKey), '双十一');
      await tester.enterText(
          promotionField(MSXEditShortLinkSheet.remarkKey), '主推');
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('双十一'), findsOneWidget);
      expect(find.text('主推'), findsOneWidget);
      // 短链接地址不可编辑
      expect(
          find.text('https://test.msxzcun.click/pro/MSX2026'), findsOneWidget);

      await _tapVisible(
          tester, find.byKey(MSXConsoleShortLinkView.deleteKey('1')));
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.byKey(MSXConsoleShortLinkView.emptyKey), findsOneWidget);
    });
  });
}
