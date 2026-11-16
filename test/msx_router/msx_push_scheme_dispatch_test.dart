import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';

void main() {
  test('Android 推送白名单与 Flutter 接受的内部 scheme 一致', () {
    final source = File(
      'android/app/src/main/java/com/app/cv/PushReceiver.kt',
    ).readAsStringSync();
    final declaration =
        RegExp(r'val INTERNAL_SCHEMES = setOf\(([^)]*)\)').firstMatch(source);
    expect(declaration, isNotNull);
    final schemes = RegExp(r'"([^"]+)"')
        .allMatches(declaration!.group(1)!)
        .map((match) => match.group(1)!)
        .toSet();
    expect(schemes, MSXRouteScheme.acceptedSchemes);
    expect(source, contains('requested.scheme in INTERNAL_SCHEMES'));
    expect(source, contains('requested.host == "app.com"'));
    expect(source, contains('Uri.parse("msxpro://app.com/notifications")'));
  });

  // 使用轻量 GoRouter 挂载真实推送分发入口；不会访问网络或初始化原生 SDK。
  // 未登录超级合伙人页需要跳转统一登录页，并携带原目标及查询参数，不能打开 WebView。
  for (final scheme in MSXRouteScheme.acceptedSchemes) {
    testWidgets('$scheme 推送进入统一鉴权路由并保留参数', (tester) async {
      final router = GoRouter(
        navigatorKey: Global.navigatorKey,
        routes: [
          GoRoute(path: '/', builder: (_, __) => const SizedBox()),
          GoRoute(
            path: '/account/login',
            builder: (_, state) => Text(state.location),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();

      final handled = await MSXUriRouterBridge.handlePushLink(
        '$scheme://app.com/super-partner?source=push',
      );
      await tester.pumpAndSettle();

      expect(handled, isTrue);
      final login = find.byType(Text);
      expect(login, findsOneWidget);
      final uri = Uri.parse(tester.widget<Text>(login).data!);
      expect(uri.path, '/account/login');
      expect(uri.queryParameters['redirect'], '/super-partner');
      expect(uri.queryParameters['source'], 'push');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
