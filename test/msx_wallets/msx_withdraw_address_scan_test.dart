import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_widget/msx_withdraw_address_scan_button.dart';

void main() {
  Future<GoRouter> openScanner(
    WidgetTester tester,
    List<String> submittedAddresses, {
    ValueNotifier<bool>? showEntry,
  }) async {
    final entryVisible = showEntry ?? ValueNotifier(true);
    if (showEntry == null) addTearDown(entryVisible.dispose);
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => Scaffold(
            body: ValueListenableBuilder<bool>(
              valueListenable: entryVisible,
              builder: (_, show, __) => show
                  ? MSXWithdrawAddressScanButton(
                      onAddress: (address) async =>
                          submittedAddresses.add(address),
                    )
                  : const Text('exited'),
            ),
          ),
        ),
        GoRoute(
          path: MSXRouterManifest.scanQrPage,
          builder: (_, __) => const Scaffold(body: Text('scanner')),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(routerConfig: router),
      ),
    );
    await tester.tap(find.byType(MSXWithdrawAddressScanButton));
    await tester.pumpAndSettle();
    expect(find.text('scanner'), findsOneWidget);
    return router;
  }

  final ignoredResults = <String, Object? Function(WidgetTester)>{
    '返回取消': (_) => null,
    '关闭按钮返回非文本结果': (tester) => tester.element(find.text('scanner')),
    '空白二维码': (_) => '   ',
  };
  for (final entry in ignoredResults.entries) {
    testWidgets('${entry.key}不回填地址或触发匹配', (tester) async {
      final submitted = <String>[];
      final router = await openScanner(tester, submitted);
      router.pop<Object>(entry.value(tester));
      await tester.pumpAndSettle();

      expect(submitted, isEmpty);
      expect(find.byType(MSXWithdrawAddressScanButton), findsOneWidget);
    });
  }

  testWidgets('扫码文本原样交给提币地址校验', (tester) async {
    final submitted = <String>[];
    final router = await openScanner(tester, submitted);
    router.pop('address-test-fixture');
    await tester.pumpAndSettle();

    expect(submitted, ['address-test-fixture']);
  });

  testWidgets('提币入口销毁后，扫码迟到结果不触发匹配', (tester) async {
    final submitted = <String>[];
    final showEntry = ValueNotifier(true);
    addTearDown(showEntry.dispose);
    final router = await openScanner(tester, submitted, showEntry: showEntry);
    showEntry.value = false;
    await tester.pump();
    router.pop('late-address');
    await tester.pumpAndSettle();

    expect(find.text('exited'), findsOneWidget);
    expect(find.byType(MSXWithdrawAddressScanButton), findsNothing);
    expect(submitted, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
