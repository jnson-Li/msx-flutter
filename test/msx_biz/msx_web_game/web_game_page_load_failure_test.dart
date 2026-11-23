import 'package:flutter/material.dart';
import 'package:flutter_inappwebview/flutter_inappwebview.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_models.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_oauth_controller.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_oauth_overlay.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_page.dart';

import 'web_game_test_support.dart';

const _home = Key('web-game-fixture-home');

void main() {
  late _FixtureWebViewPlatform platform;
  late GoRouter router;

  Future<void> open(WidgetTester tester,
      {bool configurationFails = false}) async {
    await Lokalise.initMock();
    final previous = InAppWebViewPlatform.instance;
    platform = _FixtureWebViewPlatform();
    InAppWebViewPlatform.instance = platform;
    addTearDown(() {
      if (previous != null) InAppWebViewPlatform.instance = previous;
    });
    final repository = StubOpenPlatformRepository()
      ..onFetchAppDetail = (_) async {
        if (configurationFails) {
          throw const MSXOpenPlatformError(0, 'offline fixture');
        }
        return sampleAppInfo();
      };
    router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const SizedBox(key: _home)),
      GoRoute(
        path: '/quant',
        builder: (_, __) => MSXWebGamePage(
          appId: 'quant-fixture',
          uri: 'https://example.test/quant',
          repository: repository,
        ),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(
      routerConfig: router,
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
    ));
    await tester.pumpAndSettle();
    router.push<void>('/quant');
    // 保留真实路由和首屏 loading，推进转场而不等待循环动画停止。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> verifyExit(WidgetTester tester, Rect initialBounds) async {
    final close = find.byIcon(Icons.close).hitTestable();
    expect(close, findsOneWidget);
    expect(tester.getRect(close), initialBounds);
    await tester.tap(close);
    await tester.pumpAndSettle();
    expect(find.byKey(_home), findsOneWidget);
  }

  testWidgets('主文档 502 显示重试并保留原生关闭，子资源 502 忽略', (tester) async {
    await open(tester);
    final strings = Lt.of(tester.element(find.byType(MSXWebGamePage)));
    final initialBounds = tester.getRect(find.byIcon(Icons.close));
    final view = platform.views.single;
    view.start();
    view.resourceError(WebResourceErrorType.CANCELLED);
    view.httpError(502, mainFrame: false);
    await tester.pump();
    expect(find.text(strings.reload_again), findsNothing);
    expect(find.byType(MSXWebGameLoadingView), findsOneWidget);

    view.httpError(502);
    view.stop();
    await tester.pump();
    expect(find.byType(MSXWebGameLoadingView), findsNothing);
    expect(find.text(strings.reload_again), findsOneWidget);
    await tester.tap(find.text(strings.reload_again));
    await tester.pump();
    await tester.pump();
    expect(platform.views, hasLength(2));
    view.httpError(502);
    await tester.pump();
    expect(find.text(strings.reload_again), findsNothing);

    final retry = platform.views.last;
    retry.start();
    retry.httpError(502);
    retry.stop();
    await tester.pump();
    await verifyExit(tester, initialBounds);
  });

  testWidgets('授权弹窗显示时主文档加载失败，恢复 App 关闭入口', (tester) async {
    await open(tester);
    final close = find.byIcon(Icons.close);
    final initialBounds = tester.getRect(close);
    final overlay = tester.widget<MSXWebGameOAuthOverlay>(
      find.byType(MSXWebGameOAuthOverlay),
    );
    overlay.controller.modal.value = const MSXOAuthModalState(visible: true);
    await tester.pump();
    expect(close.hitTestable(), findsNothing);

    final view = platform.views.single;
    view.start();
    view.httpError(404);
    await tester.pump();
    expect(find.byType(MSXWebGameOAuthOverlay), findsNothing);
    await verifyExit(tester, initialBounds);
  });

  for (final error in [
    WebResourceErrorType.NOT_CONNECTED_TO_INTERNET,
    WebResourceErrorType.TIMEOUT
  ]) {
    testWidgets('主文档网络错误 $error 结束加载且仍可关闭', (tester) async {
      await open(tester);
      final initialBounds = tester.getRect(find.byIcon(Icons.close));
      final view = platform.views.single;
      final strings = Lt.of(tester.element(find.byType(MSXWebGamePage)));
      view.start();
      view.resourceError(error);
      await tester.pump();
      expect(find.byType(MSXWebGameLoadingView), findsNothing);
      expect(find.text(strings.reload_again), findsOneWidget);
      await verifyExit(tester, initialBounds);
    });
  }

  testWidgets('应用配置请求失败仍有 App 关闭入口', (tester) async {
    await open(tester, configurationFails: true);
    final strings = Lt.of(tester.element(find.byType(MSXWebGamePage)));
    expect(find.text(strings.web_game_load_app_failed), findsOneWidget);
    expect(platform.views, isEmpty);
    await verifyExit(tester, tester.getRect(find.byIcon(Icons.close)));
  });
}

