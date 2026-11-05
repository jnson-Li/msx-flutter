import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_new_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'dart:convert';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_forget_pwd_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_set_pwd_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_create_password_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_other_popup_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'dart:async';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_set_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();

  // 延迟提交结果以检查等待动画、防重复提交以及页面销毁后的清理。
  for (final leavePage in [false, true]) {
    authTest('验证码提交显示 loading 并清理 leavePage=$leavePage', (tester) async {
      final pending = Completer<void>();
      var calls = 0;
      final router = await pumpAuthPage(
          tester,
          Scaffold(
              body: MSXAuthCodeForm(
            submitKey: const ValueKey('code-loading-submit'),
            onSubmit: (_) {
              calls++;
              return pending.future;
            },
          )),
          animatedCursor: true);
      await tester.enterText(find.byType(EditableText), '123456');
      await tester.pump();
      expect(EasyLoading.isShow, isFalse);
      await tester.tap(find.byKey(const ValueKey('code-loading-submit')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(EasyLoading.isShow, isTrue);
      expect(calls, 1);
      expect(
          tester
              .widget<MSXCommonButton>(
                  find.byKey(const ValueKey('code-loading-submit')))
              .enable,
          isFalse);
      if (leavePage) {
        router.go(MSXLoginRouters.loginPage);
        await tester.pump(const Duration(milliseconds: 400));
      }
      pending.complete();
      await tester.pump(const Duration(milliseconds: 400));
      await tester.pump(const Duration(milliseconds: 400));
      expect(EasyLoading.isShow, isFalse);
      expect(tester.takeException(), isNull);
    });
  }

  authTest('邮箱找回密码取消极验不请求，成功进入原安全验证', (tester) async {
    final service = FakeSecurityRepository();
    final challenge = FakeChallenge()..result = null;
    final router = await pumpAuthPage(
        tester,
        MSXForgetPwdPage(
            securityService: service, challengeService: challenge));
    expect(find.byType(TabBar), findsNothing);
    await tester.enterText(find.byType(TextField), 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('recovery-submit')));
    await tester.pumpAndSettle();
    expect(service.recoveries, 0);
    challenge.result = const MSXLoginChallenge(certificate: 'fixture');
    await tester.tap(find.byKey(const ValueKey('recovery-submit')));
    await tester.pumpAndSettle();
    expect(service.recoveries, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXSecurityAuthenticationRouters.securityAuthenticationPath);
  });

  authTest('重置密码无验证凭证不能提交；有效凭证和新密码才可重置', (tester) async {
    final repo = FakeLoginRepository();
    await pumpAuthPage(tester, MSXSetPwdPage(repository: repo));
    expect(
        tester
            .widget<MSXCommonButton>(
                find.byKey(const ValueKey('reset-password-submit')))
            .enable,
        isFalse);
    await tester.pumpWidget(const SizedBox());
    final router = await pumpAuthPage(
        tester, MSXSetPwdPage(repository: repo, faResultId: 'fixture'));
    await tester.enterText(find.byType(TextField).first, 'Fixture1');
    await tester.enterText(find.byType(TextField).last, 'Mismatch1');
    await tester.pump();
    expect(
        tester
            .widget<MSXCommonButton>(
                find.byKey(const ValueKey('reset-password-submit')))
            .enable,
        isFalse);
    await tester.enterText(find.byType(TextField).last, 'Fixture1');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('reset-password-submit')));
    await tester.pumpAndSettle();
    expect(repo.resets, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.loginPage);
  });

  authTest('创建密码资料刷新失败可重试，完成前不发布登录或进入成功页', (tester) async {
    final service = FakeSecurityRepository()..profileAvailable = false;
    final router = await pumpAuthPage(
        tester,
        MSXSecurityCreatePasswordPage(
            pushType: 1, securityService: service, setPwdId: 'fixture'));
    expect(find.text('跳过'), findsNothing);
    await tester.enterText(find.byType(TextField).first, 'Fixture1');
    await tester.enterText(find.byType(TextField).last, 'Fixture1');
    await tester.pump();
    final submit = find.byKey(const ValueKey('create-password-submit'));
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(service.creates, 1);
    expect(service.profileLoads, 1);
    expect(service.publishes, 0);
    expect(router.routeInformationProvider.value.uri.path,
        isNot(MSXLoginRouters.welcomeJoinPage));
    service.profileAvailable = true;
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(service.creates, 1);
    expect(service.profileLoads, 2);
    expect(service.publishes, 1);
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.welcomeJoinPage);
  });

  authTest('2FA 手动提交：后端拒绝或无结果时不能完成，验证通过才返回', (tester) async {
    final service = FakeSecurityRepository()..codePasses = false;
    final data = MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 1, faItems: [
      MSXFaItemModel(validateItemType: MSXValidateItemType.ga, codeType: '1')
    ]);
    final router = await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationCodeMainPage(
            securityResp: jsonEncode(data.toJson()),
            type: MSXValidateItemType.ga,
            faBizType: MSXFaBizType.login,
            securityService: service,
            challengeService: FakeChallenge(),
            passkeySupported: () async => false),
        animatedCursor: true,
        canPop: true);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    expect(service.codeChecks, 0);
    final submit = find.byKey(const ValueKey('auth-code-submit'));
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 500));
    expect(service.codeChecks, 1);
    expect(service.resultRequests, 0);
    expect(router.routeInformationProvider.value.uri.path, '/challenge');
    service.codePasses = true;
    service.resultId = null;
    await tester.tap(submit);
    await tester.pump(const Duration(milliseconds: 500));
    expect(service.resultRequests, 1);
    expect(router.routeInformationProvider.value.uri.path, '/challenge');
    service.resultId = 'fixture';
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  authTest('谷歌页不发码，展示安全验证不可用；有效 faCheckId 切换邮箱免二次滑动并只发一次', (tester) async {
    final service = FakeSecurityRepository();
    final challenge = FakeChallenge();
    final data = MSXFaAuthItemsModel(
        faCheckId: 'fixture',
        faType: 1,
        email: 'fixture@example.com',
        faItems: [
          MSXFaItemModel(
              validateItemType: MSXValidateItemType.ga, codeType: 'USER_2001'),
          MSXFaItemModel(
              validateItemType: MSXValidateItemType.email,
              codeType: 'USER_2001')
        ]);
    await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationCodeMainPage(
            type: MSXValidateItemType.ga,
            securityResp: jsonEncode(data.toJson()),
            faBizType: MSXFaBizType.login,
            securityService: service,
            challengeService: challenge,
            passkeySupported: () async => false),
        animatedCursor: true);
    expect(find.text('没有收到验证码？'), findsNothing);
    expect(find.byKey(const ValueKey('auth-security-unavailable')),
        findsOneWidget);
    expect(service.sends, 0);
    Future<void> chooseEmail() async {
      await tester.tap(find.byKey(const ValueKey('auth-switch-method')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('auth-method-1')));
      await tester.tap(find.byKey(const ValueKey('auth-method-confirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    await chooseEmail();
    expect(challenge.calls, 0);
    expect(service.sends, 1);
    expect(service.lastCertificate, isNull);
    expect(find.text('邮件验证码'), findsOneWidget);
    await tester.pump(const Duration(seconds: 61));
    // 倒计时结束后手动点击“重新发送”：取消滑块时不发码，通过滑块后携带新凭证发码（覆盖用例 3 与用例 8）
    challenge.result = null;
    await tester.tap(find.text('重新发送'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(challenge.calls, 1);
    expect(service.sends, 1);

    challenge.result = const MSXLoginChallenge(certificate: 'resend-2fa|3');
    await tester.tap(find.text('重新发送'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(challenge.calls, 2);
    expect(service.sends, 2);
    expect(service.lastCertificate, 'resend-2fa|3');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  });

  // 验证无有效 faCheckId（如路由透传 'null' 占位）时切换邮箱的人机验证边界：无可用凭证时取消不切换、通过只滑动一次；有前序剩余凭证时免滑复用。
  authTest('无有效 faCheckId 切换邮箱：无凭证时取消不切换且通过只滑一次，有剩余凭证时免滑复用', (tester) async {
    final service = FakeSecurityRepository();
    final challenge = FakeChallenge()..result = null;
    final data = MSXFaAuthItemsModel(
        faCheckId: 'null',
        faType: 1,
        email: 'fixture@example.com',
        faItems: [
          MSXFaItemModel(
              validateItemType: MSXValidateItemType.ga, codeType: 'USER_2001'),
          MSXFaItemModel(
              validateItemType: MSXValidateItemType.email,
              codeType: 'USER_2001')
        ]);
    await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationCodeMainPage(
            type: MSXValidateItemType.ga,
            securityResp: jsonEncode(data.toJson()),
            faBizType: MSXFaBizType.login,
            securityService: service,
            challengeService: challenge,
            passkeySupported: () async => false),
        animatedCursor: true);

    Future<void> chooseEmail() async {
      await tester.tap(find.byKey(const ValueKey('auth-switch-method')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.byKey(const ValueKey('auth-method-1')));
      await tester.tap(find.byKey(const ValueKey('auth-method-confirm')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump(const Duration(milliseconds: 500));
    }

    // 1. 无 faCheckId 且无前序凭证：取消滑块时不切换验证方式、不发码
    await chooseEmail();
    expect(challenge.calls, 1);
    expect(service.sends, 0);
    expect(find.text('邮件验证码'), findsNothing);

    // 2. 滑块通过后切换并直接消费本次预验结果，只触发 1 次滑块而非连滑两次
    challenge.result = const MSXLoginChallenge(certificate: 'switch-cert|3');
    await chooseEmail();
    expect(challenge.calls, 2);
    expect(service.sends, 1);
    expect(service.lastCertificate, 'switch-cert|3');
    expect(find.text('邮件验证码'), findsOneWidget);

    // 3. 无 faCheckId 但携带前序步骤剩余 1 次额度的凭证：首次切换直接免滑复用，倒计时结束后手动重发才触发滑块
    await tester.pumpWidget(const SizedBox());
    final reuseService = FakeSecurityRepository();
    final reuseChallenge = FakeChallenge()
      ..result = const MSXLoginChallenge(certificate: 'resend-cert|3');
    MSXCaptchaCertificateTracker.instance.recordIssued('tracked-cert|3');
    MSXCaptchaCertificateTracker.instance.consumeOnSubmit('tracked-cert|3');
    await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationCodeMainPage(
            type: MSXValidateItemType.ga,
            securityResp: jsonEncode(data.toJson()),
            puzzleValidateString: 'tracked-cert|3',
            faBizType: MSXFaBizType.login,
            securityService: reuseService,
            challengeService: reuseChallenge,
            passkeySupported: () async => false),
        animatedCursor: true);
    await chooseEmail();
    expect(reuseChallenge.calls, 0);
    expect(reuseService.sends, 1);
    expect(reuseService.lastCertificate, 'tracked-cert|3');
    await tester.pump(const Duration(seconds: 61));
    await tester.tap(find.text('重新发送'));
    await tester.pump(const Duration(milliseconds: 500));
    expect(reuseChallenge.calls, 1);
    expect(reuseService.sends, 2);
    expect(reuseService.lastCertificate, 'resend-cert|3');
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  });

  // 测试 2FA 页面（谷歌及邮箱）“安全验证不可用？”入口：点击跳转重置安全项主页并携带 faCheckId；子账户和找回密码场景隐藏。
  authTest('谷歌及邮箱2FA页点击安全验证不可用跳转重置主页；子账户及找回密码隐藏该入口', (tester) async {
    final service = FakeSecurityRepository();
    final challenge = FakeChallenge()..result = null;
    for (final itemType in [
      MSXValidateItemType.ga,
      MSXValidateItemType.email
    ]) {
      final data = MSXFaAuthItemsModel(
          faCheckId: 'fixture-check-id',
          faType: 1,
          email: 'fixture@example.com',
          faItems: [
            MSXFaItemModel(validateItemType: itemType, codeType: 'USER_2001'),
          ]);

      await tester.pumpWidget(const SizedBox());
      final router = await pumpAuthPage(
          tester,
          MSXSecurityAuthenticationCodeMainPage(
              type: itemType,
              securityResp: jsonEncode(data.toJson()),
              faBizType: MSXFaBizType.login,
              securityService: service,
              challengeService: challenge,
              passkeySupported: () async => false),
          animatedCursor: true);

      // 验证展示安全验证不可用入口，点击后跳转至未登录重置安全项主页
      expect(find.byKey(const ValueKey('auth-security-unavailable')),
          findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('auth-security-unavailable')));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          MSXSecurityCenterRouters.resetFaItemMain);
      expect(
          router
              .routeInformationProvider.value.uri.queryParameters['faCheckId'],
          'fixture-check-id');

      // 子账户登录场景下隐藏该入口
      await tester.pumpWidget(const SizedBox());
      await pumpAuthPage(
          tester,
          MSXSecurityAuthenticationCodeMainPage(
              type: itemType,
              securityResp: jsonEncode(data.toJson()),
              loginType: MSXLoginType.subAccount,
              faBizType: MSXFaBizType.login,
              securityService: service,
              challengeService: challenge,
              passkeySupported: () async => false),
          animatedCursor: true);
      expect(find.byKey(const ValueKey('auth-security-unavailable')),
          findsNothing);

      // 找回密码场景下隐藏该入口
      await tester.pumpWidget(const SizedBox());
      await pumpAuthPage(
          tester,
          MSXSecurityAuthenticationCodeMainPage(
              type: itemType,
              securityResp: jsonEncode(data.toJson()),
              faBizType: MSXFaBizType.forgetPassword,
              securityService: service,
              challengeService: challenge,
              passkeySupported: () async => false),
          animatedCursor: true);
      expect(find.byKey(const ValueKey('auth-security-unavailable')),
          findsNothing);
    }
    await tester.pumpWidget(const SizedBox());
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  });

  authTest('邮箱首次发码免极验，帮助重置安全跳找回密码，更换邮箱回第一步', (tester) async {
    final service = FakeSecurityRepository();
    final challenge = FakeChallenge();
    final data = MSXFaAuthItemsModel(
        faCheckId: 'fixture',
        faType: 1,
        email: 'fixture@example.com',
        faItems: [
          MSXFaItemModel(
              validateItemType: MSXValidateItemType.email,
              codeType: 'USER_2001')
        ]);
    Widget page() => MSXSecurityAuthenticationCodeMainPage(
        type: MSXValidateItemType.email,
        securityResp: jsonEncode(data.toJson()),
        faBizType: MSXFaBizType.login,
        securityService: service,
        challengeService: challenge,
        passkeySupported: () async => false);
    final router = await pumpAuthPage(tester, page(), animatedCursor: true);
    expect(service.sends, 1);
    expect(challenge.calls, 0);
    await tester.tap(find.byKey(const ValueKey('auth-email-help')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('没有收到验证码？'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('auth-help-reset')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(router.routeInformationProvider.value.uri.path,
        MSXLoginRouters.forgetPwdPage);
    await tester.pumpWidget(const SizedBox());
    final again = await pumpAuthPage(tester, page(), animatedCursor: true);
    MSXLoginFaModel().setLoginFaModel(
        mLoginType: MSXLoginType.email, mLoginUser: 'fixture@example.com');
    await tester.tap(find.byKey(const ValueKey('auth-change-email')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(again.routeInformationProvider.value.uri.path,
        MSXLoginRouters.loginPage);
    final resume =
        again.routerDelegate.currentConfiguration.extra as MSXLoginResume;
    expect(resume.email, isEmpty);
    expect(resume.passwordStep, isFalse);
    expect(MSXLoginFaModel().loginUser, isNull);
  });

  // 真实入口必须省略列表，但依旧完成 checkSendCode 和 getFaResultV2，不能直接当作登录成功。
  for (final business in [MSXFaBizType.login, MSXFaBizType.forgetPassword]) {
    for (final kind in [
      MSXValidateItemType.email,
      MSXValidateItemType.ga,
      MSXValidateItemType.mobile
    ]) {
      authTest('单项必验直接进入验证码页并汇总结果 ${business.name} ${kind.name}',
          (tester) async {
        final service = FakeSecurityRepository();
        final challenge = FakeChallenge();
        final factors =
            MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 2, faItems: [
          MSXFaItemModel(
              validateItemType: kind,
              codeType: business == MSXFaBizType.login ? 'USER_2001' : '102')
        ]);
        final router = await pumpAuthPage(
            tester,
            MSXSecurityAuthenticationMainPage(
                securityResp: jsonEncode(factors.toJson()),
                faBizType: business,
                securityService: service,
                challengeService: challenge,
                passkeySupported: () async => false),
            animatedCursor: true,
            canPop: true);
        expect(find.byType(MSXSecurityAuthenticationNewPage), findsNothing);
        expect(find.byKey(const ValueKey('auth-code-submit')), findsOneWidget);
        expect(service.sends, kind == MSXValidateItemType.ga ? 0 : 1);
        expect(challenge.calls, 0);
        if (kind != MSXValidateItemType.ga) {
          expect(
              service.lastMsgType, kind == MSXValidateItemType.mobile ? 0 : 2);
        }
        service.codePasses = false;
        await tester.enterText(find.byType(EditableText), '123456');
        await tester.pump();
        await tester.tap(find.byKey(const ValueKey('auth-code-submit')));
        await tester.pump(const Duration(milliseconds: 500));
        expect(service.resultRequests, 0);
        expect(router.location, '/challenge');
        service.codePasses = true;
        service.resultId = null;
        await tester.tap(find.byKey(const ValueKey('auth-code-submit')));
        await tester.pump(const Duration(milliseconds: 500));
        expect(service.resultRequests, 1);
        expect(router.location, '/challenge');
        service.resultId = 'fixture-result';
        await tester.tap(find.byKey(const ValueKey('auth-code-submit')));
        await tester.pumpAndSettle();
        expect(service.resultRequests, 2);
        expect(router.location, '/');
        expect(service.publishes, 0);
      });
    }
  }

  authTest('多项必验保留进度页，不提前发码或汇总', (tester) async {
    final service = FakeSecurityRepository();
    final factors =
        MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 2, faItems: [
      MSXFaItemModel(
          validateItemType: MSXValidateItemType.email, codeType: '102'),
      MSXFaItemModel(validateItemType: MSXValidateItemType.ga, codeType: '102')
    ]);
    await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationMainPage(
            securityResp: jsonEncode(factors.toJson()),
            faBizType: MSXFaBizType.forgetPassword,
            securityService: service,
            challengeService: FakeChallenge(),
            passkeySupported: () async => false));
    expect(find.byType(MSXSecurityAuthenticationNewPage), findsOneWidget);
    expect(find.text('0'), findsOneWidget);
    expect(find.text('/2'), findsOneWidget);
    expect(find.byKey(const ValueKey('auth-code-submit')), findsNothing);
    expect(service.sends, 0);
    expect(service.resultRequests, 0);
  });

  authTest('三步重置使用原验证码及重置 API，成功回密码输入页', (tester) async {
    final service = FakeSecurityRepository()..recoveryFaType = 2;
    final challenge = FakeChallenge();
    final repo = FakeLoginRepository();
    final router = await pumpAuthPage(tester,
        MSXForgetPwdPage(securityService: service, challengeService: challenge),
        routeBuilders: {
          MSXSecurityAuthenticationRouters.securityAuthenticationPath:
              (state) => MSXSecurityAuthenticationMainPage(
                  securityResp: state.queryParams['securityResp']!,
                  faBizType: MSXFaBizType.forgetPassword,
                  securityService: service,
                  challengeService: challenge,
                  passkeySupported: () async => false),
          MSXLoginRouters.setPwdPage: (state) => MSXSetPwdPage(
              repository: repo,
              faResultId: state.queryParams['faResultId'],
              resetEmail: state.extra as String?),
        });
    await tester.enterText(find.byType(TextField), 'fixture@example.com');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('recovery-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(service.recoveries, 1);
    expect(service.sends, 1);
    expect(challenge.calls, 1);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('auth-code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(service.codeChecks, 1);
    expect(service.resultRequests, 1);
    expect(find.byKey(const ValueKey('reset-password-submit')), findsOneWidget);
    await tester.enterText(find.byType(TextField).first, 'Fixture1');
    await tester.enterText(find.byType(TextField).last, 'Fixture1');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('reset-password-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.resets, 1);
    expect(service.publishes, 0);
    expect(repo.authCalls, 0);
    final resume =
        router.routerDelegate.currentConfiguration.extra as MSXLoginResume;
    expect(resume.email, 'fixture@example.com');
    expect(resume.passwordStep, isTrue);
  });

  authTest('重置成功返回该邮箱密码页且不保存新密码；更换邮箱不回填缓存', (tester) async {
    final repo = FakeLoginRepository();
    final router = await pumpAuthPage(
        tester,
        MSXSetPwdPage(
            repository: repo,
            faResultId: 'fixture',
            resetEmail: 'fixture@example.com'));
    await tester.enterText(find.byType(TextField).first, 'Fixture1');
    await tester.enterText(find.byType(TextField).last, 'Fixture1');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('reset-password-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
    final resume =
        router.routerDelegate.currentConfiguration.extra as MSXLoginResume;
    expect(resume.email, 'fixture@example.com');
    expect(resume.passwordStep, isTrue);
    await tester.pumpWidget(const SizedBox());
    await pumpAuthPage(
        tester,
        MSXLoginPage(
            resume: resume,
            loginRepository: repo,
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge()));
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);
    expect(
        tester.widget<TextField>(find.byType(TextField).last).controller!.text,
        isEmpty);
    expect(repo.authCalls, 0);
    await tester.pumpWidget(const SizedBox());
    repo.cache = MSXLoginUserCache(
        loginType: MSXLoginType.email, userName: 'fixture@example.com');
    await pumpAuthPage(
        tester,
        MSXLoginPage(
            resume: const MSXLoginResume(email: ''),
            loginRepository: repo,
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge()));
    expect(find.byKey(const ValueKey('login-password')), findsNothing);
    expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        isEmpty);
  });

  authTest('验证方式点选后需确认；取消弹层不改变方式', (tester) async {
    MSXFaItemModel? selected;
    final items = [
      MSXFaItemModel(validateItemType: MSXValidateItemType.ga),
      MSXFaItemModel(validateItemType: MSXValidateItemType.email)
    ];
    await pumpAuthPage(
        tester,
        Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    onPressed: () => showModalBottomSheet(
                        context: context,
                        builder: (_) => MSXSecurityAuthenticationOtherPage(
                            listData: items,
                            confirmSelection: true,
                            onChoose: (value) => selected = value)),
                    child: const Text('open')))));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('auth-method-1')));
    expect(selected, isNull);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(selected, isNull);
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('auth-method-1')));
    await tester.tap(find.byKey(const ValueKey('auth-method-confirm')));
    await tester.pumpAndSettle();
    expect(selected, same(items.last));
  });

  authTest('多项 2FA 单项通过只返回给原验证流程，不提前请求最终凭证', (tester) async {
    final service = FakeSecurityRepository();
    final data = MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 2, faItems: [
      MSXFaItemModel(validateItemType: MSXValidateItemType.ga, codeType: '1'),
      MSXFaItemModel(validateItemType: MSXValidateItemType.email, codeType: '2')
    ]);
    final router = await pumpAuthPage(
        tester,
        MSXSecurityAuthenticationCodeMainPage(
            securityResp: jsonEncode(data.toJson()),
            type: MSXValidateItemType.ga,
            faBizType: MSXFaBizType.login,
            securityService: service,
            challengeService: FakeChallenge(),
            passkeySupported: () async => false),
        animatedCursor: true,
        canPop: true);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('auth-code-submit')));
    await tester.pumpAndSettle();
    expect(service.codeChecks, 1);
    expect(service.resultRequests, 0);
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  authTest('消费验证码后创建密码替换旧页；路由参数保持原值', (tester) async {
    final router = await pumpAuthPage(
        tester,
        Builder(
            builder: (context) => Scaffold(
                body: TextButton(
                    child: const Text('next'),
                    onPressed: () =>
                        MSXSecurityCenterRouters.pushToCreatePasswordPage(
                            context,
                            pushType: '1',
                            replace: true,
                            setPwdId: 'fixture&key')))),
        canPop: true);
    await tester.tap(find.text('next'));
    await tester.pumpAndSettle();
    expect(
        router.routeInformationProvider.value.uri.queryParameters['setPwdId'],
        'fixture&key');
    router.pop();
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  // 安全设置与重置安全项邮箱发码滑块拦截测试（覆盖用例 6、用例 7、用例 8）：
  // 验证绑定/更换邮箱及重置安全项给新邮箱发送验证码前均触发阿里云滑块验证，取消或失败阻断发码，通过后携带 certificate。
  authTest('绑定/更换邮箱及重置安全项给新邮箱发送验证码前触发阿里云滑块验证，取消时阻断发码', (tester) async {
    for (final bizType in [MSXFaBizType.bindEmail, MSXFaBizType.changeEmail]) {
      int captchaCalls = 0;
      MSXLoginChallenge? captchaResult;
      await tester.pumpWidget(const SizedBox());
      await pumpAuthPage(
        tester,
        MSXSecurityFaItemCheckPage(
          faBizType: bizType,
          faCheckId: 'check-email-01',
          faAuthItems: const [],
          verifyChallenge: () async {
            captchaCalls++;
            return captchaResult;
          },
        ),
      );

      // 输入新邮箱地址
      await tester.enterText(
          find.byType(TextField).first, 'new_mail@example.com');
      await tester.pump();

      final emailCodeInput = tester
          .widgetList<MSXSecurityCenterInputWidget>(
              find.byType(MSXSecurityCenterInputWidget))
          .firstWhere(
              (w) => w.inputType == MSXSecurityCenterInputType.emailCode);

      // 1. 滑块验证取消/失败（返回 null）时，阻断验证码下发（返回 null）
      captchaResult = null;
      final blockedDto = await emailCodeInput.onSendCode!();
      expect(captchaCalls, 1);
      expect(blockedDto, isNull);

      // 2. 滑块验证通过时，返回携带 puzzleValidateString 的发码请求 DTO
      captchaResult = const MSXLoginChallenge(certificate: 'bind-email-cert|3');
      final passedDto = await emailCodeInput.onSendCode!();
      expect(captchaCalls, 2);
      expect(passedDto, isNotNull);
      expect(passedDto!.receiveAddress, 'new_mail@example.com');
      expect(passedDto.msgType, 2);
      expect(passedDto.faCheckId, 'check-email-01');
      expect(passedDto.puzzleValidateString, 'bind-email-cert|3');
    }

    // 3. 重置安全项（MSXResetFaItemSetPage）给新邮箱发送验证码前触发阿里云滑块验证
    int resetCaptchaCalls = 0;
    MSXLoginChallenge? resetCaptchaResult;
    await tester.pumpWidget(const SizedBox());
    await pumpAuthPage(
      tester,
      MSXResetFaItemSetPage(
        faBizType: MSXFaBizType.resetEmail,
        faCheckId: 'reset-check-02',
        faResultId: 'reset-result-02',
        verifyChallenge: () async {
          resetCaptchaCalls++;
          return resetCaptchaResult;
        },
      ),
    );

    await tester.enterText(
        find.byType(TextField).first, 'reset_new@example.com');
    await tester.pump();

    final resetEmailCodeInput = tester
        .widgetList<MSXSecurityCenterInputWidget>(
            find.byType(MSXSecurityCenterInputWidget))
        .firstWhere((w) => w.inputType == MSXSecurityCenterInputType.emailCode);

    resetCaptchaResult = null;
    final resetBlockedDto = await resetEmailCodeInput.onSendCode!();
    expect(resetCaptchaCalls, 1);
    expect(resetBlockedDto, isNull);

    resetCaptchaResult =
        const MSXLoginChallenge(certificate: 'reset-email-cert|3');
    final resetPassedDto = await resetEmailCodeInput.onSendCode!();
    expect(resetCaptchaCalls, 2);
    expect(resetPassedDto, isNotNull);
    expect(resetPassedDto!.receiveAddress, 'reset_new@example.com');
    expect(resetPassedDto.msgType, 2);
    expect(resetPassedDto.faCheckId, 'reset-check-02');
    expect(resetPassedDto.puzzleValidateString, 'reset-email-cert|3');

    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(milliseconds: 500));
  });
}
