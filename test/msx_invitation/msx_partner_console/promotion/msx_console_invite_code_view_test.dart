import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_invite_code_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_data_source.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_create_invite_code_sheet.dart';

import '../msx_console_test_app.dart';
import 'msx_console_promotion_test_helpers.dart';

void main() {
  tearDown(Get.reset);

  group('邀请码', () {
    testWidgets('卡片按「合约/现货」拆分展示我的和受邀人返佣比例，保留两位小数', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleInviteCodeView(onPerformance: () {})),
      );
      final l10n = consoleL10n(tester);

      expect(find.text('JW1SDU'), findsOneWidget);
      // 示例数据：我的 合约 30% / 现货 50%，受邀人 合约 0% / 现货 20%
      expect(l10n.partner_console_my_rebate_rate_pair, '我的返佣比例(合约/现货)');
      expect(l10n.partner_console_invitee_rebate_rate_pair, '受邀人返佣比例(合约/现货)');
      expect(
          find.text(l10n.partner_console_my_rebate_rate_pair), findsOneWidget);
      expect(find.text(l10n.partner_console_invitee_rebate_rate_pair),
          findsOneWidget);
      expect(find.text('30.00%/50.00%'), findsOneWidget);
      expect(find.text('0.00%/20.00%'), findsOneWidget);
      expect(find.textContaining('ref=JW1SDU'), findsOneWidget);
      expect(find.text(l10n.partner_console_copy_invite_link), findsOneWidget);
    });

    testWidgets('拆分比例缺失回退总比例；0.58 展示为 58.00%，100% 不换行溢出', (tester) async {
      await setUpConsoleTest(tester);
      final source = _FixedInviteCodeSource(const [
        // 无拆分字段：合约、现货都使用总比例
        MSXInviteCodeItem(
          id: '1',
          code: 'AAAA',
          myRate: '0.58',
          friendRate: '0.42',
          link: 'https://a.b/ref=AAAA',
          isDefault: true,
        ),
        MSXInviteCodeItem(
          id: '2',
          code: 'FULL',
          myRate: '1',
          friendRate: '0',
          link: 'https://a.b/ref=FULL',
        ),
      ]);
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleInviteCodeView(
            onPerformance: () {},
            create: () => MSXConsoleInviteCodeController(dataSource: source),
          ),
        ),
      );

      expect(find.text('58.00%/58.00%'), findsOneWidget);
      expect(find.text('42.00%/42.00%'), findsOneWidget);
      expect(find.text('100.00%/100.00%'), findsOneWidget);
      expect(find.text('0.00%/0.00%'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('原地编辑备注并保存后展示新备注', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleInviteCodeView(onPerformance: () {})),
      );

      await tester.tap(
        find.byKey(const Key('partner_console_invite_code_edit_remark')),
      );
      await tester.pumpAndSettle();
      await tester.enterText(
        promotionField(const Key('partner_console_invite_code_remark_input')),
        '渠道 A',
      );
      await tester.pump();
      expect(find.text('4 / 30'), findsOneWidget);
      await tester.tap(
        find.byKey(const Key('partner_console_invite_code_save_remark')),
      );
      await tester.pumpAndSettle();

      expect(find.text('渠道 A'), findsOneWidget);
      expect(
        find.byKey(const Key('partner_console_invite_code_remark_input')),
        findsNothing,
      );
    });

    testWidgets('创建邀请码：合约和现货各一个滑块，份额 0~100%，邀请码合法即可创建', (tester) async {
      await setUpConsoleTest(tester);
      var performance = 0;
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleInviteCodeView(onPerformance: () => performance++),
        ),
      );
      await tester.tap(find.byKey(MSXConsoleInviteCodeView.performanceKey));
      expect(performance, 1);

      await tester.tap(find.byKey(MSXConsoleInviteCodeView.createKey));
      await tester.pumpAndSettle();
      final l10n = consoleL10n(tester);
      expect(find.byType(MSXCreateInviteCodeSheet), findsOneWidget);
      // 合约、现货各有独立的滑块和标题
      expect(find.text(l10n.partner_console_contract_rebate_ratio),
          findsOneWidget);
      expect(find.text(l10n.partner_console_spot_rebate_ratio), findsOneWidget);
      for (final key in [
        MSXCreateInviteCodeSheet.contractSliderKey,
        MSXCreateInviteCodeSheet.spotSliderKey,
      ]) {
        final slider = tester.widget<Slider>(find.byKey(key));
        expect(slider.min, 0);
        expect(slider.max, 100);
      }
      // 默认我的 0%，好友 100%（份额规则与 App 一致）
      expect(find.text('0%'), findsNWidgets(2));
      expect(find.text('100%'), findsNWidgets(2));
      // 邀请码为空：不标红、不可创建
      expect(promotionConfirmButton(tester).enabled, isFalse);

      // 输入不足 4 位：立即标红，仍不可创建，即使拖动滑块
      await tester.enterText(
        promotionField(MSXCreateInviteCodeSheet.codeInputKey),
        'MS',
      );
      await tester.pump();
      expect(_codeBorderColor(tester), isNot(_inputFillColor(tester)));
      expect(promotionConfirmButton(tester).enabled, isFalse);
      tester
          .widget<Slider>(
              find.byKey(MSXCreateInviteCodeSheet.contractSliderKey))
          .onChanged!(18);
      await tester.pump();
      expect(promotionConfirmButton(tester).enabled, isFalse);

      // 合约、现货滑块互不影响，好友份额 = 100% - 我的份额
      expect(find.text('18%'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);
      tester
          .widget<Slider>(find.byKey(MSXCreateInviteCodeSheet.spotSliderKey))
          .onChanged!(100);
      await tester.pump();
      expect(find.text('100%'), findsOneWidget);
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('18%'), findsOneWidget);
      expect(find.text('82%'), findsOneWidget);

      // 邀请码合法：取消标红；占比不影响创建，拖回 0 仍可创建
      await tester.enterText(
        promotionField(MSXCreateInviteCodeSheet.codeInputKey),
        'msx2026',
      );
      await tester.pump();
      expect(_codeBorderColor(tester), _inputFillColor(tester));
      expect(find.textContaining('ref=MSX2026'), findsOneWidget);
      tester
          .widget<Slider>(
              find.byKey(MSXCreateInviteCodeSheet.contractSliderKey))
          .onChanged!(0);
      tester
          .widget<Slider>(find.byKey(MSXCreateInviteCodeSheet.spotSliderKey))
          .onChanged!(0);
      await tester.pump();
      expect(promotionConfirmButton(tester).enabled, isTrue);

      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.byType(MSXCreateInviteCodeSheet), findsNothing);
      expect(find.text('MSX2026'), findsOneWidget);
    });

    testWidgets('邀请码输入只保留字母和数字并转大写', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleInviteCodeView(onPerformance: () {})),
      );
      await tester.tap(find.byKey(MSXConsoleInviteCodeView.createKey));
      await tester.pumpAndSettle();

      await tester.enterText(
        promotionField(MSXCreateInviteCodeSheet.codeInputKey),
        'ms-x 20_26',
      );
      await tester.pump();
      expect(
        tester
            .widget<TextField>(
                promotionField(MSXCreateInviteCodeSheet.codeInputKey))
            .controller!
            .text,
        'MSX2026',
      );
      expect(promotionConfirmButton(tester).enabled, isTrue);
    });
  });
}

/// 邀请码输入框的描边颜色：正常时与底色一致，错误时为错误色。
/// 固定邀请码列表的数据源：只重写列表读取，其余沿用示例数据源。
class _FixedInviteCodeSource extends MSXConsolePromotionMockDataSource {
  _FixedInviteCodeSource(this.items);

  final List<MSXInviteCodeItem> items;

  @override
  Future<List<MSXInviteCodeItem>> fetchInviteCodes() async => items;
}

Color _codeBorderColor(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byKey(MSXCreateInviteCodeSheet.codeInputKey),
          matching: find.byType(Container),
        )
        .first,
  );
  return ((box.decoration! as BoxDecoration).border! as Border).top.color;
}

Color _inputFillColor(WidgetTester tester) {
  final box = tester.widget<Container>(
    find
        .descendant(
          of: find.byKey(MSXCreateInviteCodeSheet.codeInputKey),
          matching: find.byType(Container),
        )
        .first,
  );
  return (box.decoration! as BoxDecoration).color!;
}
