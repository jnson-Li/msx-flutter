import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_router/msx_redirect_route_handler.dart';

Iterable<String> _paths(List<RouteBase> routes) sync* {
  for (final route in routes) {
    if (route is GoRoute) yield route.path.toLowerCase();
    yield* _paths(route.routes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('App 路由表不再注册独立 Web3 钱包或安全钱包金库的入口', () {
    final paths = _paths(routers.routeConfiguration.routes);
    expect(
      paths.where((path) =>
          path.startsWith('/web3wallet') ||
          path.startsWith('/web3/') ||
          path.startsWith('/wallet/spot/safety_wallet/')),
      isEmpty,
    );
    expect(paths, contains('/wallet/spot/bill'));
  });

  test('退役钱包地址不触发首页重定向，有无旧查询参数都一致', () {
    for (final path in [
      '/web3WalletEntry/home',
      '/web3/send-crypto',
      '/wallet/spot/safety_wallet/home/asset',
      '/wallet/spot/safety_wallet/withdraw',
    ]) {
      for (final query in ['', '?walletId=old&chainId=1']) {
        final location = '$path$query';
        expect(MSXRedirectRouteHandler.handleInitialRoute(location), isNull,
            reason: location);
      }
    }
  });
}
