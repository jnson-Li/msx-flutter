import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_invite_code_view.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_create_invite_code_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/widgets/msx_rebate_split_slider.dart';

import '../msx_console_test_app.dart';
import 'msx_console_promotion_test_helpers.dart';

void main() {
  tearDown(Get.reset);

  group('邀请码', () {
    testWidgets('卡片展示邀请码、两位小数返佣比例和邀请链接', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleInviteCodeView(onPerformance: () {})),
      );
      final l10n = consoleL10n(tester);

      expect(find.text('JW1SDU'), findsOneWidget);
      expect(find.text('30.00%'), findsOneWidget);
      expect(find.text('0.00%'), findsOneWidget);
      expect(find.textContaining('ref=JW1SDU'), findsOneWidget);
      expect(find.text(l10n.partner_console_copy_invite_link), findsOneWidget);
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

    testWidgets('创建邀请码：为空或我的占比为 0 时不可提交，格式错误标红，合法时创建成功', (tester) async {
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
      expect(find.byType(MSXCreateInviteCodeSheet), findsOneWidget);
      expect(promotionConfirmButton(tester).enabled, isFalse);
      // 分配说明展示我当前的合约 / 现货返佣比例
      expect(find.textContaining('45%'), findsNWidgets(2));
      // 默认我的占比 0%、好友 100%
      expect(find.text('0%'), findsOneWidget);
      expect(find.text('100%'), findsOneWidget);

      await tester.enterText(
        promotionField(MSXCreateInviteCodeSheet.codeInputKey),
        'MS',
      );
      await tester.pump();
      expect(promotionConfirmButton(tester).enabled, isFalse);

      tester
          .widget<Slider>(find.byKey(MSXRebateSplitSlider.sliderKey))
          .onChanged!(30);
      await tester.pump();
      expect(find.text('30%'), findsOneWidget);
      expect(find.text('70%'), findsOneWidget);
      expect(promotionConfirmButton(tester).enabled, isTrue);
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pump();
      expect(find.byType(MSXCreateInviteCodeSheet), findsOneWidget);

      await tester.enterText(
        promotionField(MSXCreateInviteCodeSheet.codeInputKey),
        'msx2026',
      );
      await tester.pump();
      expect(find.textContaining('ref=MSX2026'), findsOneWidget);
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();

      expect(find.byType(MSXCreateInviteCodeSheet), findsNothing);
      expect(find.text('MSX2026'), findsOneWidget);
    });
  });
}
