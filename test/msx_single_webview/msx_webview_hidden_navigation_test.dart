// 测试在 WebView 平台接口边界隔离原生视图与网络。
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_webview_test_page.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_router/msx_generated_route_test_page.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_fail.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';
import 'package:webview_flutter/webview_flutter.dart' show WebViewWidget;
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

const _url = 'https://fixture.example/zh-CN/$msxQuotaCelebrityListH5Path';
const _homeKey = Key('fixture-home');
const _closeKey = Key('msx-webview-native-close');
const _progressKey = Key('msx-webview-progress-bar');
const _appUserAgent = 'MSX/Fixture WebView';

void main() {
  late _WebViewPlatform platform;
  late GoRouter router;

  setUp(Lokalise.initMock);

  void setFixtureUserAgent(String? userAgent) {
    final manager = MSXAppInfoManager();
    final previous = manager.appInfo;
    manager.appInfo =
        userAgent == null ? null : MSXAppInfo(userAgent: userAgent);
    addTearDown(() => manager.appInfo = previous);
  }

  Future<void> mount(
    WidgetTester tester, {
    String url = _url,
    bool dark = false,
    bool fromRouteTest = false,
    Locale locale = const Locale('en'),
  }) async {
    final previous = WebViewPlatform.instance;
    platform = _WebViewPlatform();
    WebViewPlatform.instance = platform;
    addTearDown(() {
      if (previous != null) WebViewPlatform.instance = previous;
    });
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();
    if (fromRouteTest) {
      final previousKey = Global.navigatorKey;
      Global.navigatorKey = navigatorKey;
      addTearDown(() => Global.navigatorKey = previousKey);
    }
    router = GoRouter(
      navigatorKey: navigatorKey,
      observers: [observer],
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => fromRouteTest
              ? const MSXGeneratedRouteTestPage()
              : const SizedBox(key: _homeKey),
        ),
        GoRoute(
          path: MSXRouterManifest.webViewPage,
          builder: (_, state) => _TestWebViewPage(
            state.extra as MSXInitRequest? ?? MSXInitRequest(url),
          ),
        ),
        GoRoute(
          path: '/kline/spot',
          builder: (_, state) => Text(state.queryParams['market']!),
        ),
      ],
    );
    addTearDown(router.dispose);
    final theme = dark ? MSXJCThemeData.dark : MSXJCThemeData.light;
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp.router(
        theme: theme.copyWith(platform: TargetPlatform.android),
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> submitTestUrl(WidgetTester tester, String url,
      {String Function(Lt)? actionLabel}) async {
    final input = find.byType(TextField);
    expect(input, findsOneWidget);
    final l10n = Lt.of(tester.element(input));
    await tester.enterText(input, url);
    await tester.pumpAndSettle();
    final target =
        find.text(actionLabel?.call(l10n) ?? l10n.dev_tool_test_default_url);
    await tester.ensureVisible(target);
    await tester.pumpAndSettle();
    await tester.tap(target.hitTestable());
  }

  Future<void> open(
    WidgetTester tester, {
    String url = _url,
    bool dark = false,
    bool fromRouteTest = false,
  }) async {
    await mount(tester, url: url, dark: dark, fromRouteTest: fromRouteTest);
    if (fromRouteTest) {
      await submitTestUrl(tester, url);
    } else {
      router.push(MSXRouterManifest.webViewPage);
    }
    // 页面有循环加载动画，推进路由转场而不等待动画停止。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(platform.controller.requests, [Uri.parse(url)]);
  }

  group('路由测试共用 URL 输入框', () {
    setUp(() {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const channel =
          MethodChannel('dev.fluttercommunity.plus/connectivity_status');
      messenger.setMockMethodCallHandler(channel, (_) async => null);
      addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    });

    void expectWebViewBounds(
        WidgetTester tester, Finder target, Rect expected) {
      final origin = tester.getTopLeft(find.byType(WebViewWidget));
      final actual = tester.getRect(target).shift(-origin);
      expect((actual.topLeft - expected.topLeft).distance, closeTo(0, 0.01));
      expect((actual.bottomRight - expected.bottomRight).distance,
          closeTo(0, 0.01));
    }

    testWidgets('URL 输入框有内容时可一键清空，并继续接收输入', (tester) async {
      await mount(tester, fromRouteTest: true);
      final input = find.byType(TextField);
      final l10n = Lt.of(tester.element(input));
      final clear = find.byTooltip(l10n.clear_data);
      expect(clear, findsNothing);

      await tester.enterText(input, 'https://fixture.example/preipo');
      await tester.pumpAndSettle();
      expect(clear, findsOneWidget);
      await tester.tap(clear);
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(input).controller!.text, isEmpty);
      final editableText =
          tester.widget<EditableText>(find.byType(EditableText));
      expect(editableText.focusNode.hasFocus, isTrue);
      expect(clear, findsNothing);
      expect(router.location, '/');

      await tester.enterText(input, 'https://fixture.example/market');
      await tester.pumpAndSettle();
      expect(clear, findsOneWidget);
    });

    testWidgets('三种打开方式在常规手机上等宽并排，空间不足时全宽纵排', (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await mount(tester, fromRouteTest: true);

      final input = find.byType(TextField);
      final l10n = Lt.of(tester.element(input));
      final normal =
          find.widgetWithText(FilledButton, l10n.dev_tool_test_default_url);
      final close = find.widgetWithText(
          OutlinedButton, l10n.dev_tool_test_fixed_close_url);
      final appBar = find.widgetWithText(
          OutlinedButton, l10n.dev_tool_open_fixed_app_bar_url);
      final inputRect = tester.getRect(input);
      final normalRect = tester.getRect(normal);
      expect(normalRect.top, greaterThan(inputRect.bottom));
      expect(normalRect.left, closeTo(inputRect.left, 0.01));
      expect(tester.getRect(appBar).right, closeTo(inputRect.right, 0.01));
      for (final action in [close, appBar]) {
        final rect = tester.getRect(action);
        expect(rect.top, normalRect.top);
        expect(rect.width, closeTo(normalRect.width, 0.01));
        expect(rect.height, closeTo(normalRect.height, 0.01));
      }

      await tester.binding.setSurfaceSize(const Size(320, 844));
      tester.platformDispatcher.textScaleFactorTestValue = 1.5;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await tester.pumpAndSettle();

      var previous = tester.getRect(input);
      for (final action in [normal, close, appBar]) {
        final rect = tester.getRect(action);
        expect(rect.top, greaterThan(previous.bottom));
        expect(rect.left, closeTo(previous.left, 0.01));
        expect(rect.width, closeTo(previous.width, 0.01));
        previous = rect;
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('通用容器显示网页标题', (tester) async {
      const url = 'https://fixture.example/zh-CN/preipo';
      await open(tester, url: url, fromRouteTest: true);
      final appBar = find.byType(MSXWebViewAppBar);
      expect(appBar, findsOneWidget);
      final l10n = Lt.of(tester.element(appBar));
      expect(find.text(l10n.stock_open_account), findsNothing);

      platform.controller.visibleUrl = url;
      platform.navigation.started(url);
      platform.navigation.finished(url);
      await tester.pump();
      expect(find.text('fixture'), findsOneWidget);
    });

    testWidgets('HTTPS 自绘头部按 hidNav 隐藏原生导航栏', (tester) async {
      const url = 'https://fixture.example/zh-CN/preipo?hidNav=true';
      await open(tester, url: url, fromRouteTest: true);

      expect(find.byType(MSXWebView), findsOneWidget);
      expect(find.byType(MSXWebViewAppBar), findsNothing);
    });

    testWidgets('HTTP 也打开通用 WebView', (tester) async {
      await open(tester,
          url: 'http://fixture.example/preview?q=1', fromRouteTest: true);
      expect(find.byType(MSXWebView), findsOneWidget);
    });

    testWidgets('App 深链仍按原生路由处理，并保留参数', (tester) async {
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(
          tester, 'msxpro://app.com/kline/spot?market=eth_usdt');
      await tester.pumpAndSettle();
      expect(find.text('eth_usdt'), findsOneWidget);
      expect(find.byType(MSXWebView), findsNothing);
    });

    testWidgets('缺少主机的 HTTPS 地址显示错误并留在测试页', (tester) async {
      await mount(tester, fromRouteTest: true);
      final l10n = Lt.of(tester.element(find.byType(TextField).first));
      await submitTestUrl(tester, 'https:///preipo');
      await tester.pumpAndSettle();
      expect(find.text(l10n.web_game_invalid_url), findsOneWidget);
      expect(router.location, '/');
    });

    testWidgets('独立测试容器的固定关闭按钮在首屏、导航和失败后仍可关闭', (tester) async {
      const url = 'https://fixture.example/preipo?hidNav=false';
      setFixtureUserAgent(_appUserAgent);
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(tester, url,
          actionLabel: (l10n) => l10n.dev_tool_test_fixed_close_url);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final close =
          find.byKey(const Key('msx-dev-tool-webview-close')).hitTestable();
      expect(platform.controller.requests, [Uri.parse(url)]);
      expect(platform.controller.requestUserAgents, [_appUserAgent]);
      expect(find.byType(MSXDevToolWebViewTestPage), findsOneWidget);
      expect(find.byType(MSXWebView), findsNothing);
      expect(close, findsOneWidget);
      expect(find.byType(MSXJCAppBar), findsNothing);
      final webTopLeft = tester.getTopLeft(find.byType(WebViewWidget));
      final icon =
          find.descendant(of: close, matching: find.byType(SvgPicture));
      expectWebViewBounds(tester, close, const Rect.fromLTWH(6, 0, 44, 44));
      expectWebViewBounds(tester, icon, const Rect.fromLTWH(16, 10, 24, 24));
      expect(tester.getTopLeft(find.byType(LinearProgressIndicator)).dy,
          webTopLeft.dy + 44);
      expect(
          (tester.widget<SvgPicture>(icon).bytesLoader as SvgAssetLoader)
              .assetName,
          MsximageAsset.assetSvgMsxIconsIconBack);

      platform.controller.visibleUrl = url;
      platform.navigation.started(url);
      platform.navigation.progress(100);
      platform.navigation.finished(url);
      await tester.pumpAndSettle();

      expect(close, findsOneWidget);
      expect(find.byType(LinearProgressIndicator), findsNothing);
      expectWebViewBounds(tester, close, const Rect.fromLTWH(6, 0, 44, 44));
      expectWebViewBounds(tester, icon, const Rect.fromLTWH(16, 10, 24, 24));

      platform.navigation.started('https://fixture.example/next?hidNav=false');
      platform.navigation.error(const WebResourceError(
        errorCode: -1009,
        description: 'fixture',
        isForMainFrame: true,
      ));
      await tester.pump();
      expect(close, findsOneWidget);
      expectWebViewBounds(tester, close, const Rect.fromLTWH(6, 0, 44, 44));
      expectWebViewBounds(tester, icon, const Rect.fromLTWH(16, 10, 24, 24));
      final l10n = Lt.of(tester.element(close));
      expect(find.text(l10n.webview_load_fail), findsOneWidget);
      await tester.tap(find.text(l10n.auth_retry));
      await tester.pump();
      expect(platform.controller.requests, [Uri.parse(url), Uri.parse(url)]);
      expect(platform.controller.requestUserAgents,
          [_appUserAgent, _appUserAgent]);
      expect(close, findsOneWidget);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byType(MSXGeneratedRouteTestPage), findsOneWidget);
      expect(platform.controller.goBackCalls, 0);
    });

    testWidgets('调试容器的名人持仓详情使用统一返回箭头布局', (tester) async {
      setFixtureUserAgent(null);
      tester.view.padding = const FakeViewPadding(top: 44);
      addTearDown(tester.view.resetPadding);
      final url =
          'https://fixture.example/zh-CN/${msxQuotaCelebrityDetailH5Path(1)}';
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(tester, url,
          actionLabel: (l10n) => l10n.dev_tool_test_fixed_close_url);
      await tester.pumpAndSettle();

      expect(platform.controller.requestUserAgents, [null]);
      final close = find.byKey(const Key('msx-dev-tool-webview-close'));
      final icon =
          find.descendant(of: close, matching: find.byType(SvgPicture));
      expect(
          tester.widget<SvgPicture>(icon).bytesLoader,
          isA<SvgAssetLoader>().having((loader) => loader.assetName,
              'assetName', MsximageAsset.assetSvgMsxIconsIconBack));
      expectWebViewBounds(tester, close, const Rect.fromLTWH(6, 0, 44, 44));
      expectWebViewBounds(tester, icon, const Rect.fromLTWH(16, 10, 24, 24));
      expect(tester.getTopLeft(close).dy,
          closeTo(44 / tester.view.devicePixelRatio, 0.01));
    });

    testWidgets('独立测试容器的固定 App 导航栏忽略 hidNav 并显示网页标题', (tester) async {
      const url = 'https://fixture.example/preipo?hidNav=true';
      setFixtureUserAgent(_appUserAgent);
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(tester, url,
          actionLabel: (l10n) => l10n.dev_tool_open_fixed_app_bar_url);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final appBar = find.byType(MSXJCAppBar);
      expect(platform.controller.requests, [Uri.parse(url)]);
      expect(platform.controller.requestUserAgents, [_appUserAgent]);
      expect(find.byType(MSXDevToolWebViewTestPage), findsOneWidget);
      expect(find.byType(MSXWebView), findsNothing);
      expect(platform.controller.hasChannel('jc_h5'), isFalse);
      expect(appBar, findsOneWidget);

      const next = 'https://fixture.example/next?hidNav=true';
      platform.controller.visibleUrl = next;
      platform.navigation.started(next);
      platform.navigation.progress(100);
      platform.navigation.finished(next);
      await tester.pumpAndSettle();

      expect(find.descendant(of: appBar, matching: find.text('fixture')),
          findsOneWidget);
      expect(find.byKey(const Key('msx-dev-tool-webview-close')), findsNothing);
      await tester
          .tap(find.descendant(of: appBar, matching: find.byType(InkWell)));
      await tester.pumpAndSettle();
      expect(find.byType(MSXGeneratedRouteTestPage), findsOneWidget);
    });

    testWidgets('固定 App 导航栏保留新网页标题，忽略旧导航迟到的标题', (tester) async {
      const first = 'https://fixture.example/first';
      const next = 'https://fixture.example/next';
      await mount(tester,
          fromRouteTest: true, locale: const Locale('zh', 'CN'));
      await submitTestUrl(tester, first,
          actionLabel: (l10n) => l10n.dev_tool_open_fixed_app_bar_url);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final oldTitle = Completer<String?>();
      var oldTitleRequested = false;
      final controller = platform.controller;
      controller.lookupTitle = () {
        oldTitleRequested = true;
        return oldTitle.future;
      };
      controller.visibleUrl = first;
      platform.navigation.started(first);
      platform.navigation.finished(first);
      await tester.pump();
      expect(oldTitleRequested, isTrue);

      controller.lookupTitle = () async => '当前网页标题';
      controller.visibleUrl = next;
      platform.navigation.started(next);
      platform.navigation.finished(next);
      await tester.pumpAndSettle();

      final appBar = find.byType(MSXJCAppBar);
      final currentTitle =
          find.descendant(of: appBar, matching: find.text('当前网页标题'));
      expect(currentTitle, findsOneWidget);
      oldTitle.complete('过期网页标题');
      await tester.pumpAndSettle();

      expect(currentTitle, findsOneWidget);
      expect(find.text('过期网页标题'), findsNothing);
    });

    testWidgets('固定关闭入口拒绝 App 深链', (tester) async {
      await mount(tester, fromRouteTest: true);
      final l10n = Lt.of(tester.element(find.byType(TextField)));
      await submitTestUrl(tester, 'msxpro://app.com/kline/spot?market=eth_usdt',
          actionLabel: (l10n) => l10n.dev_tool_test_fixed_close_url);
      await tester.pumpAndSettle();
      expect(find.text(l10n.web_game_invalid_url), findsOneWidget);
      expect(router.location, '/');
    });

    testWidgets('固定 App 导航栏入口拒绝缺少主机的 HTTPS 地址', (tester) async {
      await mount(tester, fromRouteTest: true);
      final l10n = Lt.of(tester.element(find.byType(TextField)));
      await submitTestUrl(tester, 'https:///preipo',
          actionLabel: (l10n) => l10n.dev_tool_open_fixed_app_bar_url);
      await tester.pumpAndSettle();
      expect(find.text(l10n.web_game_invalid_url), findsOneWidget);
      expect(find.byType(MSXGeneratedRouteTestPage), findsOneWidget);
      expect(find.byType(MSXDevToolWebViewTestPage), findsNothing);
    });

    testWidgets('固定样式本机预览随登录状态同步 Cookie，桥只响应原始 origin', (tester) async {
      final previousDevTool = MSXDevToolConfig.devOpen;
      final user = MSXUserInfoCase();
      final previousUser = user.getUserInfoCase;
      addTearDown(() {
        MSXDevToolConfig.setDevOpenForCurrentRun(previousDevTool);
        user.setUserInfoCase = previousUser;
      });
      MSXDevToolConfig.setDevOpenForCurrentRun(true);
      user.setUserInfoCase = null;
      const url = 'http://127.0.0.1:3000/page';
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(tester, url,
          actionLabel: (l10n) => l10n.dev_tool_test_fixed_close_url);
      await tester.pumpAndSettle();
      expect(platform.controller.requests, [Uri.parse(url)]);
      expect(platform.cookies.values, isEmpty);

      user.setUserInfoCase = MSXUserInfoModel(token: 'fixture-token');
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
      await tester.pumpAndSettle();
      if (kIsStorePackage) {
        expect(platform.controller.requests, [Uri.parse(url)]);
        expect(platform.cookies.values, isEmpty);
        expect(platform.controller.prompt, isNull);
        return;
      }
      expect(platform.controller.requests, [Uri.parse(url), Uri.parse(url)]);
      final cookie = platform.cookies.values.single;
      expect(cookie.name, 'token');
      expect(cookie.domain, '127.0.0.1');
      expect(cookie.value, 'fixture-token');

      Future<String> callToken(String source, String method) =>
          platform.controller.prompt!(JavaScriptTextInputDialogRequest(
            url: source,
            message: '_dsbridge=$method',
            defaultText: null,
          ));
      expect(await callToken(url, 'appToken'), contains('fixture-token'));
      expect(await callToken(url, 'userToken'), contains('fixture-token'));
      expect(await callToken('http://127.0.0.1:3001/page', 'appToken'),
          '{"code":0,"data":""}');
      expect(await callToken('https://example.org/page', 'userToken'),
          '{"code":0,"data":""}');

      user.setUserInfoCase = null;
      eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
      await tester.pumpAndSettle();
      expect(platform.controller.requests, hasLength(3));
      expect(platform.cookies.values, hasLength(1));
      expect(await callToken(url, 'appToken'), '{"code":0,"data":""}');

      final manager = MSXLineSwitchManager();
      final previousLine = manager.currentLine;
      addTearDown(() => manager.currentLine = previousLine);
      const qaUrl = 'https://qa.example.net/page';
      manager.currentLine = MSXNetworkLine(h5BaseUrl: 'https://qa.example.net');
      await tester.tap(find.byKey(const Key('msx-dev-tool-webview-close')));
      await tester.pumpAndSettle();
      user.setUserInfoCase = MSXUserInfoModel(token: 'fixture-token');
      await submitTestUrl(tester, qaUrl,
          actionLabel: (l10n) => l10n.dev_tool_open_fixed_app_bar_url);
      await tester.pumpAndSettle();
      expect(platform.controller.requests, [Uri.parse(qaUrl)]);
      expect(platform.cookies.values.map((cookie) => cookie.domain),
          ['127.0.0.1', 'qa.example.net']);
      expect(await callToken(qaUrl, 'appToken'), contains('fixture-token'));
    });

    testWidgets('调试入口不把 token 和用户 ID 占位符写入 URL', (tester) async {
      final user = MSXUserInfoCase();
      final previousUser = user.getUserInfoCase;
      addTearDown(() => user.setUserInfoCase = previousUser);
      user.setUserInfoCase =
          MSXUserInfoModel(token: 'fixture-token', userId: 42);
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(
          tester, 'http://localhost:3000/?token=__token__&user=__userId__');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(platform.controller.requests.single.queryParameters,
          {'token': '', 'user': ''});
      final page = tester.widget<MSXWebViewPage>(find.byType(_TestWebViewPage));
      expect(page.initRequest.injectPlatformCredential, !kIsStorePackage);
    });

    testWidgets('默认预览对相似主机关闭凭据注入', (tester) async {
      await mount(tester, fromRouteTest: true);
      await submitTestUrl(tester, 'http://localhost.example.org:3000/page');
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      final page = tester.widget<MSXWebViewPage>(find.byType(_TestWebViewPage));
      expect(page.initRequest.injectPlatformCredential, isFalse);
    });
  });

  testWidgets('等待 H5 首屏期间可以立即通过左上角退出', (tester) async {
    tester.view.padding = const FakeViewPadding(top: 44);
    addTearDown(tester.view.resetPadding);
    await open(tester);
    expect(find.byKey(_closeKey), findsOneWidget);
    platform.navigation.started(_url);
    platform.navigation.progress(40);
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.byKey(_closeKey), findsOneWidget);
    expect(find.byType(MSXWebViewLoadingIndicator), findsOneWidget);
    final progressBar = find.byKey(_progressKey);
    expect(progressBar, findsOneWidget);
    final pageWidth = MediaQuery.sizeOf(tester.element(progressBar)).width;
    expect(tester.getSize(progressBar), Size(pageWidth * 0.4, 2));
    final safeTop = 44 / tester.view.devicePixelRatio;
    final closeBounds = tester.getRect(find.byKey(_closeKey));
    expect(closeBounds.left, closeTo(0, 0.01));
    expect(closeBounds.top, closeTo(safeTop, 0.01));
    expect(closeBounds.size, const Size(56, 44));
    final overlayLabel = find.text('App 返回 · 56 × 44 dp · 非导航栏');
    final sizeLabel = find.textContaining(RegExp(r'^WebView .* dp$'));
    final loadingBackground = find.ancestor(
      of: find.byType(MSXWebViewLoadingIndicator),
      matching: find.byType(ColoredBox),
    );
    final webBounds = tester.getRect(find.byType(MSXWebView));
    expect(overlayLabel, findsNothing);
    expect(sizeLabel, findsNothing);
    expect(tester.widget<ColoredBox>(loadingBackground.first).color,
        isNot(const Color(0xFFE2F7F4)));
    addTearDown(() => MSXDevToolConfig.setShowWebViewArea(false));
    MSXDevToolConfig.setShowWebViewArea(true);
    await tester.pump();
    expect(MSXDevToolConfig.showWebViewAreaListenable.value, !kIsStorePackage);
    if (kIsStorePackage) {
      expect(sizeLabel, findsNothing);
      expect(overlayLabel, findsNothing);
      expect(tester.widget<ColoredBox>(loadingBackground.first).color,
          isNot(const Color(0xFFE2F7F4)));
    } else {
      expect(sizeLabel, findsOneWidget);
      expect(overlayLabel, findsOneWidget);
      expect(overlayLabel.hitTestable(), findsNothing);
      expect(
          tester.getTopLeft(overlayLabel).dx, greaterThan(closeBounds.right));
      expect(webBounds.contains(tester.getCenter(overlayLabel)), isTrue);
      expect(tester.widget<ColoredBox>(loadingBackground.first).color,
          const Color(0xFFE2F7F4));
    }
    expect(webBounds.contains(closeBounds.center), isTrue);
    expect(tester.getRect(find.byType(MSXWebView)), webBounds);
    expect(tester.getRect(find.byKey(_closeKey)), closeBounds);
    expect(tester.getTopLeft(progressBar).dy, closeTo(safeTop + 44, 0.01));
    final closeIcon = find.descendant(
      of: find.byKey(_closeKey),
      matching: find.byType(SvgPicture),
    );
    final iconBounds = tester.getRect(closeIcon).shift(-webBounds.topLeft);
    expect(iconBounds.left, closeTo(16, 0.01));
    expect(iconBounds.top, closeTo(10, 0.01));
    expect(tester.getSize(closeIcon), const Size(24, 24));
    MSXDevToolConfig.setShowWebViewArea(false);
    await tester.pump();
    expect(overlayLabel, findsNothing);
    expect(sizeLabel, findsNothing);
    expect(platform.controller.requests, [Uri.parse(_url)]);
    await tester.tapAt(closeBounds.topLeft + const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
    expect(Get.isRegistered<MSXWebViewController>(), isFalse);
  });

  testWidgets('名人持仓详情使用统一返回箭头布局', (tester) async {
    final url =
        'https://fixture.example/zh-CN/${msxQuotaCelebrityDetailH5Path(1)}';
    await open(tester, url: url);
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    expect(
        tester.widget<SvgPicture>(icon).bytesLoader,
        isA<SvgAssetLoader>().having((loader) => loader.assetName, 'assetName',
            MsximageAsset.assetSvgMsxIconsIconBack));
    expect(tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(Color(0xFF0D0E0F), BlendMode.srcATop));
    final webTopLeft = tester.getTopLeft(find.byType(MSXWebView));
    expect(tester.getRect(icon).shift(-webTopLeft),
        const Rect.fromLTWH(16, 10, 24, 24));
    expect(tester.getRect(close).shift(-webTopLeft),
        const Rect.fromLTWH(0, 0, 56, 44));
    await tester.tapAt(tester.getTopLeft(close) + const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
  });

  testWidgets('深色 App 主题下，名人持仓详情的原生箭头使用浅色', (tester) async {
    final url =
        'https://fixture.example/zh-CN/${msxQuotaCelebrityDetailH5Path(1)}';
    await open(tester, url: url, dark: true);
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    expect(tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(Color(0xFFF2F4F6), BlendMode.srcATop));
    await tester.tap(close);
    await tester.pumpAndSettle();
  });

  testWidgets('浅色 App 主题下，强制深色 H5 的原生箭头使用浅色', (tester) async {
    await open(tester,
        url: 'https://fixture.example/benefit-center?hidNav=true');
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    expect(tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(Color(0xFFF2F4F6), BlendMode.srcATop));
    await tester.tap(close);
    await tester.pumpAndSettle();
  });

  testWidgets('Pre-IPO 加载和重定向时使用与网页相同的返回箭头', (tester) async {
    const h5BackPath = 'M10.8284 12.0007L15.7782 16.9504L14.364 18.3646L'
        '8 12.0007L14.364 5.63672L15.7782 7.05093L10.8284 12.0007Z';
    await open(tester, url: 'https://fixture.example/preipo?hidNav=true');
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    final webTopLeft = tester.getTopLeft(find.byType(MSXWebView));
    expect(tester.getRect(close).shift(-webTopLeft),
        const Rect.fromLTWH(0, 0, 56, 44));
    expect(tester.getRect(icon).shift(-webTopLeft),
        const Rect.fromLTWH(16, 10, 24, 24));
    final backIcon = tester.widget<SvgPicture>(icon).bytesLoader;
    expect(backIcon, isA<SvgAssetLoader>());
    final assetName = (backIcon as SvgAssetLoader).assetName;
    expect(assetName, MsximageAsset.assetSvgMsxIconsIconBack);
    final svg = await tester.runAsync(() => rootBundle.loadString(assetName));
    expect(svg, contains('d="$h5BackPath"'));

    const redirected =
        'https://fixture.example/zh-CN/preipo/subscribing?hidNav=true';
    platform.controller.visibleUrl = redirected;
    platform.navigation.started(redirected);
    await tester.pump();
    expect(tester.widget<SvgPicture>(icon).bytesLoader, backIcon);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
  });

  testWidgets('AppBar 连点只回退一页，目标网页完成后可继续返回', (tester) async {
    const entry = 'https://fixture.example/zh-CN/msx-privileges-page';
    const whitepaper = 'https://fixture.example/zh-CN/msx-whitepaper';
    await open(tester, url: entry);
    platform.controller.visibleUrl = entry;
    platform.controller.canNavigateBack = false;
    platform.navigation.started(entry);
    platform.navigation.finished(entry);
    await tester.pump();

    platform.controller.visibleUrl = whitepaper;
    platform.controller.canNavigateBack = true;
    platform.navigation.started(whitepaper);
    platform.navigation.finished(whitepaper);
    await tester.pumpAndSettle();

    final appBar = find.byType(MSXWebViewAppBar);
    final back = find.byKey(const ValueKey('msx-app-bar-back'));
    expect(
      find.descendant(of: appBar, matching: find.byType(MSXWebViewCloseButton)),
      findsNothing,
    );
    final history = Completer<bool>();
    platform.controller.lookupHistory = () => history.future;
    await tester.tap(back);
    await tester.tap(back);
    await tester.pump();
    expect(platform.controller.goBackCalls, 0);
    history.complete(true);
    platform.controller.lookupHistory = null;
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);

    // 平台的 goBack 调用已返回，但目标网页尚未完成导航。
    await tester.tap(back);
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);
    expect(find.byType(MSXWebView), findsOneWidget);

    platform.controller.visibleUrl = entry;
    platform.controller.canNavigateBack = false;
    platform.navigation.started(entry);
    platform.navigation.finished(entry);
    await tester.pumpAndSettle();
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 1);
  });

  testWidgets('AppBar 连点等待 SPA 回退上报，忽略离开页的重复上报', (tester) async {
    const entry = 'https://fixture.example/list?hidNav=false';
    const detail = 'https://fixture.example/detail?hidNav=false';
    await open(tester, url: entry);
    platform.controller.visibleUrl = entry;
    platform.navigation.started(entry);
    platform.navigation.finished(entry);
    await tester.pumpAndSettle();

    void reportRoute(String url) {
      platform.controller.visibleUrl = url;
      platform.controller
          .send('jc_h5', '{"type":"refreshNavState","url":"$url"}');
    }

    reportRoute(detail);
    await tester.pumpAndSettle();
    final back = find.byKey(const ValueKey('msx-app-bar-back'));
    await tester.tap(back);
    await tester.pump();
    reportRoute(detail);
    await tester.pump();
    await tester.tap(back);
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);

    platform.controller.canNavigateBack = false;
    reportRoute(entry);
    await tester.pumpAndSettle();
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 1);
  });

  testWidgets('AppBar 返回查询超时后可以重试，忽略迟到的查询', (tester) async {
    const url = 'https://fixture.example/list?hidNav=false';
    await open(tester, url: url);
    platform.controller.visibleUrl = url;
    platform.navigation.started(url);
    platform.navigation.finished(url);
    await tester.pumpAndSettle();

    final pending = Completer<bool>();
    platform.controller.lookupHistory = () => pending.future;
    final back = find.byKey(const ValueKey('msx-app-bar-back'));
    await tester.tap(back);
    await tester.pump(const Duration(seconds: 3));
    platform.controller.lookupHistory = null;
    await tester.tap(back);
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);

    pending.complete(true);
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);
    await tester.pump(const Duration(seconds: 3));
  });

  testWidgets('AppBar 的 backToFinish 仍直接关闭有历史的 WebView', (tester) async {
    const url = 'https://fixture.example/list?backToFinish=true';
    await open(tester, url: url);
    platform.controller.canNavigateBack = true;
    await tester.tap(find.byKey(const ValueKey('msx-app-bar-back')));
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
  });

  for (final appBarFirst in [true, false]) {
    final order = appBarFirst ? 'AppBar 后按系统返回' : '系统返回后点 AppBar';
    testWidgets('交叉返回只执行一次：$order', (tester) async {
      const entry = 'https://fixture.example/list?backToFinish=false';
      const detail = 'https://fixture.example/detail';
      await open(tester, url: entry);
      platform.controller.visibleUrl = entry;
      platform.controller.canNavigateBack = false;
      platform.navigation.started(entry);
      platform.navigation.finished(entry);
      await tester.pumpAndSettle();

      platform.controller.visibleUrl = detail;
      platform.controller.canNavigateBack = true;
      platform.navigation.started(detail);
      platform.navigation.finished(detail);
      await tester.pumpAndSettle();
      final back = find.byKey(const ValueKey('msx-app-bar-back'));

      if (appBarFirst) {
        await tester.tap(back);
        await tester.pump();
        await tester.binding.handlePopRoute();
      } else {
        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.tap(back);
      }
      await tester.pump();
      expect(platform.controller.goBackCalls, 1);
      expect(find.byType(MSXWebView), findsOneWidget);

      platform.controller.visibleUrl = entry;
      platform.controller.canNavigateBack = false;
      platform.navigation.started(entry);
      platform.navigation.finished(entry);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byKey(_homeKey), findsOneWidget);
      expect(platform.controller.goBackCalls, 1);
    });
  }

  testWidgets('系统返回的 backToFinish 直接关闭有历史的 WebView', (tester) async {
    const url = 'https://fixture.example/list?backToFinish=true';
    await open(tester, url: url);
    platform.controller.visibleUrl = url;
    platform.controller.canNavigateBack = true;
    platform.navigation.started(url);
    platform.navigation.finished(url);
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
  });

  testWidgets('SPA 切到详情后系统返回先退网页，再退出 WebView', (tester) async {
    const entry = 'https://fixture.example/list?hidNav=true';
    const detail = 'https://fixture.example/detail?hidNav=true';
    await open(tester, url: entry);
    platform.controller.visibleUrl = entry;
    platform.controller.canNavigateBack = false;
    platform.navigation.started(entry);
    platform.navigation.finished(entry);
    await tester.pumpAndSettle();

    platform.controller.visibleUrl = detail;
    platform.controller.canNavigateBack = true;
    platform.controller
        .send('jc_h5', '{"type":"refreshNavState","url":"$detail"}');
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(MSXWebView), findsOneWidget);
    expect(platform.controller.goBackCalls, 1);

    platform.controller.visibleUrl = entry;
    platform.controller.canNavigateBack = false;
    platform.controller
        .send('jc_h5', '{"type":"refreshNavState","url":"$entry"}');
    await tester.pumpAndSettle();
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 1);
  });

  testWidgets('SPA 历史查询尚未完成时，系统返回使用最新结果', (tester) async {
    const entry = 'https://fixture.example/list?hidNav=true';
    const detail = 'https://fixture.example/detail?hidNav=true';
    await open(tester, url: entry);
    platform.controller.visibleUrl = entry;
    platform.controller.canNavigateBack = false;
    platform.navigation.started(entry);
    platform.navigation.finished(entry);
    await tester.pumpAndSettle();

    final pending = Completer<bool>();
    platform.controller.visibleUrl = detail;
    platform.controller.canNavigateBack = true;
    platform.controller.lookupHistory = () => pending.future;
    platform.controller
        .send('jc_h5', '{"type":"refreshNavState","url":"$detail"}');
    await tester.pump();

    platform.controller.lookupHistory = null;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(platform.controller.goBackCalls, 1);
    expect(find.byType(MSXWebView), findsOneWidget);

    pending.complete(false);
    await tester.pump();
    final controller = Get.find<MSXWebViewController>();
    expect(controller.canPopAppRoute, isFalse);
  });

  testWidgets('SPA 历史查询失败后，系统返回重新确认有无上一页', (tester) async {
    const entry = 'https://fixture.example/list?hidNav=true';
    await open(tester, url: entry);
    platform.controller.visibleUrl = entry;
    platform.controller.canNavigateBack = false;
    platform.navigation.started(entry);
    platform.navigation.finished(entry);
    await tester.pumpAndSettle();

    platform.controller.lookupHistory = () async => throw StateError('fixture');
    platform.controller
        .send('jc_h5', '{"type":"refreshNavState","url":"$entry"}');
    await tester.pumpAndSettle();
    expect(Get.find<MSXWebViewController>().canPopAppRoute, isFalse);

    platform.controller.lookupHistory = null;
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
  });

  testWidgets('临时返回和 App 导航栏在普通及展开窗口的点击区对齐', (tester) async {
    const url = 'https://fixture.example/preipo?hidNav=true';
    tester.view.devicePixelRatio = 1;
    const insets = FakeViewPadding(top: 24, left: 30, right: 20);
    tester.view.padding = insets;
    tester.view.viewPadding = insets;
    tester.view.physicalSize = const Size(466, 840);
    addTearDown(tester.view.reset);
    await open(tester, url: url);
    await tester.pump(const Duration(milliseconds: 400));
    final controller = Get.find<MSXWebViewController>();
    final temporaryBack = find.byKey(_closeKey);
    final appBarBack = find.byKey(const ValueKey('msx-app-bar-back'));

    final expectedBounds = {
      const Size(466, 840): const Rect.fromLTWH(30, 24, 56, 44),
      const Size(1100, 700): const Rect.fromLTWH(54, 40, 44, 44),
    };
    for (final entry in expectedBounds.entries) {
      tester.view.physicalSize = entry.key;
      for (final useSafeArea in [true, false]) {
        controller.safeArea.value = useSafeArea;
        final expected = useSafeArea
            ? entry.value
            : entry.value.shift(const Offset(20, 0));
        controller.needHideNav.value = true;
        await tester.pump();
        expect(tester.getRect(temporaryBack), expected);

        controller.needHideNav.value = false;
        await tester.pump();
        expect(tester.getRect(appBarBack), expected);
      }
    }
  });

  testWidgets('Duo 展开的 Pre-IPO 加载和失败只显示 App 箭头，成功后交给 H5', (tester) async {
    const url = 'https://fixture.example/zh-CN/preipo?hidNav=true';
    const expanded = Size(1100, 700);
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = expanded;
    const insets = FakeViewPadding(top: 24, left: 64, right: 84);
    tester.view.padding = insets;
    tester.view.viewPadding = insets;
    addTearDown(tester.view.reset);
    await open(tester, url: url);
    // 等路由转场结束后量坐标，加载动画继续运行。
    await tester.pump(const Duration(milliseconds: 400));

    final webView = find.byType(MSXWebView);
    final appArrow = find.byKey(_closeKey);
    final appBar = find.byType(MSXWebViewAppBar);
    expect(appBar, findsNothing);
    final webBounds = tester.getRect(webView);
    expect(webBounds.topLeft, const Offset(88, 40));
    final arrowBounds = tester.getRect(appArrow);
    expect(arrowBounds.shift(-webBounds.topLeft),
        const Rect.fromLTWH(0, 0, 44, 44));
    final arrowIcon =
        find.descendant(of: appArrow, matching: find.byType(SvgPicture));
    expect(tester.getRect(arrowIcon).shift(-webBounds.topLeft),
        const Rect.fromLTWH(16, 10, 24, 24));
    expect(appArrow.hitTestable(), findsOneWidget);

    for (final size in [const Size(466, 840), expanded]) {
      tester.view.physicalSize = size;
      await tester.pump();
      expect(appBar, findsNothing);
      expect(appArrow.hitTestable(), findsOneWidget);
    }
    expect(platform.controller.requests, [Uri.parse(url)]);

    platform.navigation.started(url);
    platform.navigation.error(const WebResourceError(
      errorCode: -1009,
      description: 'fixture',
      isForMainFrame: true,
    ));
    await tester.pump();
    expect(appBar, findsNothing);
    expect(appArrow.hitTestable(), findsOneWidget);
    expect(tester.getRect(appArrow), arrowBounds);
    final strings = Lt.of(tester.element(appArrow));
    expect(find.text(strings.webview_load_fail), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(MSXWebViewFail),
        matching: find.byType(IconButton),
      ),
      findsNothing,
    );

    await tester.tap(find.text(strings.auth_retry));
    await tester.pump();
    expect(appBar, findsNothing);
    expect(appArrow.hitTestable(), findsOneWidget);
    expect(platform.controller.requests, [Uri.parse(url), Uri.parse(url)]);
    platform.navigation.started(url);
    platform.navigation.finished(url);
    await tester.pumpAndSettle();
    expect(appBar, findsNothing);
    expect(appArrow, findsNothing);
    expect(find.byType(MSXWebViewLoadingIndicator), findsNothing);
    expect(find.byType(MSXWebViewFail), findsNothing);
    expect(tester.getRect(webView), webBounds);

    platform.controller.send('jc_h5', '{"type":"webClose"}');
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
  });

  testWidgets('加载中 Android 返回退出容器，即使 WebView 已有历史', (tester) async {
    await open(tester);
    final state =
        tester.state<MSX_DappPageState>(find.byType(_TestWebViewPage));
    state.controller.canBack.value = false;
    platform.navigation.started(_url);
    await tester.pump();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
  });

  testWidgets('名人持仓 H5 交接时立即移除 App 返回箭头，仅进度条淡出', (tester) async {
    MSXDevToolConfig.setShowWebViewArea(true);
    addTearDown(() => MSXDevToolConfig.setShowWebViewArea(false));
    await open(tester);
    platform.navigation.started(_url);
    platform.navigation.progress(100);
    await tester.pump();
    final arrow = find.byKey(_closeKey);
    final progressBar = find.byKey(_progressKey);
    final controls = find.byType(AnimatedOpacity);
    final fade =
        find.descendant(of: controls, matching: find.byType(FadeTransition));
    final pageWidth = MediaQuery.sizeOf(tester.element(progressBar)).width;
    final progressTop = tester.getTopLeft(progressBar).dy;
    final webBounds = tester.getRect(find.byType(MSXWebView));
    expect(find.byType(MSXWebViewAppBar), findsNothing);
    expect(arrow.hitTestable(), findsOneWidget);
    expect(find.byType(MSXWebViewLoadingIndicator), findsOneWidget);
    expect(tester.getSize(progressBar), Size(pageWidth * 0.99, 2));
    expect(tester.widget<FadeTransition>(fade).opacity.value, 1);
    expect(platform.controller.hasChannel('firstScreenReady'), isFalse);

    platform.navigation.finished(_url);
    await tester.pump();
    expect(arrow, findsNothing);
    expect(find.text('App 返回 · 56 × 44 dp · 非导航栏'), findsNothing);
    expect(tester.getRect(find.byType(MSXWebView)), webBounds);
    expect(find.byType(MSXWebViewAppBar), findsNothing);
    expect(find.byType(MSXWebViewLoadingIndicator), findsNothing);
    expect(tester.getSize(progressBar), Size(pageWidth, 2));
    expect(tester.getTopLeft(progressBar).dy, progressTop);
    expect(
        find.descendant(of: controls, matching: progressBar), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<FadeTransition>(fade).opacity.value,
        allOf(greaterThan(0), lessThan(1)));
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.widget<FadeTransition>(fade).opacity.value, 0);
    platform.controller.send('jc_h5', '{"type":"webClose"}');
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
  });

  testWidgets('文档完成后恢复网页历史返回，新文档忽略上一页的完成回调', (tester) async {
    await open(tester);
    platform.navigation.started(_url);
    platform.navigation.finished(_url);
    await tester.pump();
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);
    final webContext = tester.element(find.byType(_TestWebViewPage));
    expect(ModalRoute.of(webContext)?.isCurrent, isTrue);

    const next = '$_url&next=1';
    platform.navigation.started(next);
    platform.controller.visibleUrl = next;
    platform.navigation.finished(_url);
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsOneWidget);
    platform.navigation.finished(next);
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsNothing);
  });

  testWidgets('重定向后的实际当前文档完成时交接', (tester) async {
    await open(tester);
    platform.navigation.started(_url);
    const redirected = '$_url&redirected=1';
    platform.controller.visibleUrl = redirected;
    platform.navigation.finished(redirected);
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsNothing);
  });

  for (final statusCode in [404, 502]) {
    testWidgets('只有状态码的 $statusCode 在错误文档渲染完成后仍能退出', (tester) async {
      await open(tester);
      platform.navigation.started(_url);
      await tester.pump(const Duration(milliseconds: 400));
      final loadingCloseBounds = tester.getRect(find.byKey(_closeKey));
      platform.navigation.httpError(HttpResponseError(
        response: WebResourceResponse(uri: null, statusCode: statusCode),
      ));
      platform.navigation.finished(_url);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      final close = find.byKey(_closeKey).hitTestable();
      expect(close, findsOneWidget);
      expect(tester.getRect(close), loadingCloseBounds);
      expect(find.byKey(_progressKey), findsNothing);
      expect(find.byType(MSXWebViewLoadingIndicator), findsNothing);
      await tester.tap(close);
      await tester.pumpAndSettle();
      expect(find.byKey(_homeKey), findsOneWidget);
      expect(platform.controller.goBackCalls, 0);
    });
  }

  testWidgets('子资源 502 不影响成功交接，主文档 502 可返回和重试', (tester) async {
    await open(tester);
    void fail(String url) {
      platform.navigation.httpError(HttpResponseError(
        request: WebResourceRequest(uri: Uri.parse(url)),
        response: const WebResourceResponse(uri: null, statusCode: 502),
      ));
    }

    platform.navigation.started(_url);
    fail('https://fixture.example/stylesheet.css');
    platform.navigation.finished(_url);
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsNothing);

    platform.navigation.started(_url);
    await tester.pump();
    final loadingCloseBounds = tester.getRect(find.byKey(_closeKey));
    fail(_url);
    platform.navigation.finished(_url);
    await tester.pump();
    final close = find.byKey(_closeKey).hitTestable();
    expect(close, findsOneWidget);
    expect(tester.getRect(close), loadingCloseBounds);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    final webTopLeft = tester.getTopLeft(find.byType(MSXWebView));
    expect(tester.getRect(icon).shift(-webTopLeft),
        const Rect.fromLTWH(16, 10, 24, 24));
    expect(
        tester.widget<SvgPicture>(icon).bytesLoader,
        isA<SvgAssetLoader>().having((loader) => loader.assetName, 'assetName',
            MsximageAsset.assetSvgMsxIconsIconBack));
    final strings = Lt.of(tester.element(close));
    expect(find.text(strings.webview_load_fail), findsOneWidget);
    expect(find.byKey(_progressKey), findsNothing);

    await tester.tap(find.text(strings.auth_retry));
    await tester.pump();
    expect(platform.controller.requests, [Uri.parse(_url), Uri.parse(_url)]);
    platform.navigation.started(_url);
    platform.navigation.finished(_url);
    await tester.pumpAndSettle();
    expect(close, findsNothing);
    expect(find.text(strings.webview_load_fail), findsNothing);
  });

  testWidgets('保留 App 导航栏时，失败页只通过导航栏返回', (tester) async {
    const url = 'https://fixture.example/preipo?hidNav=false';
    const detail = 'https://fixture.example/preipo/detail?hidNav=false';
    await open(tester, url: url);

    platform.controller.visibleUrl = url;
    platform.navigation.started(url);
    platform.navigation.finished(url);
    await tester.pumpAndSettle();

    platform.controller.visibleUrl = detail;
    platform.controller.canNavigateBack = true;
    platform.navigation.started(detail);
    platform.navigation.error(const WebResourceError(
      errorCode: -1009,
      description: 'fixture',
      isForMainFrame: true,
      url: detail,
    ));
    await tester.pump();

    final failPage = find.byType(MSXWebViewFail);
    final back = find.byKey(const ValueKey('msx-app-bar-back')).hitTestable();
    expect(failPage, findsOneWidget);
    expect(back, findsOneWidget);
    expect(find.byKey(_closeKey), findsNothing);
    expect(
      find.descendant(of: failPage, matching: find.byType(IconButton)),
      findsNothing,
    );
    final strings = Lt.of(tester.element(failPage));
    expect(find.text(strings.auth_retry).hitTestable(), findsOneWidget);

    await tester.tap(back);
    await tester.pump();
    expect(platform.controller.goBackCalls, 1);
    expect(find.byType(MSXWebView), findsOneWidget);

    platform.controller.visibleUrl = url;
    platform.controller.canNavigateBack = false;
    platform.navigation.started(url);
    platform.navigation.finished(url);
    await tester.pumpAndSettle();
    expect(failPage, findsNothing);
    await tester.tap(back);
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 1);
  });

  testWidgets('新文档成功交接后忽略无 URL 的迟到 HTTP 错误', (tester) async {
    await open(tester);
    const serverError = HttpResponseError(
      response: WebResourceResponse(uri: null, statusCode: 502),
    );
    platform.navigation.started(_url);
    platform.navigation.httpError(serverError);
    platform.navigation.finished(_url);
    await tester.pump();
    final close = find.byKey(_closeKey).hitTestable();
    expect(close, findsOneWidget);

    const next = '$_url&next=1';
    platform.controller.visibleUrl = next;
    platform.navigation.started(next);
    platform.navigation.finished(next);
    await tester.pumpAndSettle();
    platform.navigation.httpError(serverError);
    await tester.pump();
    expect(close, findsNothing);
  });

  testWidgets('失败页面可以重试，重试和再次失败期间都能退出', (tester) async {
    await open(tester);
    void fail() {
      platform.navigation.error(const WebResourceError(
        errorCode: -1009,
        description: 'fixture',
        errorType: WebResourceErrorType.connect,
        isForMainFrame: true,
        url: _url,
      ));
    }

    platform.navigation.started(_url);
    fail();
    platform.navigation.error(const WebResourceError(
      errorCode: -1001,
      description: 'subresource timeout',
      errorType: WebResourceErrorType.timeout,
      isForMainFrame: false,
    ));
    platform.navigation.finished(_url);
    await tester.pump();
    expect(find.byType(MSXWebViewLoadingIndicator), findsNothing);
    expect(find.byKey(_closeKey), findsOneWidget);
    expect(find.byKey(_progressKey), findsNothing);

    final l10n = Lt.of(tester.element(find.byKey(_closeKey)));
    await tester.tap(find.text(l10n.auth_retry));
    await tester.pump();
    expect(platform.controller.requests, [Uri.parse(_url), Uri.parse(_url)]);
    platform.navigation.started(_url);
    await tester.pump();
    expect(find.byType(MSXWebViewLoadingIndicator), findsOneWidget);
    expect(find.byKey(_closeKey), findsOneWidget);

    fail();
    await tester.pump();
    await tester.tap(find.byKey(_closeKey));
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
  });

  testWidgets('会话清理失败时保留退出入口，并重试原目标地址', (tester) async {
    await open(tester);
    platform.navigation.started(_url);
    platform.navigation.finished(_url);
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsNothing);

    final controller = Get.find<MSXWebViewController>() as _TestController;
    const target = 'https://fixture.msx.tech/preipo?hidNav=true';
    final cleanup = Completer<void>();
    controller.sessionCleanup = cleanup.future;
    controller.loadUrl(target);
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsOneWidget);
    expect(platform.controller.requests, [Uri.parse(_url)]);

    cleanup.completeError(StateError('fixture cleanup failed'));
    await tester.pump();
    final l10n = Lt.of(tester.element(find.byKey(_closeKey)));
    expect(find.text(l10n.webview_load_fail), findsOneWidget);
    expect(find.byKey(_closeKey).hitTestable(), findsOneWidget);
    expect(find.byType(MSXWebViewLoadingIndicator), findsNothing);

    final retryCleanup = Completer<void>();
    controller.sessionCleanup = retryCleanup.future;
    await tester.tap(find.text(l10n.auth_retry));
    await tester.pump();
    expect(find.byKey(_closeKey).hitTestable(), findsOneWidget);
    expect(find.byType(MSXWebViewLoadingIndicator), findsOneWidget);
    expect(platform.controller.requests, [Uri.parse(_url)]);

    retryCleanup.complete();
    await tester.pump();
    expect(platform.controller.requests, [Uri.parse(_url), Uri.parse(target)]);
    platform.navigation.started(target);
    platform.navigation.finished(target);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(_closeKey).hitTestable(), findsNothing);
  });
}

