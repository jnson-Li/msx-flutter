import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_login/msx_controller/msx_email_login_flow.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_login_entry_session_guard.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_manager/msx_session_expiry_handler.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_uri_routers.dart';

import '../../msx_login/support/msx_auth_test_support.dart';

class _TestWebViewController extends MSXWebViewController {
  _TestWebViewController({required String sourceUrl})
      : super.withoutPlatformView(sourceUrl: sourceUrl);

  final sessionTokens = <String>[];
  final requests = <Uri>[];

  @override
  Future<void> waitForWebViewSessionCleanup() => Future<void>.value();

  @override
  Future<void> writeWebViewCookie(
    String name,
    String value,
    String domain,
  ) async {
    if (name == 'token') {
      sessionTokens.add(value);
    }
  }

  @override
  void navigateWebView(Uri uri) => requests.add(uri);
}

class _FakeH5Page extends StatefulWidget {
  const _FakeH5Page({required this.controller});

  final MSXWebViewController controller;

  @override
  State<_FakeH5Page> createState() => _FakeH5PageState();
}

class _FakeH5PageState extends State<_FakeH5Page>
    with LifecycleAware, LifecycleMixin {
  @override
  void onLifecycleEvent(LifecycleEvent event) {
    if (event == LifecycleEvent.visible) {
      widget.controller.isPageVisible = true;
      widget.controller.reloadIfLoginPending();
    } else if (event == LifecycleEvent.invisible) {
      widget.controller.isPageVisible = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Text('H5WebViewPage'));
  }
}

