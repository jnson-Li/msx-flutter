import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_env_config.dart';
import 'package:dio/dio.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_create_password_page.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'dart:async';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_input_vcode_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_email_suggestions.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();

  authTest('手机缓存不回填；登录注册切换在右上角', (tester) async {
    final repo = FakeLoginRepository()
      ..cache = MSXLoginUserCache(
          loginType: MSXLoginType.mobile, userName: '123456789');
    final router = await pumpAuthPage(
        tester,
        MSXLoginPage(
            loginRepository: repo,
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge()));
    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        isEmpty);
    final switchButton = find.widgetWithText(TextButton, '注册');
    expect(tester.getCenter(switchButton).dx, greaterThan(300));
    expect(tester.getRect(find.text('注册')).right,
        tester.getRect(find.byKey(const ValueKey('login-submit'))).right);
    await tester.tap(switchButton);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.registerPage);
  });

  authTest('注册邮箱验证取消时不发码，无需迁移时继续发码', (tester) async {
    final repo = FakeLoginRepository();
    final security = FakeSecurityRepository();
    final captcha = FakeChallenge()..result = null;
    final router = await pumpAuthPage(
        tester,
        MSXRegisterPage(
            repository: repo,
            securityService: security,
            challengeService: captcha,
            restoreInvite: () async => ''));
    final submit = find.byKey(const ValueKey('register-submit'));
    expect(tester.widget<MSXCommonButton>(submit).enable, isFalse);
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(security.sends, 0);
    expect(repo.regionChecks, 1);
    captcha.result = const MSXLoginChallenge(certificate: 'fixture');
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(security.sends, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.registerInputVCodePage);
  });

  for (final entry in {
    MSXEnv.develop: 'https://wwwtest.test9529.xyz/login',
    MSXEnv.test: 'https://wwwtest.test9529.xyz/login',
    MSXEnv.pre: 'https://testv2.test9529.xyz/login',
    MSXEnv.prd: 'https://msx.com/login',
  }.entries) {
    authTest('注册发码返回1405提示迁移，外部浏览器按 ${entry.key.name} 环境跳转且不进入验证码页', (tester) async {
      final previousEnv = jcEnv;
      jcEnv = entry.key;
      addTearDown(() => jcEnv = previousEnv);
      final security = _RegistrationSecurityService()
        ..sendError = _sendCodeError('1405');
      final captcha = FakeChallenge()..result = null;
      final launches = <MethodCall>[];
      const channel = MethodChannel('plugins.flutter.io/url_launcher');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(channel, (call) async {
        launches.add(call);
        return launches.length > 1;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
      final router = await pumpAuthPage(
        tester,
        MSXRegisterPage(
          repository: FakeLoginRepository(),
          securityService: security,
          challengeService: captcha,
          restoreInvite: () async => '',
        ),
      );
      final initialPath = router.routeInformationProvider.value.uri.path;
      final submit = find.byKey(const ValueKey('register-submit'));
      final title = find.text('账户尚未迁移');
      await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
      await tester.pump();
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(security.sends, 0);

      captcha.result = const MSXLoginChallenge(certificate: 'fixture');
      await tester.tap(submit);
      await tester.pumpAndSettle();
      expect(captcha.calls, 2);
      expect(title, findsOneWidget);
      expect(security.sends, 1);
      expect(router.routeInformationProvider.value.uri.path, initialPath);
      expect(launches, isEmpty);

      final migrate = find.text('立即迁移');
      await tester.tap(migrate);
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);
      await tester.pump(const Duration(milliseconds: 400));
      await tester.tap(migrate);
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 400));
      expect(launches, hasLength(2));
      for (final call in launches) {
        expect(call.method, 'launch');
        expect(call.arguments, containsPair('url', entry.value));
        expect(call.arguments, containsPair('useSafariVC', false));
        expect(call.arguments, containsPair('useWebView', false));
        expect(call.arguments, containsPair('universalLinksOnly', false));
      }
      await tester.tap(title);
      await tester.pumpAndSettle();
      expect(title, findsOneWidget);

      await tester.tapAt(const Offset(12, 12));
      await tester.pumpAndSettle();
      expect(title, findsNothing);
      expect(router.routeInformationProvider.value.uri.path, initialPath);
      expect(tester.widget<MSXCommonButton>(submit).enable, isTrue);
      expect(launches, hasLength(2));
      expect(security.sends, 1);
    });
  }

  authTest('其他发码错误不触发迁移，重试成功继续原注册流程', (tester) async {
    final security = _RegistrationSecurityService()
      ..sendError = _sendCodeError('1200');
    final router = await pumpAuthPage(
      tester,
      MSXRegisterPage(
        repository: FakeLoginRepository(),
        securityService: security,
        challengeService: FakeChallenge(),
        restoreInvite: () async => '',
      ),
    );
    final initialPath = router.routeInformationProvider.value.uri.path;
    final submit = find.byKey(const ValueKey('register-submit'));
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('账户尚未迁移'), findsNothing);
    expect(router.routeInformationProvider.value.uri.path, initialPath);
    expect(tester.widget<MSXCommonButton>(submit).enable, isTrue);
    expect(security.sends, 1);

    security.sendError = null;
    await tester.pump(const Duration(milliseconds: 400));
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(find.text('账户尚未迁移'), findsNothing);
    expect(security.sends, 2);
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.registerInputVCodePage);
  });

  authTest('阿里云验证由后端关闭时沿用注册发码路径', (tester) async {
    final security = FakeSecurityRepository();
    final router = await pumpAuthPage(
      tester,
      MSXRegisterPage(
        repository: FakeLoginRepository(),
        securityService: security,
        challengeService: FakeChallenge()..result = const MSXLoginChallenge(),
        restoreInvite: () async => '',
      ),
    );
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-submit')));
    await tester.pumpAndSettle();

    expect(find.text('账户尚未迁移'), findsNothing);
    expect(security.sends, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.registerInputVCodePage);
  });

  authTest('注册验证码必须点击下一步，不会在输入第六位时自动提交', (tester) async {
    final repo = FakeLoginRepository();
    await pumpAuthPage(
        tester,
        MSXRegisterInputVCodePage(
            loginRepository: repo,
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com'),
        animatedCursor: true);
    final button = find.byKey(const ValueKey('register-code-submit'));
    await tester.enterText(find.byType(EditableText), '12345');
    await tester.pump();
    expect(tester.widget<MSXCommonButton>(button).enable, isFalse);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    expect(repo.registrations, 0);
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(repo.registrations, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  authTest('无效邀请码阻止极验和发送验证码', (tester) async {
    final repo = FakeLoginRepository()..referralValid = false;
    final captcha = FakeChallenge();
    final security = FakeSecurityRepository();
    await pumpAuthPage(
        tester,
        MSXRegisterPage(
            repository: repo,
            securityService: security,
            challengeService: captcha,
            restoreInvite: () async => 'invalid-fixture'));
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-submit')));
    await tester.pumpAndSettle();
    expect(captcha.calls, 0);
    expect(security.sends, 0);
    expect(find.text('邀请码ID不存在'), findsOneWidget);
  });

  authTest('地区受限阻止注册', (tester) async {
    final repo = FakeLoginRepository()..intercepted = true;
    final captcha = FakeChallenge();
    final security = FakeSecurityRepository();
    await pumpAuthPage(
        tester,
        MSXRegisterPage(
            repository: repo,
            securityService: security,
            challengeService: captcha,
            restoreInvite: () async => ''));
    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-submit')));
    await tester.pumpAndSettle();
    expect(captcha.calls, 0);
    expect(security.sends, 0);
  });

  authTest('注册页回填 AppLink 邀请码', (tester) async {
    await pumpAuthPage(
        tester,
        MSXRegisterPage(
            repository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
            restoreInvite: () async => 'applink-fixture'));
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller?.text,
        'applink-fixture');
  });

  authTest('迟到的 AppLink 邀请码不会覆盖用户手动输入', (tester) async {
    final invite = Completer<String?>();
    await pumpAuthPage(
        tester,
        MSXRegisterPage(
            repository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
            restoreInvite: () => invite.future));
    await tester.tap(find.text(
        Lt.of(tester.element(find.byType(MSXRegisterPage)))
            .auth_bind_invite_optional));
    await tester.pump();
    await tester.enterText(find.byType(TextField).last, 'manual');
    invite.complete('channel');
    await tester.pumpAndSettle();
    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller?.text,
        'manual');
  });

  authTest('注册页面展示“绑定邀请码 (选填)”且箭头支持展开与折叠旋转', (tester) async {
    await pumpAuthPage(
        tester,
        MSXRegisterPage(
            repository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
            restoreInvite: () async => ''));

    final l10n = Lt.of(tester.element(find.byType(MSXRegisterPage)));
    final inviteToggle = find.text(l10n.auth_bind_invite_optional);
    expect(inviteToggle, findsOneWidget);

    // 默认折叠状态：箭头未旋转 (turns 为 0.0)
    final rotationFinder = find.descendant(
      of: find.byType(InkWell),
      matching: find.byType(AnimatedRotation),
    );
    expect(rotationFinder, findsOneWidget);
    expect(tester.widget<AnimatedRotation>(rotationFinder).turns, 0.0);

    // 点击展开：箭头旋转至 0.5 (180度倒转)
    await tester.tap(inviteToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedRotation>(rotationFinder).turns, 0.5);

    // 再次点击折叠：箭头恢复至 0.0
    await tester.tap(inviteToggle);
    await tester.pumpAndSettle();
    expect(tester.widget<AnimatedRotation>(rotationFinder).turns, 0.0);
  });

  authTest('注册重发取消不发送，成功后保留极验凭证', (tester) async {
    final security = FakeSecurityRepository();
    final captcha = FakeChallenge()..result = null;
    await pumpAuthPage(
        tester,
        MSXRegisterInputVCodePage(
            loginRepository: FakeLoginRepository(),
            securityService: security,
            challengeService: captcha,
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com'),
        animatedCursor: true);
    await tester.pump(const Duration(seconds: 61));
    final resend = find.text(
        Lt.of(tester.element(find.byType(MSXRegisterInputVCodePage))).resend);
    await tester.tap(resend);
    await tester.pump(const Duration(milliseconds: 200));
    expect(security.sends, 0);
    captcha.result = const MSXLoginChallenge(certificate: 'renewed-fixture');
    await tester.tap(resend);
    await tester.pump(const Duration(milliseconds: 200));
    expect(security.sends, 1);
    expect(security.lastCertificate, 'renewed-fixture');
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  // 普通创建密码完成后只返回上一层，不执行注册资料刷新或发布登录事件。
  authTest('普通创建密码完成后不进入注册会话流程', (tester) async {
    final service = FakeSecurityRepository();
    final router = await pumpAuthPage(
        tester,
        MSXSecurityCreatePasswordPage(
            pushType: 0, securityService: service, setPwdId: 'fixture'),
        canPop: true);
    await tester.enterText(find.byType(TextField).first, 'Fixture1');
    await tester.enterText(find.byType(TextField).last, 'Fixture1');
    await tester.pump();
    final submit = find.byType(MSXCommonButton).first;
    await tester.ensureVisible(submit);
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(service.creates, 1);
    expect(service.profileLoads, 0);
    expect(service.publishes, 0);
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  authTest('注册验证码粘贴只填充，不自动提交；更换邮箱返回', (tester) async {
    var submissions = 0;
    var changes = 0;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            SystemChannels.platform,
            (call) async =>
                call.method == 'Clipboard.getData' ? {'text': '123456'} : null);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await pumpAuthPage(
        tester,
        Scaffold(
            body: MSXAuthCodeForm(
                onSubmit: (_) async {
                  submissions++;
                },
                onChangeEmail: () => changes++)),
        animatedCursor: true);
    await tester.tap(find.text('粘贴'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(submissions, 0);
    expect(
        tester
            .widget<EditableText>(find.byType(EditableText))
            .controller
            .text
            .length,
        6);
    await tester.tap(find.text('更换邮箱'));
    expect(changes, 1);
    await tester.pumpWidget(const SizedBox());
    await tester.pumpAndSettle();
  });

  authTest('注册验证码帮助弹层、更换邮箱返回空注册表单', (tester) async {
    final security = FakeSecurityRepository();
    final challenge = FakeChallenge();
    final router = await pumpAuthPage(
        tester,
        MSXRegisterInputVCodePage(
            loginRepository: FakeLoginRepository(),
            securityService: security,
            challengeService: challenge,
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com'),
        animatedCursor: true,
        routeBuilders: {
          MSXLoginRouters.registerPage: (state) => MSXRegisterPage(
              key: ValueKey(state.extra),
              repository: FakeLoginRepository(),
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
              restoreInvite: () async => null)
        });
    await tester.enterText(find.byType(EditableText), '123');
    await tester.tap(find.byKey(const ValueKey('register-email-help')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('auth-help-reset')), findsOneWidget);
    expect(find.text('知道了'), findsOneWidget);
    await tester.tap(find.text('知道了'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byKey(const ValueKey('auth-help-reset')), findsNothing);
    expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        '123');
    MSXLoginFaModel().loginUser = 'fixture@example.com';
    await tester.tap(find.byKey(const ValueKey('register-change-email')));
    await tester.pumpAndSettle();
    expect(router.location, MSXLoginRouters.registerPage);
    expect(find.byType(MSXRegisterInputVCodePage), findsNothing);
    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller?.text,
        isEmpty);
    expect(MSXLoginFaModel().loginUser, isNull);
    expect(security.sends, 0);
    expect(challenge.calls, 0);
  });

  authTest('注册验证码帮助中重置安全进入找回密码', (tester) async {
    final router = await pumpAuthPage(
        tester,
        MSXRegisterInputVCodePage(
            loginRepository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com'),
        animatedCursor: true);
    await tester.tap(find.byKey(const ValueKey('register-email-help')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.byKey(const ValueKey('auth-help-reset')));
    await tester.pumpAndSettle();
    expect(router.location, MSXLoginRouters.forgetPwdPage);
    expect(find.byKey(const ValueKey('auth-help-reset')), findsNothing);
  });

  // 使用真实全局 toast 容器，验证注册通过后直接进入创建密码且没有重复成功提示。
  authTest('注册验证码通过进入创建密码，不弹注册成功 toast', (tester) async {
    final repo = FakeLoginRepository()
      ..registrationResult =
          MSXLoginBy2FaModel.fromMap({'accessToken': 'fixture'});
    final service = FakeSecurityRepository();
    const channel = BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.msx.HostAppInfoApi.sendNotification',
        StandardMessageCodec());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
            channel, (_) async => <Object?>[null]);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(channel, null));
    final router = await pumpAuthPage(
        tester,
        MSXRegisterInputVCodePage(
            loginRepository: repo,
            securityService: service,
            challengeService: FakeChallenge(),
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com'),
        animatedCursor: true,
        globalNavigator: true);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.registrations, 1);
    expect(service.profileLoads, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXSecurityCenterRouters.createPasswordPage);
    expect(find.text('注册成功'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  authTest('注册成功后的资料失败只重试刷新，不重复注册', (tester) async {
    final repo = FakeLoginRepository()
      ..registrationResult =
          MSXLoginBy2FaModel.fromMap({'accessToken': 'fixture'});
    final service = FakeSecurityRepository()..profileAvailable = false;
    await pumpAuthPage(
        tester,
        MSXRegisterInputVCodePage(
            loginRepository: repo,
            securityService: service,
            challengeService: FakeChallenge(),
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com'),
        animatedCursor: true);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pumpAndSettle();
    expect(repo.registrations, 1);
    expect(service.profileLoads, 1);
    for (final key in ['register-email-help', 'register-change-email']) {
      final action = find.descendant(
          of: find.byKey(ValueKey(key)), matching: find.byType(TextButton));
      expect(tester.widget<TextButton>(action).onPressed, isNull);
    }
    // 同一帧内连点重试只加载一次；请求完成前也不能重新提交注册。
    service.pendingProfile = Completer<MSXUserInfoModel?>();
    await tester.tap(find.byKey(const ValueKey('register-profile-retry')));
    await tester.tap(find.byKey(const ValueKey('register-profile-retry')));
    await tester.pump();
    expect(repo.registrations, 1);
    expect(service.profileLoads, 2);
    service.pendingProfile!.complete(null);
    // 等待现有按钮的 400 ms 节流计时结束，再销毁页面。
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();
    expect(
        find.byKey(const ValueKey('register-profile-retry')), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });

  // 注册页邮箱后缀列表二次聚焦回归测试：保持与登录页一致的失焦重聚焦候选展示逻辑。
  authTest('注册页输入未完整邮箱失焦后二次点击输入框，主动展示邮箱后缀列表', (tester) async {
    await pumpAuthPage(
      tester,
      MSXRegisterPage(
        repository: FakeLoginRepository(),
        securityService: FakeSecurityRepository(),
        challengeService: FakeChallenge(),
        restoreInvite: () async => '',
      ),
    );

    final emailField = find.byType(TextField).first;

    // 1. 输入任意未完整邮箱字符，出现后缀列表
    await tester.enterText(emailField, 'Phoebe1566');
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsOneWidget);
    expect(find.text('Phoebe1566@gmail.com'), findsOneWidget);

    // 2. 点击空白标题区域收起焦点，后缀列表隐藏
    final l10n = Lt.of(tester.element(find.byType(MSXRegisterPage)));
    await tester.tap(find.text(l10n.tfa_welcome_jc));
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsNothing);

    // 3. 二次点击输入框唤起输入法，主动展示后缀列表
    await tester.tap(emailField);
    await tester.pumpAndSettle();
    expect(find.byType(MSXEmailSuggestions), findsOneWidget);
    expect(find.text('Phoebe1566@gmail.com'), findsOneWidget);
  });

  // 注册连续跳转链路测试：注册页滑块发码消耗第 1 次额度，带管道符 certificate 跨路由跳转至验证码页后首次提交免滑复用第 2 次额度。
  authTest('注册连续跳转免二次滑动：发码消耗第1次凭证，验证码页首次提交直接复用第2次额度', (tester) async {
    final repo = FakeLoginRepository()
      ..registrationResult = MSXLoginBy2FaModel.fromMap(
          {'accessToken': 'fixture', 'setPwdId': 'pwd-fixture'});
    final security = FakeSecurityRepository();
    final captcha = FakeChallenge()
      ..result = const MSXLoginChallenge(certificate: 'reg-cert-001|3');

    final router = await pumpAuthPage(
      tester,
      MSXRegisterPage(
        repository: repo,
        securityService: security,
        challengeService: captcha,
        restoreInvite: () async => '',
      ),
      routeBuilders: {
        MSXLoginRouters.registerInputVCodePage: (state) {
          final rawCert = state.queryParams['puzzleValidateString'];
          return MSXRegisterInputVCodePage(
            loginRepository: repo,
            securityService: security,
            challengeService: captcha,
            registerType: MSXLoginType.email,
            registerName: state.queryParams['registerName'],
            puzzleValidateString:
                (rawCert == null || rawCert.isEmpty) ? null : rawCert,
          );
        },
      },
    );

    await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(captcha.calls, 1);
    expect(security.sends, 1);
    expect(security.lastCertificate, 'reg-cert-001|3');
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.registerInputVCodePage);

    // 进入输入验证码页后首次输入 6 位验证码并提交，直接复用剩余 1 次额度，不再弹出第二次滑块
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(captcha.calls, 1);
    expect(repo.registrations, 1);
    expect(repo.regCertificates, ['reg-cert-001|3']);
    expect(router.routeInformationProvider.value.uri.path,
        MSXSecurityCenterRouters.createPasswordPage);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
  });

  // 注册验证码页凭证生命周期测试：2 次额度用尽后再次提交前自动补滑换新；服务端返回 104 时自动作废旧凭证并补滑重试。
  authTest('注册验证码页凭证额度耗尽或服务端返回 104 时自动补滑一次换新并完成提交', (tester) async {
    // 场景 1：前次验证码错误（非 104）耗尽第 2 次额度后，修改验证码再次提交时自动触发一次滑块换新
    final exhaustedRepo = FakeLoginRepository()
      ..registrationResult = MSXLoginBy2FaModel.fromMap(
          {'accessToken': 'fixture', 'setPwdId': 'pwd-1'})
      ..onRegError = (attempt, _) => attempt == 1
          ? MSXJCBizError.jc3(
              requestOptions: RequestOptions(path: '/reg'),
              code: '1200',
              ma: const [],
              reason: '验证码错误')
          : null;
    final exhaustedSecurity = FakeSecurityRepository();
    final exhaustedCaptcha = FakeChallenge()
      ..result = const MSXLoginChallenge(certificate: 'refreshed-cert|3');
    MSXCaptchaCertificateTracker.instance.recordIssued('init-cert|3');
    MSXCaptchaCertificateTracker.instance.consumeOnSubmit('init-cert|3');

    await pumpAuthPage(
      tester,
      MSXRegisterInputVCodePage(
        loginRepository: exhaustedRepo,
        securityService: exhaustedSecurity,
        challengeService: exhaustedCaptcha,
        registerType: MSXLoginType.email,
        registerName: 'fixture@example.com',
        puzzleValidateString: 'init-cert|3',
      ),
      animatedCursor: true,
    );

    await tester.enterText(find.byType(EditableText), '111111');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pump(const Duration(milliseconds: 500));
    expect(exhaustedCaptcha.calls, 0);
    expect(exhaustedRepo.regCertificates, ['init-cert|3']);

    await tester.enterText(find.byType(EditableText), '222222');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(exhaustedCaptcha.calls, 1);
    expect(exhaustedRepo.regCertificates, ['init-cert|3', 'refreshed-cert|3']);

    // 场景 2：提交时服务端返回 104（凭证过期/失效），自动作废旧凭证、拉起一次滑块换新并自动完成重试
    await tester.pumpWidget(const SizedBox());
    MSXCaptchaCertificateTracker.instance.clear();
    final retryRepo = FakeLoginRepository()
      ..registrationResult = MSXLoginBy2FaModel.fromMap(
          {'accessToken': 'fixture', 'setPwdId': 'pwd-2'})
      ..onRegError = (attempt, _) => attempt == 1
          ? MSXJCBizError.jc3(
              requestOptions: RequestOptions(path: '/reg'),
              code: '104',
              ma: const [],
              reason: '人机验证失效')
          : null;
    final retrySecurity = FakeSecurityRepository();
    final retryCaptcha = FakeChallenge()
      ..result = const MSXLoginChallenge(certificate: 'retry-104-cert|3');

    final router = await pumpAuthPage(
      tester,
      MSXRegisterInputVCodePage(
        loginRepository: retryRepo,
        securityService: retrySecurity,
        challengeService: retryCaptcha,
        registerType: MSXLoginType.email,
        registerName: 'fixture@example.com',
        puzzleValidateString: 'stale-cert|3',
      ),
      animatedCursor: true,
    );

    await tester.enterText(find.byType(EditableText), '654321');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));

    expect(retryCaptcha.calls, 1);
    expect(retryRepo.registrations, 2);
    expect(retryRepo.regCertificates, ['stale-cert|3', 'retry-104-cert|3']);
    expect(router.routeInformationProvider.value.uri.path,
        MSXSecurityCenterRouters.createPasswordPage);
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
  });
}

// 发码接口可控响应，覆盖 1405、其他业务错误和成功后的实际注册状态。
class _RegistrationSecurityService extends FakeSecurityRepository {
  Object? sendError;

  @override
  Future<void> doSendCode({required MSXSendCodeDTO data}) async {
    await super.doSendCode(data: data);
    if (sendError != null) throw sendError!;
  }
}

MSXJCBizError _sendCodeError(String code) => MSXJCBizError.jc3(
    requestOptions: RequestOptions(path: '/ex/user/msg/doSendCode'),
    code: code,
    ma: const [],
    reason: 'fixture',
    responseBody: {'code': int.parse(code), 'msg': 'fixture', 'data': null});