class _TestWebViewPage extends MSXWebViewPage {
  const _TestWebViewPage(MSXInitRequest request) : super(initRequest: request);

  @override
  MSX_DappPageState createState() => _TestWebViewPageState();
}

class _TestWebViewPageState extends MSX_DappPageState {
  @override
  MSXWebViewController createController() =>
      _TestController(widget.initRequest.url, widget.initRequest.title);
}

class _TestController extends MSXWebViewController {
  _TestController([String url = _url, String? title])
      : super(
          title: title,
          sourceUrl: url,
          platformCreationParams:
              const PlatformWebViewControllerCreationParams(),
          pageLoadTracker: MSXWebLoadTracker(
            performance: MSXPagePerformance(
              enabled: () => false,
              traceFactory: (_) => throw StateError('采集已关闭'),
            ),
          ),
        );

  Future<void>? sessionCleanup;

  @override
  Future<void> waitForWebViewSessionCleanup() async {
    await sessionCleanup;
  }

  @override
  Future<void> initCookie(String? url) async {}
}

class _WebViewPlatform extends WebViewPlatform {
  late _Navigation navigation;
  late _PlatformController controller;
  final cookies = _CookieManager();

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
          PlatformWebViewCookieManagerCreationParams params) =>
      cookies;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) =>
      controller = _PlatformController(params);

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) =>
      navigation = _Navigation(params);

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) =>
      _PlatformWidget(params);
}

