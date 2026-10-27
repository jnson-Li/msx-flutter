import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';

void main() {
  // 登录和注册入口无需构建参数即可进入，防止临时限制再次阻断导航。
  for (final entry in <void Function(BuildContext)>[
    MSXLoginRouters.startLoginPage,
    MSXLoginRouters.startReplaceLoginPage,
    MSXLoginRouters.startRegisterPage,
    MSXLoginRouters.startReplaceRegisterPage,
  ]) {
    testWidgets('登录注册入口默认开放：${entry.toString()}', (tester) async {
      late BuildContext pageContext;
      MSXLoginRouters.hasInLoginPage = false;
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, state) {
              pageContext = context;
              return const Scaffold(body: Text('home'));
            }),
        GoRoute(
            path: MSXLoginRouters.loginPage,
            builder: (context, state) => const Scaffold(body: Text('auth'))),
        GoRoute(
            path: MSXLoginRouters.registerPage,
            builder: (context, state) => const Scaffold(body: Text('auth'))),
      ]);
      addTearDown(router.dispose);
      addTearDown(() => MSXLoginRouters.hasInLoginPage = false);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.pumpAndSettle();
      entry(pageContext);
      await tester.pumpAndSettle();
      expect(find.text('auth'), findsOneWidget);
      expect(find.text('home'), findsNothing);
    });
  }
}
