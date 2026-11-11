import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_promotion_models.dart';
import 'package:msx/msx_invitation/msx_partner_console/promotion/msx_console_register_preview_page.dart';

import '../msx_console_test_app.dart';

void main() {
  tearDown(Get.reset);

  group('注册页预览', () {
    testWidgets('预览页展示档案内容，邀请码区域可收起和切换语言', (tester) async {
      await setUpConsoleTest(tester);
      const profile = MSXRegisterProfile(
        name: 'MSX 社群',
        languages: [MSXRegisterLanguage.en, MSXRegisterLanguage.zhCN],
        profiles: {
          MSXRegisterLanguage.en: MSXRegisterLanguageProfile(intro: 'Hello'),
          MSXRegisterLanguage.zhCN: MSXRegisterLanguageProfile(
            intro: '你好',
            welfare: ['福利一'],
          ),
        },
      );
      await pumpConsoleApp(
        tester,
        const MSXConsoleRegisterPreviewPage(
            profile: profile, inviteCode: 'JW1SDU'),
      );

      expect(find.text('MSX 社群'), findsOneWidget);
      expect(find.text('Hello'), findsOneWidget);
      expect(find.text('JW1SDU'), findsOneWidget);

      await tester
          .tap(find.byKey(MSXConsoleRegisterPreviewPage.inviteToggleKey));
      await tester.pump();
      expect(find.byKey(MSXConsoleRegisterPreviewPage.inviteFieldKey),
          findsNothing);

      await tester.tap(
        find.byKey(
          MSXConsoleRegisterPreviewPage.languageKey(MSXRegisterLanguage.zhCN),
        ),
      );
      await tester.pump();
      expect(find.text('你好'), findsOneWidget);
      expect(find.text('1. 福利一'), findsOneWidget);
    });
  });
}
