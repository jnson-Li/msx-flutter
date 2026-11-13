import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';

void main() {
  group('resolveWebViewCookies', () {
    test('允许注入平台凭据时写入 token、主题和语言', () {
      expect(
        resolveWebViewCookies(
          injectPlatformCredential: true,
          lang: 'zh-CN',
          token: 'fake-token',
          theme: 'dark',
        ),
        {'token': 'fake-token', 'theme': 'dark', 'lang': 'zh-CN'},
      );
    });

    test('关闭平台凭据注入时不写 token，仍保留主题和语言', () {
      final cookies = resolveWebViewCookies(
        injectPlatformCredential: false,
        lang: 'zh-CN',
        token: 'fake-token',
        theme: 'light',
      );
      expect(cookies.containsKey('token'), isFalse);
      expect(cookies, {'theme': 'light', 'lang': 'zh-CN'});
    });

    test('未登录或无主题时只写语言，保持原有行为', () {
      expect(
        resolveWebViewCookies(injectPlatformCredential: true, lang: 'en'),
        {'lang': 'en'},
      );
    });
  });

  group('MSXInitRequest', () {
    test('默认注入平台凭据，兼容既有调用方', () {
      expect(
          MSXInitRequest('https://h5.x.com').injectPlatformCredential, isTrue);
    });

    test('第三方页面可显式关闭注入', () {
      final req = MSXInitRequest('https://x.xcard-global.com/agent-h5/',
          injectPlatformCredential: false);
      expect(req.injectPlatformCredential, isFalse);
    });
  });

  group('MSXWebViewBridge token 暴露', () {
    late BuildContext context;
    late MSXWebViewController controller;

    // 使用不创建原生 WebView 的控制器，隔离平台插件。
    setUp(() => controller = MSXWebViewController.withoutPlatformView());
    tearDown(() => controller.onClose());

    Future<void> pumpContext(WidgetTester tester) async {
      await tester.pumpWidget(Builder(builder: (ctx) {
        context = ctx;
        return const SizedBox();
      }));
    }

    testWidgets('默认注册 userToken 与 appToken', (tester) async {
      await pumpContext(tester);
      final bridge = MSXWebViewBridge(context: context, controller: controller);
      expect(bridge.functionMap.keys,
          containsAll(<String>['userToken', 'appToken', 'appLang']));
    });

    testWidgets('关闭注入时不注册 token 方法，其他能力保留', (tester) async {
      await pumpContext(tester);
      final bridge =
          MSXWebViewBridge(
          context: context,
          controller: controller,
          injectPlatformCredential: false);
      expect(bridge.functionMap.containsKey('userToken'), isFalse);
      expect(bridge.functionMap.containsKey('appToken'), isFalse);
      expect(bridge.functionMap.keys,
          containsAll(<String>['webClose', 'appLang', 'appTheme']));
    });

    testWidgets('关闭注入时直接调用 token 方法也返回空字符串', (tester) async {
      await pumpContext(tester);
      final bridge =
          MSXWebViewBridge(
          context: context,
          controller: controller,
          injectPlatformCredential: false);
      expect(bridge.userToken(null), isEmpty);
      expect(bridge.appToken(null), isEmpty);
    });
  });
}
