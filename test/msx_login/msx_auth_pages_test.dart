import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/msx_local_auth/msx_widget/msx_local_auth_page.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_security_notice.dart';
import 'package:dio/dio.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_biz/msx_login/msx_ui/msx_local_auth_set_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_new_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_help_sheet.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_biz/msx_security_center/msx_util/msx_security_center_utils.dart';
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
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_input_vcode_page.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_register_page.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_email_suggestions.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_check_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_reset/msx_reset_fa_item_set_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

class FakeLoginRepository extends MSXLoginRepository {
  bool? promptForLocalAuth;
  @override
  void setPromptForLocalAuth({required bool select}) {
    promptForLocalAuth = select;
  }

  @override
  bool getPromptForLocalAuth() => promptForLocalAuth ?? false;

  @override
  void setLoginUserCache({required MSXLoginUserCache loginUserCache}) {
    cache = loginUserCache;
  }

  int authCalls = 0;
  Object? authError;
  bool presentAuthError = false;
  int regionChecks = 0;
  MSXLoginBy2FaModel? registrationResult;
  int registrations = 0;
  final regCertificates = <String?>[];
  Object? Function(int attempt, String? certificate)? onRegError;
  int resets = 0;
  dynamic resetResult = true;
  @override
  Future<dynamic> resetLoginPwd({String? faResultId, String? loginPwd}) async {
    resets++;
    expect(faResultId?.isNotEmpty, isTrue);
    return resetResult;
  }

  bool intercepted = false;
  bool referralValid = true;
  MSXLoginUserCache? cache;
  MSXFaAuthItemsModel? authResult;
  @override
  Future<MSXLoginBy2FaModel?> reg(
      {String? userName,
      String? dynamicCode,
      String? countryCode,
      String? recommendCode,
      String? loginPwd,
      String? mPuzzleValidateString,
      String? countryId,
      MSXThirdAuthDTO? thirdAuthDTO,
      String? channelTag}) async {
    registrations++;
    regCertificates.add(mPuzzleValidateString);
    expect(dynamicCode?.length, 6);
    final error = onRegError?.call(registrations, mPuzzleValidateString);
    if (error != null) throw error;
    return registrationResult;
  }

  @override
  MSXLoginUserCache? getLoginUserCache() => cache;
  @override
  Future<MSXFaAuthItemsModel?> loginByFaBeforeCheck(
      {required bool isSubAccountLogin,
      String? countryCode,
      String? userName,
      String? loginPwd,
      String? puzzleValidateString,
      MSXThirdAuthDTO? thirdAuthDTO}) async {
    authCalls++;
    if (authError != null) {
      if (presentAuthError && authError is MSXJCBizError) {
        MSXDioWrapper.handlerJcBizError(authError! as MSXJCBizError);
      }
      throw authError!;
    }
    expect(isSubAccountLogin, isFalse);
    expect(countryCode, isNull);
    expect(userName?.contains('@'), isTrue);
    return authResult;
  }

  @override
  Future<MSXCheckCountryIpIsInterceptModel?> checkCountryIpIsIntercept(
      {String? userName}) async {
    regionChecks++;
    return MSXCheckCountryIpIsInterceptModel(isIntercept: intercepted);
  }

  @override
  Future<bool?> checkRecommendCode({required String code}) async =>
      referralValid;
}

class FakeSecurityRepository extends MSXAuthSecurityService {
  Object? passkeyError;
  bool presentPasskeyError = false;
  int codeChecks = 0;
  int resultRequests = 0;
  int recoveries = 0;
  int? lastMsgType;
  int recoveryFaType = 1;
  int creates = 0;
  int profileLoads = 0;
  int publishes = 0;
  bool codePasses = true;
  bool profileAvailable = true;
  Completer<MSXUserInfoModel?>? pendingProfile;
  String? resultId = 'fixture';
  @override
  Future<MSXFaAuthItemsModel?> getResetFactors(
      {required String email, String? certificate}) async {
    recoveries++;
    return MSXFaAuthItemsModel(
        faCheckId: 'fixture',
        faType: recoveryFaType,
        faItems: [MSXFaItemModel(validateItemType: MSXValidateItemType.email)]);
  }

  @override
  Future<bool?> checkCode(
      {required String checkId,
      required String codeType,
      required String code,
      required int itemType}) async {
    codeChecks++;
    return codePasses;
  }

