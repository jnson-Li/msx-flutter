import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_model/msx_login_model.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_login_challenge_service.dart';
import 'package:msx/msx_biz/msx_login/msx_service/msx_auth_security_service.dart';
import 'package:msx/msx_biz/msx_login/msx_repository/msx_login_repository.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_routers_host.dart';

class _FakeLoginRepository extends MSXLoginRepository {
  @override
  MSXLoginUserCache? getLoginUserCache() => null;

  @override
  Future<MSXFaAuthItemsModel?> loginByFaBeforeCheck({
    required bool isSubAccountLogin,
    String? countryCode,
    String? userName,
    String? loginPwd,
    String? puzzleValidateString,
    MSXThirdAuthDTO? thirdAuthDTO,
  }) async {
    return MSXFaAuthItemsModel(
      faCheckId: 'check123',
      faType: 1,
      email: userName,
      faItems: [
        MSXFaItemModel(
          validateItemType: MSXValidateItemType.email,
          codeType: '101',
        )
      ],
    );
  }
}

class _FakeChallengeService extends MSXLoginChallengeService {
  @override
  Future<MSXLoginChallenge?> verify() async =>
      const MSXLoginChallenge(certificate: 'cert123');
}

class _FakeSecurityService extends MSXAuthSecurityService {
  @override
  Future<bool> getCheckPwd(
          {required String userName, String? countryCode}) async =>
      true;
}

