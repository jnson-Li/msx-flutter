import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';

void main() {
  testWidgets('旧 Launchpad 深链接不跳转和打开分享海报', (tester) async {
    late BuildContext sourceContext;
    final router = GoRouter(
      initialLocation: '/',
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) {
            sourceContext = context;
            return const Scaffold(body: Text('Current page'));
          },
        ),
        for (final path in [
          '/jc-launchpad',
          '/launchpad_detail',
          '/launchpad_history',
          '/launchpad_record',
        ])
          GoRoute(
            path: path,
            builder: (context, state) =>
                const Scaffold(body: Text('Retired Launchpad')),
          ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();

    for (final path in [
      '/jc-launchpad',
      '/launchpad_detail?id=123',
      '/launchpad_history',
      '/launchpad_record',
    ]) {
      MSXNativeRouteHandler.handleNativeUri(
          sourceContext, 'msxpro://app.com$path');
      await tester.pumpAndSettle();
      expect(find.text('Current page'), findsOneWidget);
      expect(find.text('Retired Launchpad'), findsNothing);
      expect(router.canPop(), isFalse);
    }
  });
}
