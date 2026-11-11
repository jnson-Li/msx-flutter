import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_pay/msx_card/msx_cexcard_routers.dart';

void main() {
  test('旧 JuCard 不再注册依赖 JuPay 余额的充值路由', () {
    expect(
      MSXCardRouters.routersList.map((route) => route.path),
      isNot(contains('/jucard/recharge')),
    );
  });

  testWidgets('旧卡入口使用独立卡片路由', (tester) async {
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (context, _) => Scaffold(
          body: Column(children: [
            TextButton(
              onPressed: () => MSXCardRouters.startMSXCardMainPage(context),
              child: const Text('card main'),
            ),
            TextButton(
              onPressed: () => MSXCardRouters.startMSXCardLanding(context),
              child: const Text('card landing'),
            ),
          ]),
        ),
      ),
      GoRoute(
        path: '/jucard/main',
        builder: (_, __) => const Scaffold(body: Text('main')),
      ),
      GoRoute(
        path: '/jucard/landing',
        builder: (_, __) => const Scaffold(body: Text('landing')),
      ),
      GoRoute(
        path: '/ju_pay_home',
        builder: (_, __) => const Scaffold(body: Text('JuPay')),
      ),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    for (final page in ['main', 'landing']) {
      await tester.tap(find.text('card $page'));
      await tester.pumpAndSettle();
      expect(find.text(page), findsOneWidget);
      router.pop();
      await tester.pumpAndSettle();
    }
  });
}
