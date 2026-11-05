import 'package:msx/main.dart' show Global;
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'dart:async';
import 'dart:io';
import 'package:flutter_easyloading/flutter_easyloading.dart';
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
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_config.dart';

// 登录流程使用可配置的仓储与验证替身，记录调用结果，避免依赖真实接口。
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

// 每个测试入口独立注册 mock、登录状态重置及可选截图字体准备。
void setUpAuthTests() {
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
}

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

// 登录页面测试宿主：统一路由、主题和本地化，销毁时释放路由并恢复屏幕尺寸。
Future<GoRouter> pumpAuthPage(WidgetTester tester, Widget page,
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
  final router = GoRouter(
      observers: [defaultLifecycleObserver],
      navigatorKey: globalNavigator ? Global.navigatorKey : null,
      initialLocation: canPop ? '/challenge' : '/',
      routes: [
        GoRoute(
            path: '/',
            builder: (_, state) =>
                canPop ? const Scaffold(body: Text('returned')) : page,
            routes: [
              if (canPop)
                GoRoute(path: 'challenge', builder: (_, state) => page)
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
                  routeBuilders[path]?.call(state) ??
                  Scaffold(body: Text(path))),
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

// 截图仅在显式启用时写入临时目录，默认单测不产生截图文件。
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
