import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

import 'support/msx_auth_test_support.dart';

/// 密码检查可由测试手动完成，用于停留在“下一步”的网络等待阶段。
class _PendingCheckSecurity extends FakeSecurityRepository {
  final pending = Completer<bool>();

  @override
  Future<bool> getCheckPwd({required String userName, String? countryCode}) {
    checks++;
    return pending.future;
  }
}

void main() {
  setUpAuthTests();

  // 登录页提交到密码步骤期间的 loading 必须带底框，等待结束后关闭。
  authTest('登录页点击下一步的等待 loading 带底框，完成后关闭', (tester) async {
    final security = _PendingCheckSecurity();
    await pumpAuthPage(
        tester,
        MSXLoginPage(
            loginRepository: FakeLoginRepository(),
            securityService: security,
            challengeService: FakeChallenge()));
    expect(find.byType(MSXLogoLoadingBox), findsNothing);

    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(security.checks, 1);
    expect(EasyLoading.isShow, isTrue);
    expect(find.byType(MSXLogoLoadingBox), findsOneWidget);

    security.pending.complete(true);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(EasyLoading.isShow, isFalse);
    expect(find.byType(MSXLogoLoadingBox), findsNothing);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
  });

  // 验证码表单提交期间的 loading 带底框，避免随后登录的带底框 loading 覆盖无底框 loading。
  authTest('验证码表单提交的 loading 带底框，完成后关闭', (tester) async {
    final submit = Completer<void>();
    var submitted = '';
    await pumpAuthPage(
        tester,
        Scaffold(
            body: MSXAuthCodeForm(
                submitKey: const ValueKey('code-submit'),
                onSubmit: (code) {
                  submitted = code;
                  return submit.future;
                })),
        animatedCursor: true);
    expect(find.byType(MSXLogoLoadingBox), findsNothing);

    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(submitted, '123456');
    expect(EasyLoading.isShow, isTrue);
    expect(find.byType(MSXLogoLoadingBox), findsOneWidget);

    submit.complete();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(EasyLoading.isShow, isFalse);
    expect(find.byType(MSXLogoLoadingBox), findsNothing);
  });

  // 其他调用方不传 showBackground 时保持原无底框样式。
  authTest('未要求底框的 loading 保持无底框', (tester) async {
    await pumpAuthPage(tester, const Scaffold(body: SizedBox.expand()),
        animatedCursor: true);
    MSXLoading.show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(EasyLoading.isShow, isTrue);
    expect(find.byType(MSXLogoLoadingBox), findsNothing);
    MSXLoading.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  });
}
