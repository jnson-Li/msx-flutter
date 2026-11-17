import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_wallets/msx_wallets_save_address_qr.dart';
import 'package:msx/msx_wallets/msx_index.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _RouteObserver extends NavigatorObserver {
  final routes = <Route<dynamic>>[];

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    routes.add(route);
    super.didPush(route, previousRoute);
  }
}

void main() {
  setUp(() async => Lokalise.initMock());
  const address = '0x0000000000000000000000000000000000000123';

  // 保留真实弹窗的打开与关闭时序，本地数据隔离充值网络和原生分享插件。
  Future<_RouteObserver> openSheet(WidgetTester tester,
      {String coin = 'USDT',
      Locale locale = const Locale('en'),
      String memo = '',
      Size size = const Size(390, 844),
      bool dark = false}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final observer = _RouteObserver();
    await tester.pumpWidget(MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [observer],
        locale: locale,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(body: Builder(builder: (context) {
          return TextButton(
            onPressed: () => showMSXWalletsSaveAddressQr(
              context,
              coin: coin,
              name: '',
              chain: 'TRX',
              memo: memo,
              address: address,
              coinUrl: '',
            ),
            child: const Text('recharge-page'),
          );
        })),
      ),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('recharge-page'));
    await tester.pumpAndSettle();
    return observer;
  }

  test('充值地址分享不再注册独立页面路由', () {
    expect(
      MSXWalletsRouters.routersList.map((route) => route.path),
      isNot(contains('/recharge-save-address-qr')),
    );
  });

  testWidgets('保存图片展示底部弹窗，保留充值页并使用通用五项分享栏', (tester) async {
    final observer = await openSheet(tester);
    expect(observer.routes, hasLength(2));
    expect(observer.routes.last, isA<ModalBottomSheetRoute<void>>());
    expect(find.text('recharge-page'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    expect(find.byKey(MSXWalletsSaveAddressQr.posterKey), findsOneWidget);
    expect(find.text('Deposit USDT'), findsOneWidget);
    expect(find.text('TRX'), findsOneWidget);
    expect(find.text(address), findsOneWidget);
    expect(find.byType(QrImageView), findsOneWidget);
    final bar = tester.widget<MSXShareBottomActionWidget>(
        find.byType(MSXShareBottomActionWidget));
    expect(bar.actions.map((item) => item.type), [
      MSXShareActionType.telegram,
      MSXShareActionType.x,
      MSXShareActionType.copy,
      MSXShareActionType.save,
      MSXShareActionType.more,
    ]);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byKey(MSXWalletsSaveAddressQr.posterKey), findsOneWidget);
    expect(tester.takeException(), isNull);

    // 点击蒙层只关闭分享弹窗，仍可在原充值页继续操作。
    await tester.tapAt(const Offset(8, 8));
    await tester.pumpAndSettle();
    expect(find.byType(MSXWalletsSaveAddressQr), findsNothing);
    expect(find.text('recharge-page'), findsOneWidget);
    await tester.tap(find.text('recharge-page'));
    await tester.pumpAndSettle();
    expect(find.byType(MSXWalletsSaveAddressQr), findsOneWidget);
    expect(observer.routes, hasLength(3));
    expect(observer.routes.last, isA<ModalBottomSheetRoute<void>>());
    expect(tester.takeException(), isNull);
  });

  testWidgets('RWA 币种海报按展示币种生成标题，不拼接固定 USDT', (tester) async {
    await openSheet(tester, coin: 'AAPL.M');
    expect(find.text('Deposit AAPL.M'), findsOneWidget);
    expect(find.textContaining('USDT'), findsNothing);
    expect(find.textContaining('into XXX'), findsNothing);
  });

  testWidgets('充值标题跟随语言并保留币种展示名大小写', (tester) async {
    await openSheet(tester, coin: 'XAUt.M', locale: const Locale('zh', 'CN'));
    expect(find.text('充值 XAUt.M'), findsOneWidget);
    expect(find.text('充值 XAUT.M'), findsNothing);
  });

  testWidgets('复制动作只复制当前充值地址并保持弹窗打开', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null));
    await openSheet(tester, memo: '123456');
    await tester.tap(find.byKey(MSXWalletsSaveAddressQr.copyKey));
    await tester.pumpAndSettle();
    expect(copied, address);
    expect(find.text('123456'), findsOneWidget);
    expect(find.byType(MSXWalletsSaveAddressQr), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    expect(tester.takeException(), isNull);
  });

  for (final dark in [false, true]) {
    testWidgets('小屏弹窗可滚动海报，底部动作可见且无溢出：dark=$dark', (tester) async {
      await openSheet(tester,
          coin: 'AAPL.M',
          memo: '123456',
          size: const Size(320, 568),
          dark: dark);
      final sheet = tester.getRect(find.byType(MSXWalletsSaveAddressQr));
      expect(sheet.height, lessThanOrEqualTo(568 - 24));
      for (final key in [
        MSXWalletsSaveAddressQr.telegramKey,
        MSXWalletsSaveAddressQr.xKey,
        MSXWalletsSaveAddressQr.copyKey,
        MSXWalletsSaveAddressQr.saveKey,
        MSXWalletsSaveAddressQr.moreKey,
      ]) {
        expect(find.byKey(key).hitTestable(), findsOneWidget);
      }
      await tester.drag(find.byType(SingleChildScrollView), const Offset(0, -200));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
