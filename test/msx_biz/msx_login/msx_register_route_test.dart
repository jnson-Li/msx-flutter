import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_login_fa_model.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('更换邮箱保留前置路由历史，从注册第一步可正常返回上级页面', (tester) async {
    BuildContext? vCodeContext;

    final router = GoRouter(
      initialLocation: '/home',
      routes: [
        GoRoute(
          path: '/home',
          builder: (context, state) => const Scaffold(body: Text('HomePage')),
        ),
        GoRoute(
          path: MSXLoginRouters.registerPage,
          builder: (context, state) =>
              const Scaffold(body: Text('RegisterPage')),
        ),
        GoRoute(
          path: MSXLoginRouters.registerInputVCodePage,
          builder: (context, state) {
            vCodeContext = context;
            return const Scaffold(body: Text('RegisterVCodePage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('HomePage'), findsOneWidget);

    // 1. 从首页进入注册页面
    router.push(MSXLoginRouters.registerPage);
    await tester.pumpAndSettle();
    expect(find.text('RegisterPage'), findsOneWidget);

    // 2. 从注册页面输入邮箱后进入验证码填写页
    router.push(MSXLoginRouters.registerInputVCodePage);
    await tester.pumpAndSettle();
    expect(find.text('RegisterVCodePage'), findsOneWidget);

    // 模拟设置了 2FA 登录上下文
    MSXLoginFaModel().setLoginFaModel(mLoginUser: 'test@example.com');
    expect(MSXLoginFaModel().loginUser, 'test@example.com');

    // 3. 在验证码页面点击“更换邮箱”
    expect(vCodeContext, isNotNull);
    MSXLoginRouters.restartEmailRegistration(vCodeContext!);
    await tester.pumpAndSettle();

    // 验证：成功退回注册第一步，且上下文缓存被清空
    expect(find.text('RegisterPage'), findsOneWidget);
    expect(MSXLoginFaModel().loginUser, isNull);

    // 关键验证：底层历史路由栈（HomePage）未被销毁，可以正常 Pop
    expect(router.canPop(), isTrue);

    // 4. 点击注册第一步的左上角返回
    router.pop();
    await tester.pumpAndSettle();

    // 验证：成功返回到最初的 HomePage
    expect(find.text('HomePage'), findsOneWidget);
  });

  testWidgets('当栈中无注册页面时，restartEmailRegistration 安全降级替换', (tester) async {
    BuildContext? vCodeContext;

    final router = GoRouter(
      initialLocation: MSXLoginRouters.registerInputVCodePage,
      routes: [
        GoRoute(
          path: MSXLoginRouters.registerPage,
          builder: (context, state) =>
              const Scaffold(body: Text('RegisterPage')),
        ),
        GoRoute(
          path: MSXLoginRouters.registerInputVCodePage,
          builder: (context, state) {
            vCodeContext = context;
            return const Scaffold(body: Text('RegisterVCodePage'));
          },
        ),
      ],
    );

    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(find.text('RegisterVCodePage'), findsOneWidget);

    MSXLoginFaModel().setLoginFaModel(mLoginUser: 'standalone@example.com');
    expect(vCodeContext, isNotNull);

    MSXLoginRouters.restartEmailRegistration(vCodeContext!);
    await tester.pumpAndSettle();

    expect(find.text('RegisterPage'), findsOneWidget);
    expect(MSXLoginFaModel().loginUser, isNull);
  });
}