  @override
  Future<String?> getResultV2(
      {required String business, required String checkId}) async {
    resultRequests++;
    return resultId;
  }

  @override
  Future<MSXLoginBy2FaModel?> createPassword(
      {required String password, String? setPwdId}) async {
    creates++;
    return MSXLoginBy2FaModel.fromMap({'accessToken': 'fixture'});
  }

  @override
  Future<MSXUserInfoModel?> loadCreatedProfile(String? token) async {
    profileLoads++;
    if (pendingProfile != null) return pendingProfile!.future;
    return profileAvailable ? MSXUserInfoModel(token: 'fixture') : null;
  }

  @override
  Future<void> publishCreatedProfile(MSXUserInfoModel user) async {
    publishes++;
  }

  int checks = 0;
  int passkeys = 0;
  int sends = 0;
  String? lastCertificate;
  @override
  Future<bool> getCheckPwd(
      {required String userName, String? countryCode}) async {
    checks++;
    expect(countryCode, isNull);
    return true;
  }

  @override
  Future<MSXPasskeysPreCheckVO?> passkeysPreCheck(
      {required MSXPasskeysPreCheckDTO data}) async {
    passkeys++;
    if (passkeyError != null) {
      if (presentPasskeyError && passkeyError is MSXJCBizError) {
        MSXDioWrapper.handlerJcBizError(passkeyError! as MSXJCBizError);
      }
      throw passkeyError!;
    }
    expect(data.loginType, MSXLoginType.email);
    return MSXPasskeysPreCheckVO.fromJson(
        {'faCheckId': 'fixture', 'passkeyEnable': true});
  }

  @override
  Future<void> doSendCode({required MSXSendCodeDTO data}) async {
    sends++;
    lastCertificate = data.puzzleValidateString;
    expect(data.countryCode, isNull);
    lastMsgType = data.msgType;
  }
}

class FakeChallenge extends MSXLoginChallengeService {
  Object? failure;
  int calls = 0;
  MSXLoginChallenge? result = const MSXLoginChallenge(certificate: 'fixture');
  @override
  Future<MSXLoginChallenge?> verify() async {
    calls++;
    if (failure != null) throw failure!;
    return result;
  }

