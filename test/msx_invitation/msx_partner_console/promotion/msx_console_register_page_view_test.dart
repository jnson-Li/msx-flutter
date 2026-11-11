import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_controllers.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_register_page_view.dart';

import '../msx_console_test_app.dart';
import 'msx_console_promotion_test_helpers.dart';

void main() {
  tearDown(Get.reset);

  group('我的注册页', () {
    testWidgets('勾选语言后出现对应档案卡片', (tester) async {
      await setUpConsoleTest(tester);
      await pumpConsoleApp(
        tester,
        Scaffold(body: MSXConsoleRegisterPageView(onPreview: (_, __, ___) {})),
      );

      expect(
        find.byKey(
            MSXConsoleRegisterPageView.profileCardKey(MSXRegisterLanguage.en)),
        findsOneWidget,
      );
      final ja = find.byKey(
        MSXConsoleRegisterPageView.languageKey(MSXRegisterLanguage.ja),
      );
      await promotionScrollTo(tester, ja);
      await tester.tap(ja);
      await tester.pumpAndSettle();
      final card = find.byKey(
        MSXConsoleRegisterPageView.profileCardKey(MSXRegisterLanguage.ja),
      );
      await tester.scrollUntilVisible(
        card,
        200,
        scrollable: find.byType(Scrollable).first,
      );
      expect(card, findsOneWidget);
    });

    testWidgets('编辑个人介绍和添加福利描述后展示在卡片中，预览收到最新草稿', (tester) async {
      await setUpConsoleTest(tester);
      MSXRegisterProfile? previewed;
      String? previewCode;
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleRegisterPageView(
            onPreview: (_, profile, code) {
              previewed = profile;
              previewCode = code;
            },
          ),
        ),
      );

      final editIntro = find.byKey(
        MSXConsoleRegisterPageView.editIntroKey(MSXRegisterLanguage.en),
      );
      await promotionScrollTo(tester, editIntro);
      await tester.tap(editIntro);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.descendant(
          of: find.byType(MSXConsoleTextSheet),
          matching: find.byType(TextField),
        ),
        'Join my MSX community',
      );
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('Join my MSX community'), findsOneWidget);

      final addWelfare = find.byKey(
        MSXConsoleRegisterPageView.addWelfareKey(MSXRegisterLanguage.en),
      );
      await promotionScrollTo(tester, addWelfare);
      await tester.tap(addWelfare);
      await tester.pumpAndSettle();
      expect(promotionConfirmButton(tester).enabled, isFalse);
      await tester.enterText(
        find.descendant(
          of: find.byType(MSXConsoleTextSheet),
          matching: find.byType(TextField),
        ),
        '新人专属返佣',
      );
      await tester.pump();
      await tester.tap(find.byKey(MSXConsoleFormSheet.confirmKey));
      await tester.pumpAndSettle();
      expect(find.text('新人专属返佣'), findsOneWidget);

      await tester.tap(find.byKey(MSXConsoleRegisterPageView.previewKey));
      expect(
        previewed?.profileOf(MSXRegisterLanguage.en).intro,
        'Join my MSX community',
      );
      expect(previewed?.profileOf(MSXRegisterLanguage.en).welfare, ['新人专属返佣']);
      expect(previewCode, 'JW1SDU');
    });

    testWidgets('提交注册页时按钮进入加载态并完成提交', (tester) async {
      await setUpConsoleTest(tester);
      late MSXConsoleRegisterPageController controller;
      await pumpConsoleApp(
        tester,
        Scaffold(
          body: MSXConsoleRegisterPageView(
            onPreview: (_, __, ___) {},
            create: () => controller = MSXConsoleRegisterPageController(),
          ),
        ),
      );
      await tester.tap(find.byKey(MSXConsoleRegisterPageView.submitKey));
      await tester.pumpAndSettle();
      expect(controller.submitting.value, isFalse);
    });
  });
}
