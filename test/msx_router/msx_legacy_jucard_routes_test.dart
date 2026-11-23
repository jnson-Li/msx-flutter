import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';

Iterable<String> _paths(List<RouteBase> routes, [String parent = '']) sync* {
  for (final route in routes) {
    final path = route is GoRoute
        ? (route.path.startsWith('/') ? route.path : '$parent/${route.path}')
        : parent;
    if (route is GoRoute) yield path;
    yield* _paths(route.routes, path == '/' ? '' : path);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('App 路由表移除旧 JuCard，保留新版 XCard 和国际汇款入口', () {
    final paths = _paths(routers.routeConfiguration.routes).toSet();
    expect(
      paths.where(
          (path) => path == '/jucard' || path.startsWith('/jucard/')),
      isEmpty,
    );
    expect(
      paths,
      containsAll([
        MSXRouterManifest.xcardApplyCardPath,
        MSXRouterManifest.xcardBindCardPath,
        MSXRouterManifest.globalTransferPath,
      ]),
    );
  });

  test('退役的旧卡充值和授权深链不重定向到首页', () {
    for (final path in [
      '/jucard/recharge?cardId=1',
      'msxpro://app.com/jucard/authorization?cardId=1&actionNo=2',
    ]) {
      expect(MSXRedirectRouteHandler.handleInitialRoute(path), isNull,
          reason: path);
    }
  });
}
