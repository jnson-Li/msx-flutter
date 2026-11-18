import 'dart:convert';

import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart';

class _Callback implements CompletionHandler {
  final results = <Object?>[];
  final progress = <Object?>[];

  @override
  void complete([dynamic retValue]) => results.add(retValue);

  @override
  void setProgressData(dynamic value) => progress.add(value);
}

void main() {
  late GoRouter router;
  late MSXWebViewController controller;
  late MSXWebViewBridge bridge;
  late ValueNotifier<bool> visible;

  Future<void> open(WidgetTester tester) async {
    controller = MSXWebViewController.withoutPlatformView();
    visible = ValueNotifier(true);
    router = GoRouter(routes: [
      GoRoute(path: '/', builder: (_, __) => const Text('home')),
      GoRoute(
        path: '/web',
        builder: (_, __) => ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (_, show, __) => show
              ? Builder(builder: (context) {
                  bridge = MSXWebViewBridge(
                      context: context, controller: controller);
                  return const Text('web');
                })
              : const Text('exited'),
        ),
      ),
      GoRoute(
        path: MSXRouterManifest.scanQrPage,
        builder: (_, __) => const Text('scanner'),
      ),
    ]);
    addTearDown(router.dispose);
    addTearDown(visible.dispose);
    addTearDown(controller.onClose);
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    router.push('/web');
    await tester.pumpAndSettle();
  }

  testWidgets('H5 自行刷新资料，Bridge 不再提供 IPO 就绪握手', (tester) async {
    await open(tester);
    expect(bridge.functionMap.containsKey('ipoH5Ready'), isFalse);
    expect(bridge.functionMap.keys, containsAll(['appRoute', 'userToken']));
  });

  testWidgets('旧 JuPay H5 回调返回失败并停留在当前页面', (tester) async {
    await open(tester);
    final pay = bridge.functionMap['msxPayFunction']!;
    for (final argument in [
      '{"action":"pay","qr":"retired"}',
      {'action': 'order_records'},
      {'action': 'home'},
    ]) {
      final callback = _Callback();
      pay(argument, callback);
      await tester.pumpAndSettle();
      expect(callback.results, ['error']);
      expect(callback.progress, isEmpty);
    }
    expect(find.text('web'), findsOneWidget);
    expect(find.text('home'), findsNothing);
  });

  testWidgets('新旧协议更新当前导航栏，忽略错误类型', (tester) async {
    await open(tester);
    bridge.functionMap['hidNav']!('true');
    expect(controller.needHideNav.value, isTrue);
    bridge.handleOldVersionJs('{"type":"refreshNavState","url":42}');
    bridge.handleOldVersionJs('{"type":"hidNav","value":"invalid"}');
    bridge.handleOldVersionJs('[1]');
    expect(controller.needHideNav.value, isTrue);
    bridge
        .functionMap['refreshNavState']!('https://example.test/?hidNav=false');
    expect(controller.needHideNav.value, isFalse);
    bridge.handleOldVersionJs('{"type":"hidNav","value":true}');
    expect(controller.needHideNav.value, isTrue);
  });

  testWidgets('旧协议关闭 WebView，页面退出后忽略迟到的状态消息', (tester) async {
    await open(tester);
    final original = bridge;
    original.handleOldVersionJs('{"type":"webClose"}');
    await tester.pumpAndSettle();
    expect(find.text('home'), findsOneWidget);
    original.hidNav(true);
    expect(controller.needHideNav.value, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('扫码保留取消、无效码和成功的旧 H5 回调协议', (tester) async {
    await open(tester);
    final original = bridge;
    for (final value in <Object?>[
      null,
      '[]',
      '{"UID":"fixture","amount":"3","ignored":true}'
    ]) {
      final callback = _Callback();
      original.functionMap['requestOuterH5ScanResult']!(null, callback);
      await tester.pumpAndSettle();
      expect(find.text('scanner'), findsOneWidget);
      router.pop<Object>(value);
      await tester.pumpAndSettle();
      if (value == null || value == '[]') {
        expect(callback.results, isEmpty);
        expect(callback.progress, value == '[]' ? ['error'] : isEmpty);
      } else {
        expect(callback.progress, isEmpty);
        expect(jsonDecode(callback.results.single as String), {
          'UID': 'fixture',
          'amount': '3',
        });
      }
    }
  });

  testWidgets('扫码打开时重复调用和关闭消息都不会改变当前路由', (tester) async {
    await open(tester);
    final original = bridge;
    final first = _Callback();
    final duplicate = _Callback();
    original.requestOuterH5ScanResult(null, first);
    await tester.pumpAndSettle();
    await original.requestOuterH5ScanResult(null, duplicate);
    original.webClose(null);
    await tester.pumpAndSettle();
    expect(find.text('scanner'), findsOneWidget);
    expect(duplicate.results, isEmpty);

    router.pop(tester.element(find.text('scanner')));
    await tester.pumpAndSettle();
    expect(first.results, isEmpty);
    expect(find.text('web'), findsOneWidget);
  });

  testWidgets('WebView 销毁后不会回传迟到的扫码结果', (tester) async {
    await open(tester);
    final original = bridge;
    final callback = _Callback();
    original.requestOuterH5ScanResult(null, callback);
    await tester.pumpAndSettle();
    visible.value = false;
    await tester.pump();
    router.pop('{"UID":"late"}');
    await tester.pumpAndSettle();
    expect(find.text('exited'), findsOneWidget);
    expect(callback.results, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
