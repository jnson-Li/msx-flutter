import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_invitation/msx_widget/msx_partner/msx_partner_apply_page.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Widget _buildTestApp({required Widget child}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await Lokalise.initMock();
    // 注入测试登录用户，模拟拥有 UID、邮箱和昵称的用户
    final testUser = MSXUserInfoModel()
      ..userId = 9527
      ..accountId = 9527
      ..userAccountLevel = 1
      ..email = 'test_partner@example.com'
      ..nickName = 'PartnerTester';
    MSXUserInfoCase().setUserInfoCase = testUser;
  });

  tearDown(() {
    MSXUserInfoCase().setUserInfoCase = null;
  });

  group('合伙人申请页面初始化与 BD 邀请码测试', () {
    testWidgets('初始状态下预填 UID 与邮箱，但 BD 邀请码保持为空（不预填默认邀请码）', (tester) async {
      await tester
          .pumpWidget(_buildTestApp(child: const MSXPartnerApplyPage()));
      // 等待首帧 postFrameCallback（_initUserInfo）执行完成
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);
      // 页面上有 4 个主基本信息输入框：UID, 邮箱, 姓名, BD 邀请码
      expect(textFields, findsAtLeastNWidgets(4));

      final uidTextField = tester.widget<TextField>(textFields.at(0));
      final emailTextField = tester.widget<TextField>(textFields.at(1));
      final nameTextField = tester.widget<TextField>(textFields.at(2));
      final bdCodeTextField = tester.widget<TextField>(textFields.at(3));

      // 验证 UID 与邮箱正常从登录态预填
      expect(uidTextField.controller?.text, '9527');
      expect(emailTextField.controller?.text, 'test_partner@example.com');
      // 姓名与 BD 邀请码初始状态均保持为空
      expect(nameTextField.controller?.text, isEmpty);
      expect(bdCodeTextField.controller?.text, isEmpty);
    });

    testWidgets('BD 邀请码输入框支持用户手动输入并自动转大写', (tester) async {
      await tester
          .pumpWidget(_buildTestApp(child: const MSXPartnerApplyPage()));
      await tester.pumpAndSettle();

      final textFields = find.byType(TextField);
      final bdCodeFinder = textFields.at(3);

      // 手动输入小写与数字组合
      await tester.enterText(bdCodeFinder, 'partner2026');
      await tester.pumpAndSettle();

      final bdCodeTextField = tester.widget<TextField>(bdCodeFinder);
      // 验证自动转换为大写
      expect(bdCodeTextField.controller?.text, 'PARTNER2026');
    });
  });
}
