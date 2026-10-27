import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<String> printedLogs = <String>[];

  // Mock pigeon HostAppInfoApi 的原生方法通道，避免测试环境 MissingPluginException
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
            'dev.flutter.pigeon.msx.HostAppInfoApi.flutterRouteUpdated',
            (message) async =>
                const StandardMessageCodec().encodeMessage(<Object?>[true]));
  });

  tearDown(() {
    // 恢复测试绑定自身的 debugPrint 实现，避免破坏测试框架不变量
    debugPrint = TestWidgetsFlutterBinding.instance.debugPrintOverride;
    printedLogs.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMessageHandler(
            'dev.flutter.pigeon.msx.HostAppInfoApi.flutterRouteUpdated', null);
  });

  /// 构建一个使用 MSXMyNavigatorObs 的最小路由环境，
  /// 通过真实 push/pop 触发观察者回调，验证调试日志包含页面类名
  Future<GoRouter> pump(WidgetTester tester) async {
    // 捕获 debugPrint 日志，结束后恢复默认实现，避免破坏测试框架不变量
    debugPrint = (String? message, {int? wrapWidth}) {
      if (message != null) printedLogs.add(message);
    };
    final router = GoRouter(
      initialLocation: '/a',
      observers: [MSXMyNavigatorObs()],
      routes: [
        GoRoute(
          path: '/a',
          builder: (context, state) => const Scaffold(body: Text('PageA')),
        ),
        GoRoute(
          path: '/b',
          builder: (context, state) => const Scaffold(body: Text('PageB')),
        ),
      ],
    );
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router),
    );
    await tester.pumpAndSettle();
    router.push('/b');
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('push 日志应包含页面类名', (tester) async {
    await pump(tester);

    debugPrint = TestWidgetsFlutterBinding.instance.debugPrintOverride;

    expect(find.text('PageB'), findsOneWidget);
    // 日志格式为 [MSXRoute] push: 当前页 -> 目标页(页面类名)，验证已解析到页面类名
    final pushLogs = printedLogs.where((l) => l.contains('[MSXRoute] push'));
    expect(pushLogs.any((l) => l.contains('/b(Scaffold)')), isTrue);
  });

  testWidgets('pop 日志应包含回到页面的类名', (tester) async {
    final router = await pump(tester);

    router.pop();
    await tester.pumpAndSettle();
    debugPrint = TestWidgetsFlutterBinding.instance.debugPrintOverride;

    expect(find.text('PageA'), findsOneWidget);
    // pop 日志应包含被 pop 页面与回到页面的类名
    final popLogs = printedLogs.where((l) => l.contains('[MSXRoute] pop'));
    expect(popLogs.any((l) => l.contains('pop: /b(Scaffold) -> /a(Scaffold)')),
        isTrue);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/a');
  });
}
