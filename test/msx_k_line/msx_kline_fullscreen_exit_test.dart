import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/main.dart' as app;
import 'package:msx/msx_apis/msx_host/msx_host_api_repository.dart';
import 'package:msx/msx_k_line/msx_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_k_line_fullscreen_page.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';
import 'package:msx/msx_k_line/msx_widget/msx_kline_fullscreen_view.dart';

class _Repository implements MSXKlineDataRepository {
  int starts = 0;
  int stops = 0;
  @override
  void startWsFollow() => starts++;
  @override
  void stopWsFollow() => stops++;
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUp(() {
    app.hostAppRepository = MSXHostAppRepository();
    const channel = BasicMessageChannel<Object?>(
        'dev.flutter.pigeon.msx.HostAppInfoApi.sendNotification',
        StandardMessageCodec());
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(
            channel, (_) async => <Object?>[true]);
    addTearDown(() => TestDefaultBinaryMessengerBinding
        .instance.defaultBinaryMessenger
        .setMockDecodedMessageHandler<Object?>(channel, null));
  });

  for (final market in ['1', '2', '12']) {
    testWidgets('$market 宽内屏默认详情，显式全屏及退出不依赖窗口旋转', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(1100, 700);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      var cleanups = 0;
      final router = GoRouter(routes: [
        GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
                body: TextButton(
                    onPressed: () => context.push('/chart'),
                    child: const Text('open')))),
        GoRoute(
            path: '/chart',
            builder: (context, state) => MSXKlineOrientationPage(
                  marketType: market,
                  symbol: 'NVDAUSDT',
                  mainPageBuilder: (enter) => Scaffold(
                      appBar: AppBar(title: const Text('detail')),
                      body: TextButton(
                          onPressed: enter, child: const Text('fullscreen'))),
                  fullscreenPageBuilder: (exit) => MediaQuery(
                    data: const MediaQueryData(
                        size: Size(1100, 700),
                        padding: EdgeInsets.only(left: 24, right: 84)),
                    child: MSXKlineFullscreenView(
                        header: const Text('NVDAUSDT'),
                        body: const Text('chart'),
                        onBeforeExit: () => cleanups++,
                        onExitFullscreen: exit),
                  ),
                )),
      ]);
      addTearDown(router.dispose);
      await tester.pumpWidget(MaterialApp.router(routerConfig: router));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      expect(find.text('detail'), findsOneWidget);
      expect(find.byType(MSXKlineFullscreenView), findsNothing);
      for (var i = 0; i < 2; i++) {
        await tester.tap(find.text('fullscreen'));
        await tester.pumpAndSettle();
        final back = find.byKey(const ValueKey('kline-fullscreen-exit'));
        final rect = tester.getRect(back);
        expect(rect.left, greaterThanOrEqualTo(24));
        expect(rect.right, lessThanOrEqualTo(1100 - 84));
        if (i == 0) {
          await tester.tap(back);
        } else {
          await tester.binding.handlePopRoute();
        }
        await tester.pumpAndSettle();
        expect(find.text('detail'), findsOneWidget);
        expect(tester.view.physicalSize, const Size(1100, 700));
      }
      expect(cleanups, 2);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      expect(find.text('open'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }

  testWidgets('普通手机进入全屏后旋转，退出不会因横屏窗口再次进入全屏', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(
        home: MSXKlineOrientationPage(
      marketType: '1',
      symbol: 'btc_usdt',
      mainPageBuilder: (enter) => Scaffold(
          body:
              TextButton(onPressed: enter, child: const Text('phone detail'))),
      fullscreenPageBuilder: (exit) => MSXKlineFullscreenView(
          header: const Text('BTC/USDT'),
          body: const Text('chart'),
          onBeforeExit: () {},
          onExitFullscreen: exit),
    )));
    await tester.tap(find.text('phone detail'));
    await tester.pump();
    tester.view.physicalSize = const Size(844, 390);
    await tester.pump();
    expect(find.byType(MSXKlineFullscreenView), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('kline-fullscreen-exit')));
    await tester.pump();
    expect(find.text('phone detail'), findsOneWidget);
    tester.view.physicalSize = const Size(390, 844);
    await tester.pump();
    expect(find.text('phone detail'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('独立全屏路由返回上一页，重复点击只清理一次', (tester) async {
    var cleanups = 0;
    final router = GoRouter(routes: [
      GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
              body: TextButton(
                  onPressed: () => context.push('/full'),
                  child: const Text('open')))),
      GoRoute(
          path: '/full',
          builder: (context, state) => MSXKlineFullscreenView(
              header: const Text('NVDAUSDT'),
              body: const Text('chart'),
              onBeforeExit: () => cleanups++)),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    final button = tester.widget<IconButton>(
        find.byKey(const ValueKey('kline-fullscreen-exit')));
    button.onPressed!();
    button.onPressed!();
    await tester.pumpAndSettle();
    expect(cleanups, 1);
    expect(find.text('open'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('真实全屏页面收到离屏事件时退订，不得误调用开始订阅', () {
    final repository = _Repository();
    final state = MSX_KLineFullscreenPageState(repository: repository);
    state.onLifecycleEvent(LifecycleEvent.visible);
    expect(repository.starts, 1);
    state.onLifecycleEvent(LifecycleEvent.invisible);
    expect(repository.starts, 1);
    expect(repository.stops, 1);
  });
}