Widget _wrapWithThemeAndL10n(GoRouter router) {
  return MSXAppTheme(
    theme: MSXAppThemeData.light(),
    child: MaterialApp.router(
      routerConfig: router,
      debugShowCheckedModeBanner: false,
      builder: EasyLoading.init(),
      theme: MSXJCThemeData.light,
      locale: const Locale('zh', 'CN'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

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
    MSXUserInfoManager().updateUserInfo(userInfo: null);
  });

  testWidgets('更换登录邮箱保留前置路由历史，从登录第一步可正常返回上级页面', (tester) async {
    BuildContext? authCodeContext;

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => const Scaffold(body: Text('LoginPage')),
        ),
        GoRoute(
          path: '/security_authentication_code',
          builder: (context, state) {
            authCodeContext = context;
            return const Scaffold(body: Text('AuthCodePage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);

    // 1. 从首页进入登录页面
    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();
    expect(find.text('LoginPage'), findsOneWidget);

    // 2. 从登录页面进入安全验证码页面
    router.push('/security_authentication_code');
    await tester.pumpAndSettle();
    expect(find.text('AuthCodePage'), findsOneWidget);

    // 模拟设置了 2FA 登录上下文
    MSXLoginFaModel().setLoginFaModel(mLoginUser: 'user@example.com');
    expect(MSXLoginFaModel().loginUser, 'user@example.com');

    // 3. 在验证码页面点击“更换邮箱”
    expect(authCodeContext, isNotNull);
    MSXLoginRouters.restartEmailLogin(authCodeContext!);
    await tester.pumpAndSettle();

    // 验证：成功退回登录页面，且 2FA 上下文缓存被清空
    expect(find.text('LoginPage'), findsOneWidget);
    expect(MSXLoginFaModel().loginUser, isNull);

    // 关键验证：底层历史路由栈（HomePage）未被销毁，可以正常 Pop
    expect(router.canPop(), isTrue);

    // 4. 点击登录页的左上角返回
    router.pop();
    await tester.pumpAndSettle();

    // 验证：成功返回到最初的 HomePage
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('当处于密码步骤时更换邮箱，MSXLoginPage 通过事件重置为第一步且清空密码与输入', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    BuildContext? testContext;
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: MSXLoginChallengeService(),
          ),
        ),
        GoRoute(
          path: '/auth_code',
          builder: (context, state) {
            testContext = context;
            return const Scaffold(body: Text('AuthCode'));
          },
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);

    // 1. 进入登录页
    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    // 2. 输入邮箱并进入密码步骤
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'user@example.com');
    await tester.pumpAndSettle();

    // 点击下一步进入密码步骤
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 3. 模拟进入 2FA 页面
    router.push('/auth_code');
    await tester.pumpAndSettle();
    expect(find.text('AuthCode'), findsOneWidget);

    // 4. 在 2FA 页面点击更换邮箱
    expect(testContext, isNotNull);
    MSXLoginRouters.restartEmailLogin(testContext!);
    await tester.pumpAndSettle();

    // 验证：已回到登录页，且密码输入框已消失（重置为第一步邮箱输入）
    expect(find.byKey(const ValueKey('login-password')), findsNothing);
    expect(find.byKey(const ValueKey('login-email')), findsOneWidget);

    // 关键验证：底层 HomePage 依然保留在栈底，可以正常 Pop 返回
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('当栈中无登录页面时，restartEmailLogin 安全降级替换', (tester) async {
    BuildContext? testContext;

    final router = GoRouter(
      initialLocation: '/auth_code',
      routes: [
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => const Scaffold(body: Text('LoginPage')),
        ),
        GoRoute(
          path: '/auth_code',
          builder: (context, state) {
            testContext = context;
            return const Scaffold(body: Text('AuthCode'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('AuthCode'), findsOneWidget);

    MSXLoginFaModel().setLoginFaModel(mLoginUser: 'standalone@example.com');
    expect(testContext, isNotNull);

    MSXLoginRouters.restartEmailLogin(testContext!);
    await tester.pumpAndSettle();

    expect(find.text('LoginPage'), findsOneWidget);
    expect(MSXLoginFaModel().loginUser, isNull);
  });

  testWidgets('重置密码成功后，restartEmailLogin 恢复到对应邮箱的密码步骤并保留底层前置路由',
      (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    BuildContext? testContext;
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: MSXLoginChallengeService(),
          ),
        ),
        GoRoute(
          path: '/set_pwd',
          builder: (context, state) {
            testContext = context;
            return const Scaffold(body: Text('SetPwdPage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();

    // 1. 进入登录页
    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    // 2. 模拟进入重置密码页
    router.push('/set_pwd');
    await tester.pumpAndSettle();
    expect(find.text('SetPwdPage'), findsOneWidget);

    // 3. 重置密码成功后调用 restartEmailLogin 回到密码步骤
    expect(testContext, isNotNull);
    MSXLoginRouters.restartEmailLogin(testContext!,
        email: 'reset@example.com', passwordStep: true);
    await tester.pumpAndSettle();

    // 验证：成功退回到 LoginPage，且直接处于密码步骤
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 验证：底层 HomePage 依然保留在栈底
    expect(router.canPop(), isTrue);
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('2FA 验证成功后调用 loginPop，成功关闭 LoginPage 并回到 HomePage',
      (tester) async {
    BuildContext? authContext;
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: _FakeChallengeService(),
          ),
        ),
        GoRoute(
          path: MSXSecurityAuthenticationRouters.securityAuthenticationPath,
          builder: (context, state) {
            authContext = context;
            return const Scaffold(body: Text('SecurityAuthPage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);

    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    // 1. 输入邮箱进入密码步骤
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'user@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 2. 输入密码并点击提交，触发真实 _submit() -> flutterPushToAuth
    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'Password123');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);

    // 3. 模拟 2FA 成功保存 Token 并调用 loginPop
    expect(authContext, isNotNull);
    MSXUserInfoManager().updateUserInfo(userInfo: MSXUserInfoModel(token: 'token_mock_123'));
    loginPop(authContext!);
    await tester.pumpAndSettle();

    // 4. 检查是否成功关闭 LoginPage 并回到了 HomePage，绝不残留密码步骤！
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.byKey(const ValueKey('login-password')), findsNothing);
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('2FA 页面挂起返回且已取得 Token 时，MSXLoginPage 自动触发退出，不会停留在密码步骤',
      (tester) async {
    BuildContext? authContext;
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: _FakeChallengeService(),
          ),
        ),
        GoRoute(
          path: MSXSecurityAuthenticationRouters.securityAuthenticationPath,
          builder: (context, state) {
            authContext = context;
            return const Scaffold(body: Text('SecurityAuthPage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();

    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    // 1. 输入邮箱进入密码步骤
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'user@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();

    // 2. 输入密码并提交，进入 2FA 页面
    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'Password123');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);

    // 3. 模拟 2FA 验证完成：Token 已经写入，然后 2FA 页面退栈返回
    MSXUserInfoManager().updateUserInfo(userInfo: MSXUserInfoModel(token: 'token_2fa_success'));
    expect(authContext, isNotNull);
    router.pop();
    await tester.pumpAndSettle();

    // 4. 验证：flutterPushToAuth 返回后，MSXLoginPage 检测到 Token 存在，立即自动调用 loginPop 退出，不会停留在密码步骤
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.byKey(const ValueKey('login-password')), findsNothing);
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('登录成功后 PopScope 允许正常退栈；未登录处于密码步骤时拦截物理返回并回退到邮箱步骤',
      (tester) async {
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: _FakeChallengeService(),
          ),
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();

    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    // 1. 输入邮箱进入密码步骤
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'user@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 2. 未登录状态下触发物理返回：PopScope 应当拦截退栈，回退至邮箱输入步骤
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(find.byKey(const ValueKey('login-email')), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsNothing);

    // 3. 再次进入密码步骤
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 4. 模拟已取得登录态 Token
    MSXUserInfoManager().updateUserInfo(userInfo: MSXUserInfoModel(token: 'active_token'));
    await tester.pumpAndSettle();

    // 5. 已登录状态下触发物理返回：PopScope 应当允许正常退栈，成功退出 LoginPage
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('直接通过路由进入登录页并推进到 2FA 验证码页时，触发 401 pushToLogin 不会重复压入空白登录页',
      (tester) async {
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) => MSXLoginPage(
            loginRepository: repo,
            securityService: security,
            challengeService: _FakeChallengeService(),
          ),
        ),
        GoRoute(
          path: MSXSecurityAuthenticationRouters.securityAuthenticationPath,
          builder: (context, state) =>
              const Scaffold(body: Text('SecurityAuthPage')),
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();

    // 1. 模拟路由重定向或 URI 直接 push 进入登录页（未经过 startLoginPage）
    router.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();
    expect(MSXLoginRouters.hasInLoginPage, isTrue);
    expect(MSXDioWrapper.hasInLoginPage, isTrue);

    // 2. 输入邮箱与密码进入 2FA 验证码页面
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'user@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();

    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'Password123');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);

    // 3. 在 2FA 页面停留期间，模拟后台异步接口返回 401 触发 pushToLogin
    pushToLogin();
    await tester.pumpAndSettle();

    // 4. 验证：仍停留在 2FA 验证页，不会在栈顶再盖一层全新的空白 MSXLoginPage
    expect(find.text('SecurityAuthPage'), findsOneWidget);
    expect(find.byType(MSXLoginPage), findsNothing);

    // 5. 从 2FA 页返回登录页并退回邮箱步骤时，此前输入的邮箱保持不变（未被清空）
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    final emailField = tester.widget<TextField>(
      find.descendant(
        of: find.byKey(const ValueKey('login-email')),
        matching: find.byType(TextField),
      ),
    );
    expect(emailField.controller?.text, 'user@example.com');
  });

  testWidgets('登录页与注册页 pushReplacement 互跳后旧页延迟销毁不会清空 hasInLoginPage，进入 2FA 后防重仍然生效',
      (tester) async {
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();
    BuildContext? currentContext;

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) {
            currentContext = context;
            return const Scaffold(body: Text('HomePage'));
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) {
            currentContext = context;
            return MSXLoginPage(
              loginRepository: repo,
              securityService: security,
              challengeService: _FakeChallengeService(),
            );
          },
        ),
        GoRoute(
          path: MSXLoginRouters.registerPage,
          builder: (context, state) {
            currentContext = context;
            return const Scaffold(body: Text('RegisterPageStub'));
          },
        ),
        GoRoute(
          path: MSXSecurityAuthenticationRouters.securityAuthenticationPath,
          builder: (context, state) {
            currentContext = context;
            return const Scaffold(body: Text('SecurityAuthPage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();

    // 1. 从首页通过 startLoginPage 打开登录页 #1
    MSXLoginRouters.startLoginPage(currentContext!);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isTrue);

    // 2. 从登录页 #1 pushReplacement 到注册页，再立即通过 startReplaceLoginPage 切回登录页 #2
    MSXLoginRouters.startReplaceRegisterPage(currentContext!);
    await tester.pump();
    MSXLoginRouters.startReplaceLoginPage(currentContext!);
    await tester.pumpAndSettle();

    // 3. 验证：即使旧实例在转场结束后触发 dispose，因为新登录页仍在栈中，hasInLoginPage 保持为 true
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isTrue);
    expect(MSXDioWrapper.hasInLoginPage, isTrue);

    // 4. 在登录页 #2 输入邮箱密码并进入 2FA 页面，期间触发 pushToLogin 不会重复压栈
    await tester.enterText(
        find.byKey(const ValueKey('login-email')), 'keep@example.com');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('login-password')), 'Password123');
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);

    pushToLogin();
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);
    expect(find.byType(MSXLoginPage), findsNothing);
  });

  testWidgets('处于注册页时路由栈防重阻止 401 重复弹登录页，退出回首页后可再次正常打开登录页',
      (tester) async {
    final repo = _FakeLoginRepository();
    final security = _FakeSecurityService();
    BuildContext? currentContext;

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) {
            currentContext = context;
            return const Scaffold(body: Text('HomePage'));
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (context, state) {
            currentContext = context;
            return MSXLoginPage(
              loginRepository: repo,
              securityService: security,
              challengeService: _FakeChallengeService(),
            );
          },
        ),
        GoRoute(
          path: MSXLoginRouters.registerPage,
          builder: (context, state) {
            currentContext = context;
            return const Scaffold(body: Text('RegisterPageStub'));
          },
        ),
      ],
    );

    await tester.pumpWidget(_wrapWithThemeAndL10n(router));
    await tester.pumpAndSettle();

    // 1. 打开登录页后切换至注册页，等待旧登录页销毁
    MSXLoginRouters.startLoginPage(currentContext!);
    await tester.pumpAndSettle();
    MSXLoginRouters.startReplaceRegisterPage(currentContext!);
    await tester.pumpAndSettle();
    expect(find.text('RegisterPageStub'), findsOneWidget);

    // 2. 在注册页停留期间触发 pushToLogin，因处于认证路由栈中，不应在注册页之上再压入登录页
    pushToLogin();
    await tester.pumpAndSettle();
    expect(find.text('RegisterPageStub'), findsOneWidget);
    expect(find.byType(MSXLoginPage), findsNothing);

    // 3. 退出注册页回到首页后，认证栈已清空，再次调用 pushToLogin 应能正常打开登录页
    router.pop();
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);

    pushToLogin();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
  });
}