void main() {
  setUpAuthTests();

  tearDown(() {
    MSXLoginRouters.hasInLoginPage = false;
    MSXUserInfoCase().setUserInfoCase = null;
    MSXRequest().userInfo = null;
  });

  Widget wrapRouter(GoRouter router) {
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

  MSXSessionExpiryHandler createStubExpiryHandler({
    void Function(MSXUserLoginStatusEvent event)? onSilentBroadcast,
  }) {
    return MSXSessionExpiryHandler(
      hasActiveSession: () => MSXRequest().userInfo?.token?.isNotEmpty == true,
      isAuthFlowActive: () => MSXLoginRouters.isAuthFlowActive(),
      endRequestSession: () => MSXRequest().userInfo = null,
      clearLocalAuth: () {},
      clearUserInfo: () => MSXUserInfoCase().setUserInfoCase = null,
      resetCountryPopTime: () {},
      publishLoggedOut: () => eventBus
          .fire(MSXUserLoginStatusEvent(isLogin: false, toLoginPage: true)),
      publishSilentLoggedOut: (resetRoute) {
        final event = MSXUserLoginStatusEvent(
          isLogin: false,
          toLoginPage: false,
          resetRoute: resetRoute,
        );
        onSilentBroadcast?.call(event);
        eventBus.fire(event);
      },
      pushToLogin: () {},
      hasLoginPage: () => MSXLoginRouters.hasInLoginPage,
      markLoginPage: () => MSXLoginRouters.hasInLoginPage = true,
    );
  }

  MSXLoginEntrySessionGuard createGuard({
    required Future<bool> Function(String token) probeTokenExpired,
    required MSXSessionExpiryHandler expiryHandler,
  }) {
    return MSXLoginEntrySessionGuard(
      readCurrentToken: () => MSXUserInfoManager().getUserInfo()?.token,
      readSessionGeneration: () => MSXUserInfoCase().sessionGeneration,
      probeTokenExpired: probeTokenExpired,
      onSessionExpiredConfirmed:
          expiryHandler.handleConfirmedExpiryWithoutLoginPush,
    );
  }

  void seedLoggedInToken(String token) {
    final model = MSXUserInfoModel(userId: 1001, token: token);
    MSXUserInfoCase().setUserInfoCase = model;
    MSXRequest().userInfo = model;
  }

  authTest('问题1：本地已有旧 token 时点击下一步/返回/取消极验与 2FA 不得误关登录页，拿到新 token 后正常退栈',
      (tester) async {
    seedLoggedInToken('stale_token');

    final repo = FakeLoginRepository()
      ..authResult = MSXFaAuthItemsModel(
        faCheckId: 'check_1',
        email: 'user@example.com',
        faItems: [MSXFaItemModel(validateItemType: MSXValidateItemType.email)],
      );
    final challenge = FakeChallenge();
    final expiryHandler = createStubExpiryHandler();
    final guard = createGuard(
      probeTokenExpired: (_) async => false,
      expiryHandler: expiryHandler,
    );

    late BuildContext webContext;
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      observers: [defaultLifecycleObserver],
      initialLocation: '/web',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: '/web',
          builder: (context, _) {
            webContext = context;
            return const Scaffold(body: Text('H5WebViewPage'));
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (_, __) => MSXLoginPage(
            loginRepository: repo,
            securityService: FakeSecurityRepository(),
            challengeService: challenge,
          ),
        ),
        GoRoute(
          path: MSXSecurityAuthenticationRouters.securityAuthenticationPath,
          builder: (_, __) => const Scaffold(body: Text('SecurityAuthPage')),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    // H5 通过 /account/login 拉起 App 登录页
    MSXUriRouter(loginEntrySessionGuard: guard)
        .parse(webContext, '/account/login');
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);

    // 1. 输入邮箱并点击“下一步”：即便本地仍有旧 token，也不得提前退栈回到 H5，而应停留在密码步骤
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'user@example.com',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 2. 在密码步骤按系统返回键：应退回邮箱步骤而非退出整个登录页
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsNothing);

    // 3. 再次进入密码步骤，取消极验时不退栈
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    challenge.result = null;
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'Password123',
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 4. 极验通过进入 2FA，未完成 2FA 直接返回时同样不得因旧 token 退栈
    challenge.result = const MSXLoginChallenge(certificate: 'cert');
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);

    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(find.byKey(const ValueKey('login-password')), findsOneWidget);

    // 5. 再次进入 2FA 并写入全新 token 后返回：登录页正常退栈回到 H5
    await tester.tap(find.byKey(const ValueKey('login-submit')));
    await tester.pumpAndSettle();
    expect(find.text('SecurityAuthPage'), findsOneWidget);

    seedLoggedInToken('fresh_token');
    router.pop();
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('H5WebViewPage'), findsOneWidget);
  });

  authTest('问题1+2：H5 跳登录页且后端探测确认旧 token 401 时，清理假登录态不打断登录流，重登成功返回并重载 H5',
      (tester) async {
    final line = MSXLineSwitchManager();
    final previousLine = line.currentLine;
    addTearDown(() => line.currentLine = previousLine);
    line.currentLine = MSXNetworkLine(
      mainHost: 'https://api.example.com',
      h5BaseUrl: 'https://h5.example.com',
    );

    seedLoggedInToken('expired_token');

    final webController = _TestWebViewController(
      sourceUrl: 'https://h5.example.com/activity',
    )..onInit();
    addTearDown(webController.onClose);

    final probeCompleter = Completer<bool>();
    final expiryHandler = createStubExpiryHandler();
    final guard = createGuard(
      probeTokenExpired: (_) => probeCompleter.future,
      expiryHandler: expiryHandler,
    );

    late BuildContext webContext;
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      observers: [defaultLifecycleObserver],
      initialLocation: '/web',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: '/web',
          builder: (context, _) {
            webContext = context;
            return _FakeH5Page(controller: webController);
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (_, __) => MSXLoginPage(
            loginRepository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    // 模拟 MSXApp 根节点对 resetRoute 的处理
    final rootSub = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin && event.resetRoute) {
        router.go('/');
      }
    });
    addTearDown(rootSub.cancel);

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();
    webController.loadUrl('https://h5.example.com/activity');
    await tester.pump();
    expect(webController.sessionTokens, ['expired_token']);
    expect(webController.requests, hasLength(1));

    // H5 拉起 App 登录页（WebView 进入不可见状态）
    MSXUriRouter(loginEntrySessionGuard: guard)
        .parse(webContext, '/account/login');
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(webController.isPageVisible, isFalse);

    // 后端探测返回 401：本地假登录态立即清理，但因 resetRoute=false 不得 go('/') 打断登录页
    probeCompleter.complete(true);
    await tester.pumpAndSettle();
    expect(MSXUserInfoManager().isLogin(), isFalse);
    expect(MSXRequest().userInfo, isNull);
    expect(find.byType(MSXLoginPage), findsOneWidget);
    expect(find.text('HomePage'), findsNothing);

    // 模拟用户完成登录：写入新 token 并广播登录成功事件
    seedLoggedInToken('fresh_token');
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();

    // 登录页退栈回到 H5 页面，WebView 恢复可见后触发重载并注入新 token Cookie
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('H5WebViewPage'), findsOneWidget);
    expect(webController.sessionTokens.last, 'fresh_token');
    expect(webController.requests.last.toString(),
        'https://h5.example.com/activity');

    // 结束模拟加载计时器，避免 FakeAsync 检查到未完成的页面加载超时定时器。
    webController.pageLoadTracker.finished('https://h5.example.com/activity');
  });

  authTest('问题2边界：App token 仍有效且用户取消登录页返回 H5 时，不得误踢出 App 登录态', (tester) async {
    seedLoggedInToken('valid_token');

    final expiryHandler = createStubExpiryHandler();
    final guard = createGuard(
      probeTokenExpired: (_) async => false,
      expiryHandler: expiryHandler,
    );

    late BuildContext webContext;
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      observers: [defaultLifecycleObserver],
      initialLocation: '/web',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: '/web',
          builder: (context, _) {
            webContext = context;
            return const Scaffold(body: Text('H5WebViewPage'));
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (_, __) => MSXLoginPage(
            loginRepository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    MSXUriRouter(loginEntrySessionGuard: guard)
        .parse(webContext, '/account/login');
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('H5WebViewPage'), findsOneWidget);
    expect(MSXUserInfoManager().getUserInfo()?.token, 'valid_token');
  });

  authTest('问题2边界：慢速 401 探测在用户退出登录页后才返回，执行回首页清理但不重弹登录页', (tester) async {
    seedLoggedInToken('expired_token');

    final probeCompleter = Completer<bool>();
    final silentEvents = <MSXUserLoginStatusEvent>[];
    final expiryHandler = createStubExpiryHandler(
      onSilentBroadcast: silentEvents.add,
    );
    final guard = createGuard(
      probeTokenExpired: (_) => probeCompleter.future,
      expiryHandler: expiryHandler,
    );

    late BuildContext webContext;
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      observers: [defaultLifecycleObserver],
      initialLocation: '/web',
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: '/web',
          builder: (context, _) {
            webContext = context;
            return const Scaffold(body: Text('H5WebViewPage'));
          },
        ),
        GoRoute(
          path: MSXLoginRouters.loginPage,
          builder: (_, __) => MSXLoginPage(
            loginRepository: FakeLoginRepository(),
            securityService: FakeSecurityRepository(),
            challengeService: FakeChallenge(),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);

    final rootSub = eventBus.on<MSXUserLoginStatusEvent>().listen((event) {
      if (!event.isLogin && event.resetRoute) {
        router.go('/');
      }
    });
    addTearDown(rootSub.cancel);

    await tester.pumpWidget(wrapRouter(router));
    await tester.pumpAndSettle();

    MSXUriRouter(loginEntrySessionGuard: guard)
        .parse(webContext, '/account/login');
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);

    // 用户在探测返回前已手动关闭登录页回到 H5
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('H5WebViewPage'), findsOneWidget);

    // 慢速 401 结果到达：此时已不在认证流中，清理会话并回首页，且不再重新压入登录页
    probeCompleter.complete(true);
    await tester.pumpAndSettle();
    expect(MSXUserInfoManager().isLogin(), isFalse);
    expect(silentEvents, hasLength(1));
    expect(silentEvents.single.resetRoute, isTrue);
    expect(silentEvents.single.toLoginPage, isFalse);
    expect(find.text('HomePage'), findsOneWidget);
    expect(find.byType(MSXLoginPage), findsNothing);
  });
}