class _CookieManager extends PlatformWebViewCookieManager {
  _CookieManager()
      : super.implementation(
            const PlatformWebViewCookieManagerCreationParams());

  final values = <WebViewCookie>[];

  @override
  Future<void> setCookie(WebViewCookie cookie) async {
    values.add(cookie);
  }
}

class _PlatformWidget extends PlatformWebViewWidget {
  _PlatformWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _Navigation extends PlatformNavigationDelegate {
  _Navigation(super.params) : super.implementation();
  late PageEventCallback started;
  late PageEventCallback finished;
  late ProgressCallback progress;
  late WebResourceErrorCallback error;
  late HttpResponseErrorCallback httpError;

  @override
  Future<void> setOnPageStarted(PageEventCallback callback) async =>
      started = callback;
  @override
  Future<void> setOnPageFinished(PageEventCallback callback) async =>
      finished = callback;
  @override
  Future<void> setOnProgress(ProgressCallback callback) async =>
      progress = callback;
  @override
  Future<void> setOnWebResourceError(WebResourceErrorCallback callback) async =>
      error = callback;
  @override
  Future<void> setOnHttpError(HttpResponseErrorCallback callback) async =>
      httpError = callback;
  @override
  Future<void> setOnNavigationRequest(
      NavigationRequestCallback callback) async {}
}

class _PlatformController extends PlatformWebViewController {
  _PlatformController(super.params) : super.implementation();
  final requests = <Uri>[];
  final requestUserAgents = <String?>[];
  String? _userAgent;
  final _channels = <String, JavaScriptChannelParams>{};
  int goBackCalls = 0;
  bool canNavigateBack = true;
  Future<bool> Function()? lookupHistory;
  String visibleUrl = _url;
  Future<String?> Function() lookupTitle = () async => 'fixture';
  Future<String> Function(JavaScriptTextInputDialogRequest)? prompt;