  @override
  void dispose() {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    if (Platform.environment['MSX_AUTH_SCREENSHOTS'] != '1') return;
    final icons = FontLoader('MaterialIcons');
    icons.addFont(File(
            '/Users/may/fvm/versions/3.38.10/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
        .readAsBytes()
        .then(ByteData.sublistView));
    await icons.load();
    final font = FontLoader('Switzer');
    for (final weight in ['Regular', 'Medium', 'Semibold']) {
      font.addFont(rootBundle.load('fonts/Switzer-$weight.otf'));
    }
    await font.load();
    final cjkPath = Platform.environment['MSX_AUTH_CJK_FONT'];
    if (cjkPath != null) {
      final cjk = FontLoader('PingFang SC');
      cjk.addFont(File(cjkPath)
          .readAsBytes()
          .then((bytes) => ByteData.sublistView(bytes)));
      await cjk.load();
    }
  });
  setUp(() async {
    await Lokalise.initMock();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('com.adjust.sdk/api'),
            (_) async => <String, dynamic>{});
    MSXLoginRouters.hasInLoginPage = false;
    MSXLoginFaModel().clear();
    MSXCaptchaCertificateTracker.instance.clear();
  });

  // 即使依赖注入回归，也禁止测试向外部主机发送数据；请求尝试本身就令测试失败。
  void authTest(String description, Future<void> Function(WidgetTester) body) {
    testWidgets(description, (tester) async {
      var networkAttempts = 0;
      await HttpOverrides.runZoned(() async {
        MSXRequest().resetProxy();
        await body(tester);
      }, createHttpClient: (_) {
        networkAttempts++;
        throw StateError('Real network is forbidden in auth widget tests');
      });
      expect(networkAttempts, 0, reason: 'All auth services must be mocked');
    });
  }

  Future<GoRouter> pump(WidgetTester tester, Widget page,
      {bool dark = false,
      GlobalKey? boundary,
      bool animatedCursor = false,
      bool canPop = false,
      bool globalNavigator = false,
      Map<String, Widget Function(GoRouterState)> routeBuilders =
          const {}}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final router =
        GoRouter(
          observers: [defaultLifecycleObserver],
          navigatorKey: globalNavigator ? Global.navigatorKey : null,
          initialLocation: canPop ? '/challenge' : '/',
          routes: [
      GoRoute(
          path: '/',
          builder: (_, state) =>
              canPop ? const Scaffold(body: Text('returned')) : page,
          routes: [
            if (canPop) GoRoute(path: 'challenge', builder: (_, state) => page)
          ]),
      for (final path in [
        MSXSecurityAuthenticationRouters.securityAuthenticationPath,
        MSXSecurityAuthenticationRouters.securityAuthenticationCodePath,
        MSXLoginRouters.registerInputVCodePage,
        MSXLoginRouters.registerPage,
        MSXLoginRouters.forgetPwdPage,
        MSXLoginRouters.setPwdPage,
        MSXLoginRouters.loginPage,
        MSXLoginRouters.welcomeJoinPage,
        MSXLoginRouters.localAuthSetPage,
        MSXSecurityCenterRouters.createPasswordPage,
        MSXSecurityCenterRouters.resetFaItemMain
      ])
        GoRoute(
            path: path,
            builder: (_, state) =>
                routeBuilders[path]?.call(state) ?? Scaffold(body: Text(path))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MSXAppTheme(
        theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
        child: RepaintBoundary(
            key: boundary,
            child: MaterialApp.router(
                routerConfig: router,
                debugShowCheckedModeBanner: false,
                builder: EasyLoading.init(),
                theme: dark ? MSXJCThemeData.dark : MSXJCThemeData.light,
                locale: const Locale('zh', 'CN'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales))));
    // 验证码输入框持续闪烁光标，不等待动画完全静止；只推进首屏布局。
    if (animatedCursor) {
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pump(const Duration(milliseconds: 200));
    } else {
      await tester.pumpAndSettle();
    }
    return router;
  }

  // 锁定验证码操作色与重置密码提示底色，覆盖日夜模式的设计值。
  for (final dark in [false, true]) {
    authTest('验证码操作及重置密码提示颜色 dark=$dark', (tester) async {
      await pump(tester, Scaffold(body: Column(children: [
        MSXAuthCodeForm(onSubmit: (_) async {}, resendText: '重新发送', onResend: () {}),
        const MSXAuthSecurityNotice(),
      ])), dark: dark, animatedCursor: true);
      final actionColor = Color(dark ? 0xFFB2F031 : 0xFF95CD21);
      expect(tester.widget<Text>(find.text('粘贴')).style?.color, actionColor);
      expect(tester.widget<Text>(find.text('重新发送')).style?.color, actionColor);
      final notice = tester.widget<Container>(find.descendant(
        of: find.byType(MSXAuthSecurityNotice), matching: find.byType(Container)).first);
      expect((notice.decoration as BoxDecoration).color,
          Color(dark ? 0xFF361B06 : 0xFFFFFAEB));
      await tester.pumpWidget(const SizedBox());
    });
  }

  // 延迟提交结果以检查等待动画、防重复提交以及页面销毁后的清理。
  for (final leavePage in [false, true]) {
    authTest('验证码提交显示 loading 并清理 leavePage=$leavePage', (tester) async {
      final pending = Completer<void>();
      var calls = 0;
      final router = await pump(tester, Scaffold(body: MSXAuthCodeForm(
        submitKey: const ValueKey('code-loading-submit'),
        onSubmit: (_) { calls++; return pending.future; },
      )), animatedCursor: true);
      await tester.enterText(find.byType(EditableText), '123456');
      await tester.pump();
      expect(EasyLoading.isShow, isFalse);
      await tester.tap(find.byKey(const ValueKey('code-loading-submit')));
      await tester.pump(const Duration(milliseconds: 400));
      expect(EasyLoading.isShow, isTrue);
      expect(calls, 1);
      expect(tester.widget<MSXCommonButton>(find.byKey(const ValueKey('code-loading-submit'))).enable, isFalse);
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

  // 挂载真实全局 Overlay，验证业务 toast 不被页面兜底覆盖，而未处理异常仍有提示。
  for (final scenario in ['handled', 'unhandled', 'network', 'captcha']) {
    authTest('登录错误提示去重及兜底 $scenario', (tester) async {
      final businessError = MSXJCBizError.jc3(requestOptions: RequestOptions(path: '/fixture'),
        code: '1200', ma: [], reason: '测试账号已停用');
      final repository = FakeLoginRepository();
      final challenge = FakeChallenge();
      if (scenario == 'captcha') {
        challenge.failure = StateError('fixture configuration unavailable');
      } else {
        repository.authError = scenario == 'network'
            ? DioException(requestOptions: RequestOptions(path: '/fixture'), type: DioExceptionType.connectionTimeout)
            : businessError;
        repository.presentAuthError = scenario == 'handled';
      }
      await pump(tester, MSXLoginPage(loginRepository: repository,
        securityService: FakeSecurityRepository(), challengeService: challenge), globalNavigator: true);
      await tester.enterText(find.byType(TextField).first, 'fixture@example.com');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).last, 'Fixture1');
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('login-submit')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('测试账号已停用'), scenario == 'handled' ? findsOneWidget : findsNothing);
      expect(find.text('操作未完成，请重试'), scenario == 'handled' ? findsNothing : findsOneWidget);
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
    await pump(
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
    final router = await pump(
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

  authTest('通行密钥功能未启用时，登录页隐藏通行密钥按钮及“或”分隔文案，passkeysEnable 返回 false', (tester) async {
    expect(kEnablePasskeysFeature, isFalse);
    expect(await passkeysEnable(), isFalse);

    await pump(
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

  authTest('手机缓存不回填；登录注册切换在右上角', (tester) async {
    final repo = FakeLoginRepository()
      ..cache = MSXLoginUserCache(
          loginType: MSXLoginType.mobile, userName: '123456789');
    final router = await pump(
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

  authTest('注册邮箱校验、邀请码、极验取消和邮件发送', (tester) async {
    final repo = FakeLoginRepository();
    final security = FakeSecurityRepository();
    final captcha = FakeChallenge()..result = null;
    final router = await pump(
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

  authTest('注册验证码必须点击下一步，不会在输入第六位时自动提交', (tester) async {
    final repo = FakeLoginRepository();
    await pump(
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
    await pump(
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
    await pump(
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

  authTest('迟到的渠道邀请码不会覆盖用户手动输入', (tester) async {
    final invite = Completer<String?>();
    await pump(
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
    await pump(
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
    await pump(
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

  authTest('邮箱找回密码取消极验不请求，成功进入原安全验证', (tester) async {
    final service = FakeSecurityRepository();
    final challenge = FakeChallenge()..result = null;
    final router = await pump(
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
    await pump(tester, MSXSetPwdPage(repository: repo));
    expect(
        tester
            .widget<MSXCommonButton>(
                find.byKey(const ValueKey('reset-password-submit')))
            .enable,
        isFalse);
    await tester.pumpWidget(const SizedBox());
    final router = await pump(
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

  // 普通创建密码完成后只返回上一层，不执行注册资料刷新或发布登录事件。
  authTest('普通创建密码完成后不进入注册会话流程', (tester) async {
    final service = FakeSecurityRepository();
    final router = await pump(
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

  authTest('创建密码资料刷新失败可重试，完成前不发布登录或进入成功页', (tester) async {
    final service = FakeSecurityRepository()..profileAvailable = false;
    final router = await pump(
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
    final router = await pump(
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
    await pump(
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
    expect(find.byKey(const ValueKey('auth-security-unavailable')), findsOneWidget);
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
    await pump(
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
    await pump(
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
    for (final itemType in [MSXValidateItemType.ga, MSXValidateItemType.email]) {
      final data = MSXFaAuthItemsModel(
          faCheckId: 'fixture-check-id',
          faType: 1,
          email: 'fixture@example.com',
          faItems: [
            MSXFaItemModel(
                validateItemType: itemType, codeType: 'USER_2001'),
          ]);

      await tester.pumpWidget(const SizedBox());
      final router = await pump(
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
      expect(find.byKey(const ValueKey('auth-security-unavailable')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('auth-security-unavailable')));
      await tester.pumpAndSettle();
      expect(router.routeInformationProvider.value.uri.path,
          MSXSecurityCenterRouters.resetFaItemMain);
      expect(router.routeInformationProvider.value.uri.queryParameters['faCheckId'],
          'fixture-check-id');

      // 子账户登录场景下隐藏该入口
      await tester.pumpWidget(const SizedBox());
      await pump(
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
      expect(find.byKey(const ValueKey('auth-security-unavailable')), findsNothing);

      // 找回密码场景下隐藏该入口
      await tester.pumpWidget(const SizedBox());
      await pump(
          tester,
          MSXSecurityAuthenticationCodeMainPage(
              type: itemType,
              securityResp: jsonEncode(data.toJson()),
              faBizType: MSXFaBizType.forgetPassword,
              securityService: service,
              challengeService: challenge,
              passkeySupported: () async => false),
          animatedCursor: true);
      expect(find.byKey(const ValueKey('auth-security-unavailable')), findsNothing);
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
    final router = await pump(tester, page(), animatedCursor: true);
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
    final again = await pump(tester, page(), animatedCursor: true);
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
  for (final kind in [MSXValidateItemType.email, MSXValidateItemType.ga, MSXValidateItemType.mobile]) {
    authTest('单项必验直接进入验证码页并汇总结果 ${business.name} ${kind.name}', (tester) async {
      final service = FakeSecurityRepository();
      final challenge = FakeChallenge();
      final factors = MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 2,
        faItems: [MSXFaItemModel(validateItemType: kind, codeType: business == MSXFaBizType.login ? 'USER_2001' : '102')]);
      final router = await pump(tester, MSXSecurityAuthenticationMainPage(
        securityResp: jsonEncode(factors.toJson()), faBizType: business,
        securityService: service, challengeService: challenge, passkeySupported: () async => false),
        animatedCursor: true, canPop: true);
      expect(find.byType(MSXSecurityAuthenticationNewPage), findsNothing);
      expect(find.byKey(const ValueKey('auth-code-submit')), findsOneWidget);
      expect(service.sends, kind == MSXValidateItemType.ga ? 0 : 1);
      expect(challenge.calls, 0);
      if (kind != MSXValidateItemType.ga) {
        expect(service.lastMsgType, kind == MSXValidateItemType.mobile ? 0 : 2);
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
    final factors = MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 2,
      faItems: [MSXFaItemModel(validateItemType: MSXValidateItemType.email, codeType: '102'),
        MSXFaItemModel(validateItemType: MSXValidateItemType.ga, codeType: '102')]);
    await pump(tester, MSXSecurityAuthenticationMainPage(
      securityResp: jsonEncode(factors.toJson()), faBizType: MSXFaBizType.forgetPassword,
      securityService: service, challengeService: FakeChallenge(), passkeySupported: () async => false));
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
    final router = await pump(tester,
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
    final router = await pump(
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
    await pump(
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
    await pump(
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
    await pump(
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
    await pump(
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

  Future<void> screenshot(
      WidgetTester tester, GlobalKey boundary, String name) async {
    if (Platform.environment['MSX_AUTH_SCREENSHOTS'] != '1') return;
    final render =
        boundary.currentContext!.findRenderObject() as RenderRepaintBoundary;
    await tester.runAsync(() async {
      final image = await render.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('/private/tmp/msx-$name.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  // 从真实协议链接打开弹层，检查全文末尾、关闭方式及本地渲染，不注入假文档。
  for (final privacy in [false, true]) {
    authTest('RN ${privacy ? '隐私' : '服务'}协议全文可滚动并关闭', (tester) async {
      final boundary = GlobalKey();
      await pump(tester, const Scaffold(body: MSXAuthTerms()),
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
      final titleText = (privacy
              ? strings.auth_privacy_link
              : strings.auth_terms_link)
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

  authTest('注册验证码帮助弹层、更换邮箱返回空注册表单', (tester) async {
    final security = FakeSecurityRepository();
    final challenge = FakeChallenge();
    final router = await pump(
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
    final router = await pump(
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
      ..registrationResult = MSXLoginBy2FaModel.fromMap({'accessToken': 'fixture'});
    final service = FakeSecurityRepository();
    const channel = BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.msx.HostAppInfoApi.sendNotification', StandardMessageCodec());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(channel, (_) async => <Object?>[null]);
    addTearDown(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(channel, null));
    final router = await pump(tester, MSXRegisterInputVCodePage(
        loginRepository: repo, securityService: service,
        challengeService: FakeChallenge(), registerType: MSXLoginType.email,
        registerName: 'fixture@example.com'),
        animatedCursor: true, globalNavigator: true);
    await tester.enterText(find.byType(EditableText), '123456');
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('register-code-submit')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(repo.registrations, 1);
    expect(service.profileLoads, 1);
    expect(router.routeInformationProvider.value.uri.path, MSXSecurityCenterRouters.createPasswordPage);
    expect(find.text('注册成功'), findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pump(const Duration(seconds: 3));
  });

  authTest('注册成功后的资料失败只重试刷新，不重复注册', (tester) async {
    final repo = FakeLoginRepository()
      ..registrationResult =
          MSXLoginBy2FaModel.fromMap({'accessToken': 'fixture'});
    final service = FakeSecurityRepository()..profileAvailable = false;
    await pump(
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

  authTest('多项 2FA 单项通过只返回给原验证流程，不提前请求最终凭证', (tester) async {
    final service = FakeSecurityRepository();
    final data = MSXFaAuthItemsModel(faCheckId: 'fixture', faType: 2, faItems: [
      MSXFaItemModel(validateItemType: MSXValidateItemType.ga, codeType: '1'),
      MSXFaItemModel(validateItemType: MSXValidateItemType.email, codeType: '2')
    ]);
    final router = await pump(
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
    final router = await pump(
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

  authTest('注册成功页的去交易入口返回主页面', (tester) async {
    final router = await pump(
        tester, const MSXWelcomeJoinPage(registrationComplete: true),
        canPop: true);
    expect(find.text('您的账户已创建成功'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('registration-go-trade')));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  authTest('登录通行密钥验证页展示欢迎文案、通行密钥验证提示及切换至其他验证方式入口', (tester) async {
    final service = FakeSecurityRepository();
    final completer = Completer<bool>();
    final router = await pump(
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

  authTest('密码框眼睛图标颜色：浅色模式下为黑色，深色模式下为白色', (tester) async {
    for (final isDark in [false, true]) {
      await pump(
          tester,
          const Scaffold(
              body: MSXTextFieldWidget(
                  enableObscure: true,
                  hintText: 'password')),
          dark: isDark);
      await tester.pump();
      final svg = tester.widget<SvgPicture>(find.byType(SvgPicture).first);
      final expectedColor =
          isDark ? const Color(0xFFF2F4F6) : const Color(0xFF0D0E0F);
      expect(
          svg.colorFilter,
          ColorFilter.mode(expectedColor, BlendMode.srcIn));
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
        await pump(tester, entry.value,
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
      await pump(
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
      await pump(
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
      await pump(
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
    await pump(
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
    await pump(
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
    await pump(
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

  // 本地生物识别设置页跳过与安全退出测试：
  // 验证在登录流程中进入生物识别（面容/指纹）设置页面后，点击“跳过”能安全彻底清理整个登录栈（包括本地认证页和底层的登录页），
  // 并保存“不再提示”设置，避免跳过设置后错误倒退回登录页面。
  authTest('本地生物识别设置页跳过安全退出整个登录流程，避免倒退回登录页', (tester) async {
    final fakeRepo = FakeLoginRepository();

    await pump(
      tester,
      const Scaffold(body: Text('rootPage')),
      globalNavigator: true,
      routeBuilders: {
        MSXLoginRouters.loginPage: (_) => MSXLoginPage(
              loginRepository: fakeRepo,
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
            ),
        MSXLoginRouters.localAuthSetPage: (_) => MSXLocalAuthSetPage(
              authType: 2,
              loginRepository: fakeRepo,
            ),
      },
    );

    // 跳转至登录页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    // 从登录页面跳转至本地认证设置页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.localAuthSetPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLocalAuthSetPage), findsOneWidget);

    // 验证设置面容解锁页面图标与使用面容解锁页面一致（MsximageAsset.assetSvgMsx2faImgFidoAuth，尺寸 63x63）
    final setFaceIdSvg = tester.widget<SvgPicture>(find
        .descendant(
            of: find.byType(MSXLocalAuthSetPage),
            matching: find.byType(SvgPicture))
        .at(1));
    expect(setFaceIdSvg.width, 63);
    expect(setFaceIdSvg.height, 63);
    expect(setFaceIdSvg.bytesLoader.toString(),
        contains(MsximageAsset.assetSvgMsx2faImgFidoAuth));

    // 点击复选框勾选“不再提示”
    final checkboxFinder = find.byType(MSXCheckboxView);
    expect(checkboxFinder, findsOneWidget);
    await tester.tap(checkboxFinder);
    await tester.pumpAndSettle();

    // 点击右上角“跳过”
    final skipFinder = find.text(Lt.of(Global.navigatorKey.currentContext!).skip);
    expect(skipFinder, findsOneWidget);
    await tester.tap(skipFinder);
    await tester.pumpAndSettle();

    // 验证：彻底清除整个登录栈，直接回到主界面或上级页面，不再残留登录页或本地认证页
    expect(find.byType(MSXLocalAuthSetPage), findsNothing);
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('rootPage'), findsOneWidget);
    expect(fakeRepo.promptForLocalAuth, isTrue);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // 本地生物识别设置页关闭测试：
  // 验证在本地认证设置页面点击左上角关闭按钮，同样能触发安全退出逻辑，清理全部登录层级
  authTest('本地生物识别设置页点击左上角关闭图标安全退出登录栈', (tester) async {
    final fakeRepo = FakeLoginRepository();

    await pump(
      tester,
      const Scaffold(body: Text('rootPage')),
      globalNavigator: true,
      routeBuilders: {
        MSXLoginRouters.loginPage: (_) => MSXLoginPage(
              loginRepository: fakeRepo,
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
            ),
        MSXLoginRouters.localAuthSetPage: (_) => MSXLocalAuthSetPage(
              authType: 2,
              loginRepository: fakeRepo,
            ),
      },
    );

    // 跳转至登录页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    // 从登录页面跳转至本地认证设置页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.localAuthSetPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLocalAuthSetPage), findsOneWidget);

    // 点击左上角关闭按钮（通过 SvgPicture 定位）
    final closeSvg = find
        .descendant(
            of: find.byType(MSXLocalAuthSetPage),
            matching: find.byType(SvgPicture))
        .first;
    await tester.tap(closeSvg);
    await tester.pumpAndSettle();

    // 验证：关闭图标同样触发安全退出，彻底清除登录栈
    expect(find.byType(MSXLocalAuthSetPage), findsNothing);
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('rootPage'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // 全局登录状态事件监听测试：
  // 验证登录页在接收到全局登录成功通知（例如通行密钥验证完成）时，能够自动识别并完成退栈，防止登录成功后登录页面依然挂载在前端
  authTest('登录页监听到全局登录成功事件 MSXUserLoginStatusEvent 时自动退栈', (tester) async {
    final fakeRepo = FakeLoginRepository();
    await pump(
      tester,
      const Scaffold(body: Text('returned')),
      globalNavigator: true,
      routeBuilders: {
        MSXLoginRouters.loginPage: (_) => MSXLoginPage(
              loginRepository: fakeRepo,
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
            ),
      },
    );

    Global.navigatorKey.currentContext!.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    // 触发全局登录成功事件（通行密钥验证成功后发布）
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();

    // 验证登录页自动退栈回到原页面
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('returned'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // loginPop 登录退出清理工具函数测试：
  // 验证 loginPop 能正确识别 Navigator 路由栈中的登录页面并彻底退出，同时重置 hasInLoginPage 全局标记
  authTest('loginPop 针对登录栈进行彻底清理并复位 hasInLoginPage', (tester) async {
    final fakeRepo = FakeLoginRepository();
    await pump(
      tester,
      MSXLoginPage(
        loginRepository: fakeRepo,
        securityService: FakeSecurityRepository(),
        challengeService: FakeChallenge(),
      ),
      canPop: true,
      globalNavigator: true,
    );

    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    loginPop(Global.navigatorKey.currentContext!);
    await tester.pumpAndSettle();

    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('returned'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // 登录页邮箱后缀列表二次聚焦回归测试：覆盖空白处点击失焦、完成收起失焦后二次点击输入框主动展示候选列表，以及完整邮箱不遮挡提交按钮。
  authTest('登录页输入未完整邮箱失焦后二次点击输入框，主动展示邮箱后缀列表', (tester) async {
    await pump(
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

  // 注册页邮箱后缀列表二次聚焦回归测试：保持与登录页一致的失焦重聚焦候选展示逻辑。
  authTest('注册页输入未完整邮箱失焦后二次点击输入框，主动展示邮箱后缀列表', (tester) async {
    await pump(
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

    await pump(tester, page(), animatedCursor: true);

    // 1. 验证标题与提示之间的 SizedBox 高度为 10
    final titleFinder = find.text('邮件验证码');
    expect(titleFinder, findsOneWidget);

    final titleColumn = tester.widget<Column>(find.ancestor(
      of: titleFinder,
      matching: find.byType(Column),
    ).first);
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
    final resendButtonFinder = find.descendant(
      of: formFinder,
      matching: find.byType(TextButton),
    ).first;
    final resendButton = tester.widget<TextButton>(resendButtonFinder);
    expect(resendButton.style?.alignment, Alignment.centerLeft);
    expect(resendButton.style?.padding?.resolve({}), EdgeInsets.zero);

    // 3. 验证“未收到验证码？更换邮箱”链接区域左对齐
    final helpLinkFinder = find.byKey(const ValueKey('auth-email-help'));
    expect(helpLinkFinder, findsOneWidget);
    final wrapFinder = find.ancestor(of: helpLinkFinder, matching: find.byType(Wrap)).first;
    final wrapWidget = tester.widget<Wrap>(wrapFinder);
    expect(wrapWidget.alignment, WrapAlignment.start);
    final alignFinder = find.ancestor(of: wrapFinder, matching: find.byType(Align)).first;
    final alignWidget = tester.widget<Align>(alignFinder);
    expect(alignWidget.alignment, Alignment.centerLeft);

    // 4. 同步验证注册输入验证码页面布局规范
    await tester.pumpWidget(const SizedBox());
    final registerRepo = FakeLoginRepository();
    await pump(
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
    final regTitleColumn = tester.widget<Column>(find.ancestor(
      of: regTitleFinder,
      matching: find.byType(Column),
    ).first);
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
    final regWrapFinder = find.ancestor(of: regHelpFinder, matching: find.byType(Wrap)).first;
    final regWrapWidget = tester.widget<Wrap>(regWrapFinder);
    expect(regWrapWidget.alignment, WrapAlignment.start);
    final regAlignFinder = find.ancestor(of: regWrapFinder, matching: find.byType(Align)).first;
    final regAlignWidget = tester.widget<Align>(regAlignFinder);
    expect(regAlignWidget.alignment, Alignment.centerLeft);
  });

  // 引导页移除测试：验证访问旧引导页路由直接重定向回首页（/），不再展示引导页
  authTest('访问注册引导页路由直接重定向至首页', (tester) async {
    final router = GoRouter(
      initialLocation: MSXLoginRouters.registerGuidePage,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home-main-page')),
        ),
        ...MSXLoginRouters.routersList,
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(find.text('home-main-page'), findsOneWidget);
  });

  // 面容ID解锁页 UI 规范测试：验证使用通行密钥登录页同款图标、居中解锁提示文案及底部“使用密码登录”入口
  authTest('面容ID解锁页面使用通行密钥图标，底部展示使用密码登录', (tester) async {
    bool authTapped = false;
    bool passwordLoginTapped = false;
    await pump(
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
    expect(loader.toString(), contains(MsximageAsset.assetSvgMsx2faImgFidoAuth));

    await tester.tap(find.byKey(const ValueKey('local-auth-verify-btn')));
    expect(authTapped, isTrue);

    await tester.tap(find.byKey(const ValueKey('local-auth-password-login-btn')));
    expect(passwordLoginTapped, isTrue);
  });

  // 注册连续跳转链路测试：注册页滑块发码消耗第 1 次额度，带管道符 certificate 跨路由跳转至验证码页后首次提交免滑复用第 2 次额度。
  authTest('注册连续跳转免二次滑动：发码消耗第1次凭证，验证码页首次提交直接复用第2次额度', (tester) async {
    final repo = FakeLoginRepository()
      ..registrationResult = MSXLoginBy2FaModel.fromMap(
          {'accessToken': 'fixture', 'setPwdId': 'pwd-fixture'});
    final security = FakeSecurityRepository();
    final captcha = FakeChallenge()
      ..result = const MSXLoginChallenge(certificate: 'reg-cert-001|3');

    final router = await pump(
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

    await pump(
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
    expect(
        exhaustedRepo.regCertificates, ['init-cert|3', 'refreshed-cert|3']);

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

    final router = await pump(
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

  // 安全设置与重置安全项邮箱发码滑块拦截测试（覆盖用例 6、用例 7、用例 8）：
  // 验证绑定/更换邮箱及重置安全项给新邮箱发送验证码前均触发阿里云滑块验证，取消或失败阻断发码，通过后携带 certificate。
  authTest('绑定/更换邮箱及重置安全项给新邮箱发送验证码前触发阿里云滑块验证，取消时阻断发码',
      (tester) async {
    for (final bizType in [MSXFaBizType.bindEmail, MSXFaBizType.changeEmail]) {
      int captchaCalls = 0;
      MSXLoginChallenge? captchaResult;
      await tester.pumpWidget(const SizedBox());
      await pump(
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
      captchaResult =
          const MSXLoginChallenge(certificate: 'bind-email-cert|3');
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
    await pump(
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
        .firstWhere(
            (w) => w.inputType == MSXSecurityCenterInputType.emailCode);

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
