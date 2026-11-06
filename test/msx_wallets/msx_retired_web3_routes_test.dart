import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_main/msx_index.dart';
import 'package:msx/msx_router/msx_retired_web3_routes.dart';

void main() {
  // 使用真实的退役路由；旧链接即使没有钱包、私钥或 extra，也只能回到首页。
  // 目标首页以标记替代，避免触发登录、资产网络请求和原生存储初始化。
  final walletRoutes =
      MSXWeb3WalletsRouters.routersList.whereType<GoRoute>().toList();
  final vaultRoutes = MSXWalletMainRouters.mainRouters
      .whereType<GoRoute>()
      .where((route) => route.path.startsWith('/wallet/spot/safety_wallet/'))
      .toList();

  for (final group
      in {'Web3 钱包': walletRoutes, '安全钱包和金库': vaultRoutes}.entries) {
    testWidgets('${group.key}旧入口全部退役，不需要原钱包状态', (tester) async {
      expect(group.value, isNotEmpty);
      expect(group.value.every((route) => route.redirect != null), isTrue);
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (_, __) => const Scaffold(body: Text('exchange-home'))),
        ...group.value,
      ]);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      for (final route in group.value) {
        for (final query in ['', '?walletId=old&chainId=1']) {
          router.go('${route.path}$query');
          await tester.pumpAndSettle();
          expect(find.text('exchange-home'), findsOneWidget,
              reason: route.path);
          expect(tester.takeException(), isNull, reason: route.path);
        }
      }
      await tester.pumpWidget(const SizedBox());
      router.dispose();
    });
  }
}
