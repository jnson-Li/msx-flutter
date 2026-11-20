// 测试在 WebView 平台接口边界隔离原生视图与网络。
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_quota/msx_quota_celebrity.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';

const _url = 'https://fixture.example/zh-CN/$msxQuotaCelebrityListH5Path';
const _homeKey = Key('fixture-home');
const _closeKey = Key('msx-webview-native-close');
const _progressKey = Key('msx-webview-progress-bar');

void main() {
  late _WebViewPlatform platform;
  late GoRouter router;

  setUp(Lokalise.initMock);

  Future<void> open(
    WidgetTester tester, {
    String url = _url,
    bool dark = false,
  }) async {
    final previous = WebViewPlatform.instance;
    platform = _WebViewPlatform();
    WebViewPlatform.instance = platform;
    addTearDown(() {
      if (previous != null) WebViewPlatform.instance = previous;
    });
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    router = GoRouter(
      observers: [observer],
      routes: [
        GoRoute(path: '/', builder: (_, __) => const SizedBox(key: _homeKey)),
        GoRoute(path: '/web', builder: (_, __) => _TestWebViewPage(url)),
      ],
    );
    addTearDown(router.dispose);
    final theme = dark ? MSXJCThemeData.dark : MSXJCThemeData.light;
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp.router(
        theme: theme.copyWith(platform: TargetPlatform.android),
        locale: const Locale('en'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        routerConfig: router,
      ),
    ));
    await tester.pumpAndSettle();
    router.push('/web');
    // 页面有循环加载动画，推进路由转场而不等待动画停止。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(platform.controller.requests, [Uri.parse(url)]);
  }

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
    expect(closeBounds.left, closeTo(10, 0.01));
    expect(closeBounds.top, closeTo(safeTop + 1.5, 0.01));
    expect(closeBounds.size, const Size(44, 44));
    final overlayLabel = find.text('App 返回 · 44 × 44 dp · 非导航栏');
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
    expect(MSXDevToolConfig.showWebViewAreaListenable.value, isTrue);
    expect(sizeLabel, findsOneWidget);
    expect(overlayLabel, findsOneWidget);
    expect(overlayLabel.hitTestable(), findsNothing);
    expect(tester.getTopLeft(overlayLabel).dx, greaterThan(closeBounds.right));
    expect(webBounds.contains(closeBounds.center), isTrue);
    expect(webBounds.contains(tester.getCenter(overlayLabel)), isTrue);
    expect(tester.getRect(find.byType(MSXWebView)), webBounds);
    expect(tester.getRect(find.byKey(_closeKey)), closeBounds);
    expect(tester.widget<ColoredBox>(loadingBackground.first).color,
        const Color(0xFFE2F7F4));
    expect(tester.getTopLeft(progressBar).dy, closeTo(safeTop + 44, 0.01));
    final closeIcon = find.descendant(
      of: find.byKey(_closeKey),
      matching: find.byType(SvgPicture),
    );
    final iconBounds = tester.getRect(closeIcon).shift(-webBounds.topLeft);
    expect(iconBounds.left, closeTo(22, 0.01));
    expect(iconBounds.top, closeTo(13.5, 0.01));
    expect(tester.getSize(closeIcon), const Size(20, 20));
    MSXDevToolConfig.setShowWebViewArea(false);
    await tester.pump();
    expect(overlayLabel, findsNothing);
    expect(sizeLabel, findsNothing);
    expect(platform.controller.requests, [Uri.parse(_url)]);
    await tester.tap(find.byKey(_closeKey));
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
    expect(platform.controller.goBackCalls, 0);
    expect(Get.isRegistered<MSXWebViewController>(), isFalse);
  });

  testWidgets('名人持仓详情的 App 箭头与 QA 网页坐标对齐', (tester) async {
    final url = 'https://fixture.example/zh-CN/${msxQuotaCelebrityDetailH5Path(1)}';
    await open(tester, url: url);
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    expect(tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(Color(0xFF0D0E0F), BlendMode.srcATop));
    final webTopLeft = tester.getTopLeft(find.byType(MSXWebView));
    expect(tester.getRect(icon).shift(-webTopLeft),
        const Rect.fromLTWH(22, 13.5, 20, 20));
    expect(tester.getRect(close).shift(-webTopLeft),
        const Rect.fromLTWH(10, 1.5, 44, 44));
    await tester.tapAt(tester.getTopLeft(close) + const Offset(2, 2));
    await tester.pumpAndSettle();
    expect(find.byKey(_homeKey), findsOneWidget);
  });

  testWidgets('深色 App 主题下，名人持仓详情的原生箭头使用浅色', (tester) async {
    final url = 'https://fixture.example/zh-CN/${msxQuotaCelebrityDetailH5Path(1)}';
    await open(tester, url: url, dark: true);
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    expect(tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(Color(0xFFF2F4F6), BlendMode.srcATop));
    await tester.tap(close);
    await tester.pumpAndSettle();
  });

  testWidgets('浅色 App 主题下，强制深色 H5 的原生箭头使用浅色', (tester) async {
    await open(tester, url: 'https://fixture.example/benefit-center?hidNav=true');
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    expect(tester.widget<SvgPicture>(icon).colorFilter,
        const ColorFilter.mode(Color(0xFFF2F4F6), BlendMode.srcATop));
    await tester.tap(close);
    await tester.pumpAndSettle();
  });

  testWidgets('其他隐藏导航网页保留原有 App 返回按钮布局', (tester) async {
    await open(tester, url: 'https://fixture.example/preipo?hidNav=true');
    final close = find.byKey(_closeKey);
    final icon = find.descendant(of: close, matching: find.byType(SvgPicture));
    final webTopLeft = tester.getTopLeft(find.byType(MSXWebView));
    expect(tester.getRect(close).shift(-webTopLeft),
        const Rect.fromLTWH(3, 0, 44, 44));
    expect(
        (tester.widget<SvgPicture>(icon).bytesLoader as SvgAssetLoader).assetName,
        MsximageAsset.assetSvgMsxIconsIconBack);
    await tester.tap(close);
    await tester.pumpAndSettle();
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
    expect(find.text('App 返回 · 44 × 44 dp · 非导航栏'), findsNothing);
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
  _TestWebViewPage(String url) : super(initRequest: MSXInitRequest(url));

  @override
  MSX_DappPageState createState() => _TestWebViewPageState();
}

class _TestWebViewPageState extends MSX_DappPageState {
  @override
  MSXWebViewController createController() =>
      _TestController(widget.initRequest.url);
}

class _TestController extends MSXWebViewController {
  _TestController([String url = _url])
      : super(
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
  final _channels = <String, JavaScriptChannelParams>{};
  int goBackCalls = 0;
  String visibleUrl = _url;

  bool hasChannel(String channel) => _channels.containsKey(channel);

  void send(String channel, String message) {
    _channels[channel]!.onMessageReceived(JavaScriptMessage(message: message));
  }

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async =>
      _channels[params.name] = params;
  @override
  Future<void> loadRequest(LoadRequestParams params) async =>
      requests.add(params.uri);
  @override
  Future<void> goBack() async => goBackCalls++;
  @override
  Future<bool> canGoBack() async => true;
  @override
  Future<String?> currentUrl() async => visibleUrl;
  @override
  Future<String?> getTitle() async => 'fixture';
  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async => 0;
  @override
  Future<void> runJavaScript(String javaScript) async {}
  @override
  Future<void> setJavaScriptMode(JavaScriptMode mode) async {}
  @override
  Future<void> setUserAgent(String? userAgent) async {}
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
  ) async {}
}