// 在插件平台接口模拟主框架回调，页面的布局、状态与导航均走真实实现。
class _FixtureWebViewPlatform extends InAppWebViewPlatform {
  final views = <_FixtureWebView>[];

  @override
  PlatformInAppWebViewWidget createPlatformInAppWebViewWidget(
    PlatformInAppWebViewWidgetCreationParams params,
  ) =>
      _FixtureWebView(params, onMounted: views.add);
}

class _FixtureWebView extends PlatformInAppWebViewWidget {
  _FixtureWebView(super.params, {required this.onMounted})
      : super.implementation();

  final void Function(_FixtureWebView) onMounted;
  final _platformController = _FixtureController();

  /// 与真实插件一致：回调用的控制器与 `onWebViewCreated` 交付的是两个不同的包装对象，
  /// 但共用同一个底层平台控制器。
  late final controller = controllerFromPlatform<InAppWebViewController>(
    _platformController,
  );
  WebUri get _url => params.initialUrlRequest!.url!;

  void start() => params.onLoadStart!(controller, _url);
  void stop() => params.onLoadStop!(controller, _url);

  void httpError(int code, {bool mainFrame = true}) =>
      params.onReceivedHttpError!(
        controller,
        WebResourceRequest(
          url: mainFrame ? _url : WebUri('https://example.test/frame.css'),
          isForMainFrame: mainFrame,
        ),
        WebResourceResponse(statusCode: code),
      );

  void resourceError(WebResourceErrorType type) => params.onReceivedError!(
        controller,
        WebResourceRequest(url: _url, isForMainFrame: true),
        WebResourceError(description: 'fixture', type: type),
      );

  @override
  Widget build(BuildContext context) => _FixturePlatformView(onCreated: () {
        onMounted(this);
        // 真实插件每次创建视图都会重新包装一个控制器交给 onWebViewCreated。
        params.onWebViewCreated!(
          controllerFromPlatform<InAppWebViewController>(_platformController),
        );
      });

  @override
  T controllerFromPlatform<T>(PlatformInAppWebViewController controller) {
    return InAppWebViewController.fromPlatform(platform: controller) as T;
  }

  @override
  void dispose() {}
}

class _FixturePlatformView extends StatefulWidget {
  const _FixturePlatformView({required this.onCreated});

  final VoidCallback onCreated;

  @override
  State<_FixturePlatformView> createState() => _FixturePlatformViewState();
}

class _FixturePlatformViewState extends State<_FixturePlatformView> {
  @override
  void initState() {
    super.initState();
    widget.onCreated();
  }

  @override
  Widget build(BuildContext context) => const SizedBox.expand();
}

class _FixtureController extends PlatformInAppWebViewController {
  _FixtureController()
      : super.implementation(
            const PlatformInAppWebViewControllerCreationParams(id: 1));

  @override
  void addJavaScriptHandler({
    required String handlerName,
    required JavaScriptHandlerCallback callback,
  }) {}
}