  bool hasChannel(String channel) => _channels.containsKey(channel);

  void send(String channel, String message) {
    _channels[channel]!.onMessageReceived(JavaScriptMessage(message: message));
  }

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async =>
      _channels[params.name] = params;
  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    requests.add(params.uri);
    requestUserAgents.add(_userAgent);
  }

  @override
  Future<void> goBack() async => goBackCalls++;
  @override
  Future<bool> canGoBack() =>
      lookupHistory?.call() ?? Future.value(canNavigateBack);
  @override
  Future<String?> currentUrl() async => visibleUrl;
  @override
  Future<String?> getTitle() => lookupTitle();
  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async => 0;
  @override
  Future<void> runJavaScript(String javaScript) async {}
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setUserAgent(String? userAgent) async {
    _userAgent = userAgent;
  }

  @override
  Future<void> setVerticalScrollBarEnabled(bool enabled) async {}
  @override
  Future<void> setHorizontalScrollBarEnabled(bool enabled) async {}
  @override
  Future<void> setBackgroundColor(Color color) async {}
  @override
  Future<void> setPlatformNavigationDelegate(
      PlatformNavigationDelegate handler) async {}
  @override
  Future<void> setOnJavaScriptAlertDialog(
    Future<void> Function(JavaScriptAlertDialogRequest) callback,
  ) async {}
  @override
  Future<void> setOnJavaScriptConfirmDialog(
    Future<bool> Function(JavaScriptConfirmDialogRequest) callback,
  ) async {}
  @override
  Future<void> setOnJavaScriptTextInputDialog(
    Future<String> Function(JavaScriptTextInputDialogRequest) callback,
  ) async =>
      prompt = callback;
}
