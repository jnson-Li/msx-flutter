import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_password_form.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

Widget _buildTestWidget({required void Function(String, bool) onChanged}) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp(
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      locale: const Locale('zh', 'CN'),
      home: Scaffold(
        body: SingleChildScrollView(
          child: MSXAuthPasswordForm(onChanged: onChanged),
        ),
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
  });
  testWidgets('MSXAuthPasswordForm 过滤空格并支持英文特殊符号', (tester) async {
    String currentPassword = '';
    bool isValid = false;

    await tester.pumpWidget(_buildTestWidget(
      onChanged: (password, valid) {
        currentPassword = password;
        isValid = valid;
      },
    ));
    await tester.pumpAndSettle();

    final newPasswordFinder = find.byKey(const ValueKey('auth-new-password'));
    final confirmPasswordFinder =
        find.byKey(const ValueKey('auth-confirm-password'));

    // 1. 输入包含空格的内容，验证空格被自动过滤
    await tester.enterText(newPasswordFinder, 'Pass word 123 !');
    await tester.pump();
    expect(currentPassword, 'Password123!');

    // 2. 确认密码同样过滤空格，且匹配后通过校验（支持特殊符号）
    await tester.enterText(confirmPasswordFinder, 'Pass word 123 !');
    await tester.pump();
    expect(isValid, isTrue);
  });

  testWidgets('MSXAuthPasswordForm 包含中文或Emoji时显示对应错误提示且无法提交', (tester) async {
    bool isValid = false;

    await tester.pumpWidget(_buildTestWidget(
      onChanged: (_, valid) {
        isValid = valid;
      },
    ));
    await tester.pumpAndSettle();

    final newPasswordFinder = find.byKey(const ValueKey('auth-new-password'));
    final confirmPasswordFinder =
        find.byKey(const ValueKey('auth-confirm-password'));

    // 1. 输入包含中文，应显示「不能输入中文」
    await tester.enterText(newPasswordFinder, 'Password123中文');
    await tester.pump();
    expect(find.text('不能输入中文'), findsOneWidget);
    expect(isValid, isFalse);

    // 2. 输入包含 Emoji，应显示「密码不能包含中文、空格或表情符号」
    await tester.enterText(newPasswordFinder, 'Password123😀');
    await tester.pump();
    expect(find.text('密码不能包含中文、空格或表情符号'), findsOneWidget);
    expect(isValid, isFalse);

    // 3. 改为合法的强密码（包含特殊符号），错误提示消失
    await tester.enterText(newPasswordFinder, 'Password123@#');
    await tester.pump();
    expect(find.text('不能输入中文'), findsNothing);
    expect(find.text('密码不能包含中文、空格或表情符号'), findsNothing);

    // 4. 确认密码输入 Emoji，也会提示非法字符或不一致
    await tester.enterText(confirmPasswordFinder, 'Password123😀');
    await tester.pump();
    expect(find.text('两次密码输入不一致'), findsOneWidget);

    // 5. 确认密码与新密码完全一致后，通过校验
    await tester.enterText(confirmPasswordFinder, 'Password123@#');
    await tester.pump();
    expect(isValid, isTrue);
  });
}
