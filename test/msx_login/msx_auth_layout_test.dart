import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_security_notice.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_help_sheet.dart';
import 'dart:convert';
import 'package:flutter/gestures.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_terms.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_forget_pwd_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_set_pwd_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_welcome_join_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_document_sheet.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_create_password_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_other_popup_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_fa_biz_type_enum.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_input_vcode_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();
  // 锁定验证码操作色与重置密码提示底色，覆盖日夜模式的设计值。
  for (final dark in [false, true]) {
    authTest('验证码操作及重置密码提示颜色 dark=$dark', (tester) async {
      await pumpAuthPage(
          tester,
          Scaffold(
              body: Column(children: [
            MSXAuthCodeForm(
                onSubmit: (_) async {}, resendText: '重新发送', onResend: () {}),
            const MSXAuthSecurityNotice(),
          ])),
          dark: dark,
          animatedCursor: true);
      final actionColor = Color(dark ? 0xFFB2F031 : 0xFF95CD21);
      expect(tester.widget<Text>(find.text('粘贴')).style?.color, actionColor);
      expect(tester.widget<Text>(find.text('重新发送')).style?.color, actionColor);
      final notice = tester.widget<Container>(find
          .descendant(
              of: find.byType(MSXAuthSecurityNotice),
              matching: find.byType(Container))
          .first);
      expect((notice.decoration as BoxDecoration).color,
          Color(dark ? 0xFF361B06 : 0xFFFFFAEB));
      await tester.pumpWidget(const SizedBox());
    });
  }

  // 从真实协议链接打开弹层，检查全文末尾、关闭方式及本地渲染，不注入假文档。
  for (final privacy in [false, true]) {
    authTest('RN ${privacy ? '隐私' : '服务'}协议全文可滚动并关闭', (tester) async {
      final boundary = GlobalKey();
      await pumpAuthPage(tester, const Scaffold(body: MSXAuthTerms()),
          boundary: boundary);
      final rich = tester.widget<RichText>(find
          .descendant(
              of: find.byType(MSXAuthTerms), matching: find.byType(RichText))
          .first);
      final label = privacy ? '《隐私政策》' : '《服务条款》';
      TapGestureRecognizer? link;
      rich.text.visitChildren((span) {
        if (span is TextSpan && span.text == label) {
          link = span.recognizer as TapGestureRecognizer?;
        }
        return true;
      });
      expect(link, isNotNull);
      link!.onTap!();
      await tester.pumpAndSettle();
      final sheet = find.byType(MSXAuthDocumentSheet);
      expect(sheet, findsOneWidget);
      final strings = Lt.of(tester.element(sheet));
      final bodyFinder = find.byKey(const ValueKey('auth-document-body'));
      // 确认正文区域内已去除原 28px 大标题，且更新时间已移入顶部标题盒子内
      expect(
          find.descendant(
              of: bodyFinder,
              matching: find.text(privacy
                  ? strings.auth_privacy_title
                  : strings.auth_terms_title)),
          findsNothing);
      expect(
          find.descendant(
              of: bodyFinder,
              matching: find.text(privacy
                  ? strings.auth_privacy_updated
                  : strings.auth_terms_updated)),
          findsNothing);
      final titleText =
          (privacy ? strings.auth_privacy_link : strings.auth_terms_link)
              .replaceAll(RegExp(r'[《》]'), '');
      final titleFinder =
          find.descendant(of: sheet, matching: find.text(titleText));
      final updatedFinder = find.descendant(
          of: sheet,
          matching: find.text(privacy
              ? strings.auth_privacy_updated
              : strings.auth_terms_updated));
      expect(titleFinder, findsOneWidget);
      expect(updatedFinder, findsOneWidget);
      // 确认标题和更新时间在一个盒子中（标题在更新时间上方）
      expect(tester.getTopLeft(titleFinder).dy,
          lessThan(tester.getTopLeft(updatedFinder).dy));
      final closeButtonFinder =
          find.byKey(const ValueKey('auth-document-close'));
      expect(closeButtonFinder, findsOneWidget);
      // 确认右侧关闭按钮与左侧头部盒子垂直居中对齐（关闭按钮中心 Y 介于标题顶部与更新时间底部之间）
      final closeCenterY = tester.getCenter(closeButtonFinder).dy;
      expect(closeCenterY, greaterThan(tester.getTopLeft(titleFinder).dy));
      expect(closeCenterY, lessThan(tester.getBottomLeft(updatedFinder).dy));
      // 设计稿间距：标题距弹层顶 12、距左 16；标题与更新时间 2；头部到正文 24；
      // 更新时间 12px；弹层顶部圆角 12；关闭图标 16px。
      final sheetRect = tester.getRect(find.byType(BottomSheet));
      final titleRect = tester.getRect(titleFinder);
      final updatedRect = tester.getRect(updatedFinder);
      expect(titleRect.top - sheetRect.top, 12);
      expect(titleRect.left - sheetRect.left, 16);
      expect(updatedRect.top - titleRect.bottom, 2);
      expect(tester.getTopLeft(bodyFinder).dy - updatedRect.bottom, 24);
      expect(tester.widget<Text>(updatedFinder).style?.fontSize, 12);
      expect(tester.widget<BottomSheet>(find.byType(BottomSheet)).shape,
          const RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(top: Radius.circular(12))));
      // 设计稿弹层内容高度 625px（不含底部安全区），小屏限制为屏幕高度 90%；确认按钮高 40。
      final screenHeight = tester.view.physicalSize.height /
          tester.view.devicePixelRatio;
      expect(sheetRect.height,
          closeTo(screenHeight * .9 < 625 ? screenHeight * .9 : 625, 0.01));
      expect(
          tester
              .getSize(find.byKey(const ValueKey('auth-document-confirm')))
              .height,
          40);
      // 关闭按钮点击区不小于 44x44，且保留按钮语义；视觉图标距头部顶 8px、右侧贴齐 16px 边距。
      final closeSize = tester.getSize(closeButtonFinder);
      expect(closeSize.width, greaterThanOrEqualTo(44));
      expect(closeSize.height, greaterThanOrEqualTo(44));
      expect(tester.widget<IconButton>(closeButtonFinder).tooltip, isNotEmpty);
      final iconRect = tester.getRect(find.descendant(
          of: closeButtonFinder, matching: find.byIcon(Icons.close)));
      expect(iconRect.top - sheetRect.top, 12 + 8);
      expect(sheetRect.right - iconRect.right, 16);
      expect(iconRect.size, const Size(16, 16));
      await screenshot(
          tester, boundary, privacy ? 'privacy-document' : 'terms-document');
      final body =
          privacy ? strings.auth_privacy_body : strings.auth_terms_body;
      final lastParagraph = find.text(body.split('\n\n').last);
      await tester.ensureVisible(lastParagraph);
      await tester.pumpAndSettle();
      expect(lastParagraph.hitTestable(), findsOneWidget);
      await tester.tap(find.byKey(
          ValueKey(privacy ? 'auth-document-close' : 'auth-document-confirm')));
      await tester.pumpAndSettle();
      expect(sheet, findsNothing);
      expect(tester.takeException(), isNull);
    });
  }

  authTest('密码框眼睛图标颜色：浅色模式下为黑色，深色模式下为白色', (tester) async {
    for (final isDark in [false, true]) {
      await pumpAuthPage(
          tester,
          const Scaffold(
              body: MSXTextFieldWidget(
                  enableObscure: true, hintText: 'password')),
          dark: isDark);
      await tester.pump();
      final svg = tester.widget<SvgPicture>(find.byType(SvgPicture).first);
      final expectedColor =
          isDark ? const Color(0xFFF2F4F6) : const Color(0xFF0D0E0F);
      expect(svg.colorFilter, ColorFilter.mode(expectedColor, BlendMode.srcIn));
      await tester.pumpWidget(const SizedBox());
    }
  });

  for (final dark in [false, true]) {
    authTest('补全页面布局与键盘 ${dark ? 'dark' : 'light'}', (tester) async {
      final service = FakeSecurityRepository();
      final factor = MSXFaAuthItemsModel(
          faCheckId: 'fixture',
          faType: 1,
          faItems: [MSXFaItemModel(validateItemType: MSXValidateItemType.ga)]);
      final pages = <String, Widget>{
        'recovery': MSXForgetPwdPage(
            securityService: service, challengeService: FakeChallenge()),
        'create-password': MSXSecurityCreatePasswordPage(
            pushType: 1, securityService: service),
        'register-code': MSXRegisterInputVCodePage(
            registerType: MSXLoginType.email,
            registerName: 'fixture@example.com',
            loginRepository: FakeLoginRepository(),
            securityService: service,
            challengeService: FakeChallenge()),
        '2fa': MSXSecurityAuthenticationCodeMainPage(
            securityResp: jsonEncode(factor.toJson()),
            type: MSXValidateItemType.ga,
            faBizType: MSXFaBizType.login,
            securityService: service,
            challengeService: FakeChallenge(),
            passkeySupported: () async => false),
        'email-verify': MSXSecurityAuthenticationCodeMainPage(
            type: MSXValidateItemType.email,
            securityResp: jsonEncode(MSXFaAuthItemsModel(
                faCheckId: 'fixture',
                faType: 1,
                email: 'fixture@example.com',
                faItems: [
                  MSXFaItemModel(
                      validateItemType: MSXValidateItemType.email,
                      codeType: 'USER_2001')
                ]).toJson()),
            faBizType: MSXFaBizType.login,
            securityService: service,
            challengeService: FakeChallenge(),
            passkeySupported: () async => false),
        'reset-password': MSXSetPwdPage(
            repository: FakeLoginRepository(),
            faResultId: 'fixture',
            resetEmail: 'fixture@example.com'),
        'registered': const MSXWelcomeJoinPage(registrationComplete: true),
      };
      addTearDown(tester.view.resetViewInsets);
      for (final entry in pages.entries) {
        final boundary = GlobalKey();
        final animated = entry.key == 'register-code' ||
            entry.key == '2fa' ||
            entry.key == 'email-verify';
        await pumpAuthPage(tester, entry.value,
            dark: dark, boundary: boundary, animatedCursor: animated);
        FocusManager.instance.primaryFocus?.unfocus();
        await tester.pump(const Duration(milliseconds: 500));
        await screenshot(
            tester, boundary, '${entry.key}-${dark ? 'dark' : 'light'}');
        tester.view.physicalSize = const Size(320, 568);
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pump(const Duration(milliseconds: 100));
        final submit = find.byType(MSXCommonButton).last;
        await tester.ensureVisible(submit);
        await tester.pump(const Duration(milliseconds: 100));
        expect(submit.hitTestable(), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox());
        tester.view.resetViewInsets();
      }
    });
  }

  for (final dark in [false, true]) {
    authTest('验证弹层布局及关闭 ${dark ? 'dark' : 'light'}', (tester) async {
      final boundary = GlobalKey();
      var resets = 0;
      await pumpAuthPage(
          tester,
          Builder(
              builder: (context) => Scaffold(
                      body: Column(children: [
                    TextButton(
                        onPressed: () => showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (_) => MSXSecurityAuthenticationOtherPage(
                                confirmSelection: true,
                                listData: [
                                  MSXFaItemModel(
                                      validateItemType: MSXValidateItemType.ga),
                                  MSXFaItemModel(
                                      validateItemType:
                                          MSXValidateItemType.email)
                                ],
                                onChoose: (_) {})),
                        child: const Text('methods')),
                    TextButton(
                        onPressed: () => showMSXAuthHelp(context,
                            authenticator: false, onReset: () => resets++),
                        child: const Text('help')),
                  ]))),
          dark: dark,
          boundary: boundary);
      await tester.tap(find.text('methods'));
      await tester.pumpAndSettle();
      await screenshot(tester, boundary, 'methods-${dark ? 'dark' : 'light'}');
      expect(find.text('邮箱验证'), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('auth-method-close')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('auth-method-confirm')), findsNothing);
      await tester.tap(find.text('help'));
      await tester.pumpAndSettle();
      await screenshot(
          tester, boundary, 'code-help-${dark ? 'dark' : 'light'}');
      tester.view.physicalSize = const Size(320, 568);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('auth-help-reset')));
      await tester.tap(find.byKey(const ValueKey('auth-help-reset')));
      await tester.pumpAndSettle();
      expect(resets, 1);
      expect(find.byKey(const ValueKey('auth-help-reset')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    authTest('登录和注册布局 ${dark ? 'dark' : 'light'}', (tester) async {
      final boundary = GlobalKey();
      await pumpAuthPage(
          tester,
          MSXLoginPage(
              loginRepository: FakeLoginRepository(),
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge()),
          dark: dark,
          boundary: boundary);
      expect(tester.takeException(), isNull);
      await screenshot(tester, boundary, 'login-${dark ? 'dark' : 'light'}');
      await tester.enterText(
          find.byType(TextField).first, 'fixture@example.com');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pumpAndSettle();
      await screenshot(tester, boundary, 'password-${dark ? 'dark' : 'light'}');
      tester.view.physicalSize = const Size(320, 568);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      addTearDown(tester.view.resetViewInsets);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('login-submit')));
      await tester.pump();
      expect(find.byKey(const ValueKey('login-submit')).hitTestable(),
          findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      tester.view.resetViewInsets();
      final registerBoundary = GlobalKey();
      await pumpAuthPage(
          tester,
          MSXRegisterPage(
              repository: FakeLoginRepository(),
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
              restoreInvite: () async => ''),
          dark: dark,
          boundary: registerBoundary);
      await screenshot(
          tester, registerBoundary, 'register-${dark ? 'dark' : 'light'}');
      tester.view.physicalSize = const Size(320, 568);
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('register-submit')));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }

  authTest('登录与注册表单报错颜色为 #EF4444 (textError)', (tester) async {
    // 1. 验证登录页面输入非法邮箱时的报错颜色为 #EF4444
    await pumpAuthPage(
        tester,
        MSXLoginPage(
          loginRepository: FakeLoginRepository(),
          securityService: FakeSecurityRepository(),
          challengeService: FakeChallenge(),
        ));
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'invalid-email');
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();

    final strings = Lt.of(tester.element(find.byType(MSXLoginPage)));
    final emailErrorFinder = find.text(strings.tfa_input_right_email);
    expect(emailErrorFinder, findsOneWidget);
    final errorTextWidget = tester.widget<Text>(emailErrorFinder);
    expect(errorTextWidget.style?.color, const Color(0xFFEF4444));

    // 2. 验证密码重置/创建页二次密码不一致时的报错颜色为 #EF4444
    await pumpAuthPage(
        tester,
        MSXSetPwdPage(
          repository: FakeLoginRepository(),
          faResultId: 'fixture',
        ));
    await tester.enterText(
        find.byKey(const ValueKey('auth-new-password')), 'Password123');
    await tester.enterText(
        find.byKey(const ValueKey('auth-confirm-password')), 'Password456');
    await tester.pumpAndSettle();

    final pwdErrorFinder = find.text(strings.tfa_two_pwd_inconsistent);
    expect(pwdErrorFinder, findsOneWidget);
    final pwdErrorText = tester.widget<Text>(pwdErrorFinder);
    expect(pwdErrorText.style?.color, const Color(0xFFEF4444));

    // 3. 验证验证码表单报错文案颜色为 #EF4444
    await pumpAuthPage(
        tester,
        Scaffold(
          body: MSXAuthCodeForm(
            onSubmit: (_) async {},
            errorText: 'Verification failed',
          ),
        ),
        animatedCursor: true);
    final codeErrorFinder = find.text('Verification failed');
    expect(codeErrorFinder, findsOneWidget);
    final codeErrorText = tester.widget<Text>(codeErrorFinder);
    expect(codeErrorText.style?.color, const Color(0xFFEF4444));
  });

  // 邮件验证码页面 UI 规范测试：
  // 1. 验证“邮件验证码”标题下方与正文间距为 10；
  // 2. 验证“重新发送”按钮与父级上下文左对齐；
  // 3. 验证“未收到验证码？更换邮箱”链接容器左侧对齐。
  authTest('邮件验证码页面布局规范：标题间距为10，重发按钮及底部链接左侧对齐', (tester) async {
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

    await pumpAuthPage(tester, page(), animatedCursor: true);

    // 1. 验证标题与提示之间的 SizedBox 高度为 10
    final titleFinder = find.text('邮件验证码');
    expect(titleFinder, findsOneWidget);

    final titleColumn = tester.widget<Column>(find
        .ancestor(
          of: titleFinder,
          matching: find.byType(Column),
        )
        .first);
    final titleIndex = titleColumn.children.indexWhere((w) {
      if (w is Text && w.data == '邮件验证码') return true;
      return false;
    });
    expect(titleIndex, isNonNegative);
    final spacerWidget = titleColumn.children[titleIndex + 1];
    expect(spacerWidget, isA<SizedBox>());
    expect((spacerWidget as SizedBox).height, 10.0);

    // 2. 验证“重新发送”按钮样式左对齐
    final formFinder = find.byType(MSXAuthCodeForm);
    expect(formFinder, findsOneWidget);
    final resendButtonFinder = find
        .descendant(
          of: formFinder,
          matching: find.byType(TextButton),
        )
        .first;
    final resendButton = tester.widget<TextButton>(resendButtonFinder);
    expect(resendButton.style?.alignment, Alignment.centerLeft);
    expect(resendButton.style?.padding?.resolve({}), EdgeInsets.zero);

    // 3. 验证“未收到验证码？更换邮箱”链接区域左对齐
    final helpLinkFinder = find.byKey(const ValueKey('auth-email-help'));
    expect(helpLinkFinder, findsOneWidget);
    final wrapFinder =
        find.ancestor(of: helpLinkFinder, matching: find.byType(Wrap)).first;
    final wrapWidget = tester.widget<Wrap>(wrapFinder);
    expect(wrapWidget.alignment, WrapAlignment.start);
    final alignFinder =
        find.ancestor(of: wrapFinder, matching: find.byType(Align)).first;
    final alignWidget = tester.widget<Align>(alignFinder);
    expect(alignWidget.alignment, Alignment.centerLeft);

    // 4. 同步验证注册输入验证码页面布局规范
    await tester.pumpWidget(const SizedBox());
    final registerRepo = FakeLoginRepository();
    await pumpAuthPage(
      tester,
      MSXRegisterInputVCodePage(
        loginRepository: registerRepo,
        securityService: service,
        challengeService: challenge,
        registerType: MSXLoginType.email,
        registerName: 'fixture@example.com',
      ),
      animatedCursor: true,
    );

    final regTitleFinder = find.text('邮件验证码');
    expect(regTitleFinder, findsOneWidget);
    final regTitleColumn = tester.widget<Column>(find
        .ancestor(
          of: regTitleFinder,
          matching: find.byType(Column),
        )
        .first);
    final regTitleIndex = regTitleColumn.children.indexWhere((w) {
      if (w is Text && w.data == '邮件验证码') return true;
      return false;
    });
    expect(regTitleIndex, isNonNegative);
    final regSpacer = regTitleColumn.children[regTitleIndex + 1];
    expect(regSpacer, isA<SizedBox>());
    expect((regSpacer as SizedBox).height, 10.0);

    final regHelpFinder = find.byKey(const ValueKey('register-email-help'));
    expect(regHelpFinder, findsOneWidget);
    final regWrapFinder =
        find.ancestor(of: regHelpFinder, matching: find.byType(Wrap)).first;
    final regWrapWidget = tester.widget<Wrap>(regWrapFinder);
    expect(regWrapWidget.alignment, WrapAlignment.start);
    final regAlignFinder =
        find.ancestor(of: regWrapFinder, matching: find.byType(Align)).first;
    final regAlignWidget = tester.widget<Align>(regAlignFinder);
    expect(regAlignWidget.alignment, Alignment.centerLeft);
  });
}
