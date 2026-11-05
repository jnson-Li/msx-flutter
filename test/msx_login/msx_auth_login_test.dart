import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth_page.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_email_suggestions.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();

  // 挂载真实全局 Overlay，验证业务 toast 不被页面兜底覆盖，而未处理异常仍有提示。
  for (final scenario in ['handled', 'unhandled', 'network', 'captcha']) {
    authTest('登录错误提示去重及兜底 $scenario', (tester) async {
      final businessError = MSXJCBizError.jc3(
          requestOptions: RequestOptions(path: '/fixture'),
          code: '1200',
          ma: [],
          reason: '测试账号已停用');
      final repository = FakeLoginRepository();
      final challenge = FakeChallenge();
      if (scenario == 'captcha') {
        challenge.failure = StateError('fixture configuration unavailable');
      } else {
        repository.authError = scenario == 'network'
            ? DioException(
                requestOptions: RequestOptions(path: '/fixture'),
                type: DioExceptionType.connectionTimeout)
            : businessError;
        repository.presentAuthError = scenario == 'handled';
      }
      await pumpAuthPage(
          tester,
          MSXLoginPage(
              loginRepository: repository,
              securityService: FakeSecurityRepository(),
              challengeService: challenge),
          globalNavigator: true);
      await tester.enterText(
          find.byType(TextField).first, 'fixture@example.com');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Fixture1');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('测试账号已停用'),
          scenario == 'handled' ? findsOneWidget : findsNothing);
      expect(find.text('操作未完成，请重试'),
          scenario == 'handled' ? findsNothing : findsOneWidget);
      expect(find.text('/fixture'), findsNothing);
      expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
      await tester.pump(const Duration(seconds: 3));
      expect(tester.takeException(), isNull);
    });
  }

  authTest('邮箱两步登录，取消极验不提交；返回邮箱可再次进入密码页', (tester) async {
    final repo = FakeLoginRepository();
    final security = FakeSecurityRepository();
    final captcha = FakeChallenge()..result = null;
    await pumpAuthPage(
        tester,
        MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: captcha));
    expect(find.byType(TabBar), findsNothing);
    expect(find.text('欢迎回来'), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(security.checks, 1);
    expect(captcha.calls, 0);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
    await tester.enterText(find.byType(TextField).last, 'fixture');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(captcha.calls, 1);
    expect(repo.authCalls, 0);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  authTest('服务端要求 2FA 时进入原验证路由', (tester) async {
    final repo = FakeLoginRepository()
      ..authResult = MSXFaAuthItemsModel(
          faCheckId: 'fixture',
          email: 'fixture@example.com',
          faItems: [MSXFaItemModel(validateItemType: MSXValidateItemType.ga)]);
    final router = await pumpAuthPage(
        tester,
        MSXLoginPage(
            loginRepository: repo,
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge()));
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'fixture');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(repo.authCalls, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXSecurityAuthenticationRouters.securityAuthenticationPath);
  });

  authTest('通行密钥功能未启用时，登录页隐藏通行密钥按钮及“或”分隔文案，passkeysEnable 返回 false',
      (tester) async {
    expect(kEnablePasskeysFeature, isFalse);
    expect(await passkeysEnable(), isFalse);

    await pumpAuthPage(
        tester,
        MSXLoginPage(
            loginRepository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
            passkeySupported: () async => true));
    expect(find.byKey(const ValueKey('login-passkey')), findsNothing);
    expect(find.text('通行密钥'), findsNothing);
    expect(find.text('或'), findsNothing);
  });

  authTest('登录通行密钥验证页展示欢迎文案、通行密钥验证提示及切换至其他验证方式入口', (tester) async {
    final service = FakeSecurityRepository();
    final completer = Completer<bool>();
    final router = await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationCodeMainPage(
            securityResp: '',
            type: MSXValidateItemType.passKey,
            faBizType: MSXFaBizType.login,
            userName: 'user@example.com',
            faCheckId: 'fixture_check_id',
            securityService: service,
            challengeService: FakeChallenge(),
            passkeySupported: () => completer.future),
        canPop: true);
    await tester.pump();
    expect(find.text('欢迎回来'), findsOneWidget);
    expect(find.text('点击使用通行密钥验证'), findsOneWidget);
    expect(find.text('切换至其他验证方式'), findsOneWidget);
    await tester.tap(find.text('切换至其他验证方式'));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  // 登录页邮箱后缀列表二次聚焦回归测试：覆盖空白处点击失焦、完成收起失焦后二次点击输入框主动展示候选列表，以及完整邮箱不遮挡提交按钮。
  authTest('登录页输入未完整邮箱失焦后二次点击输入框，主动展示邮箱后缀列表', (tester) async {
    await pumpAuthPage(
      tester,
      MSXLoginPage(
        loginRepository: FakeLoginRepository(),
        securityService: FakeSecurityRepository(),
        challengeService: FakeChallenge(),
      ),
    );

    final emailField = find.byType(TextField).first;

    // 空输入聚焦时不展示后缀列表
    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);

    // 1. 输入任意未构成完整邮箱的字符，下方出现后缀列表
    await tester.enterText(emailField, 'Phoebe1566');
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsOneWidget);
    expect(find.text('Phoebe1566@gmail.com'), findsOneWidget);

    // 2a. 点击空白区域收起输入框焦点，后缀列表隐藏
    await tester.tap(find.text('欢迎回来'));
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);

    // 3a. 二次点击输入框唤起输入法，无需增删字符即主动展示后缀列表
    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsOneWidget);
    expect(find.text('Phoebe1566@gmail.com'), findsOneWidget);

    // 2b. 模拟点击键盘【完成】触发 FocusNode 失焦下放输入框，后缀列表隐藏
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);

    // 3b. 再次点击输入框获取焦点，下方主动展示后缀列表
    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsOneWidget);

    // 2c. 点击输入法自带的完成键（TextInputAction.done）下放键盘后，二次点击输入框同样主动展示后缀列表
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);

    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsOneWidget);

    // 边界：选中完整邮箱后收起后缀列表；再次点击输入框时因邮箱已合法，不弹出候选遮挡下一步按钮
    await tester.tap(find.text('Phoebe1566@gmail.com'));
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);

    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);
  });

  // 面容ID解锁页 UI 规范测试：验证使用通行密钥登录页同款图标、居中解锁提示文案及底部“使用密码登录”入口
  authTest('面容ID解锁页面使用通行密钥图标，底部展示使用密码登录', (tester) async {
    bool authTapped = false;
    bool passwordLoginTapped = false;
    await pumpAuthPage(
      tester,
      MSXLocalAuthPage(
        isFaceId: true,
        onAuthTap: () => authTapped = true,
        onPasswordLoginTap: () => passwordLoginTapped = true,
      ),
    );

    expect(find.text('欢迎登录'), findsNothing);
    expect(find.text('点击进行面容ID解锁'), findsOneWidget);
    expect(find.text('使用密码登录'), findsOneWidget);

    final svgWidget = tester.widget<SvgPicture>(find.byType(SvgPicture).first);
    expect(svgWidget.width, 63);
    expect(svgWidget.height, 63);
    final loader = svgWidget.bytesLoader;
    expect(
        loader.toString(), contains(MsximageAsset.assetSvgMsx2faImgFidoAuth));

    await tester.tap(find.byKey(const ValueKey('local-auth-verify-btn')));
    expect(authTapped, isTrue);

    await tester
        .tap(find.byKey(const ValueKey('local-auth-password-login-btn')));
    expect(passwordLoginTapped, isTrue);
  });
}
