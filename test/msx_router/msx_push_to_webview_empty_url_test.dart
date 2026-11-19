import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // URL 处理会读取线路单例，隔离其原生网络监听，避免测试触发线路请求。
  setUpAll(() {
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity'),
      (_) async => ['none'],
    );
    messenger.setMockMethodCallHandler(
      const MethodChannel('dev.fluttercommunity.plus/connectivity_status'),
      (_) async => null,
    );
  });

  MSXInitRequest? capturedRequest;

  Future<GoRouter> pumpRouter(WidgetTester tester) async {
    capturedRequest = null;
    final previousKey = Global.navigatorKey;
    Global.navigatorKey = GlobalKey<NavigatorState>();
    addTearDown(() => Global.navigatorKey = previousKey);

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home')),
        ),
        GoRoute(
          path: MSXRouterManifest.webViewPage,
          builder: (_, state) {
            capturedRequest = state.extra as MSXInitRequest?;
            return const Scaffold(body: Text('webview'));
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('null url 不打开 WebView', (tester) async {
    final router = await pumpRouter(tester);

    pushToWebView(url: null);
    await tester.pumpAndSettle();

    expect(find.text('webview'), findsNothing);
    expect(router.location, '/');
    expect(capturedRequest, isNull);
  });

  testWidgets('空字符串 url 不打开 WebView', (tester) async {
    final router = await pumpRouter(tester);

    pushToWebView(url: '');
    await tester.pumpAndSettle();

    expect(find.text('webview'), findsNothing);
    expect(router.location, '/');
    expect(capturedRequest, isNull);
  });

  testWidgets('纯空白 url 不打开 WebView', (tester) async {
    final router = await pumpRouter(tester);

    pushToWebView(url: ' \t\r\n\u3000');
    await tester.pumpAndSettle();

    expect(find.text('webview'), findsNothing);
    expect(router.location, '/');
    expect(capturedRequest, isNull);
  });

  testWidgets('合法 url 仍打开 WebView 并透传参数', (tester) async {
    final router = await pumpRouter(tester);

    pushToWebView(
        url: '  https://example.com/page  ',
        title: '标题',
        injectPlatformCredential: false);
    await tester.pumpAndSettle();

    expect(find.text('webview'), findsOneWidget);
    expect(router.location, MSXRouterManifest.webViewPage);
    expect(capturedRequest?.url, 'https://example.com/page');
    expect(capturedRequest?.title, '标题');
    expect(capturedRequest?.injectPlatformCredential, isFalse);
  });
}
