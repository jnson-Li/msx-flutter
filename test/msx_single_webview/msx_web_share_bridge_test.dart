import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_web_share_sheet.dart';

import 'msx_web_share_test_fixtures.dart';

class _TestCallback implements CompletionHandler {
  final results = <Object?>[];
  final progress = <Object?>[];

  @override
  void complete([dynamic retValue]) => results.add(retValue);

  @override
  void setProgressData(dynamic value) => progress.add(value);
}

void main() {
  setUp(() async {
    await Lokalise.initMock();
    MSXWebShareCoordinator().reset();
    MSXWebShareCoordinator.mockAdapter = MockWebSharePlatformAdapter();
  });

  tearDown(() {
    MSXWebShareCoordinator().reset();
    MSXWebShareCoordinator.mockAdapter = null;
  });

  late GoRouter router;
  late MSXWebViewController controller;
  late MSXWebViewBridge bridge;
  late ValueNotifier<bool> visible;

  Future<void> open(WidgetTester tester) async {
    controller = MSXWebViewController.withoutPlatformView();
    visible = ValueNotifier(true);
    router = GoRouter(
      initialLocation: '/web',
      routes: [
        GoRoute(path: '/', builder: (_, __) => const Text('home')),
        GoRoute(
          path: '/web',
          builder: (_, __) => ValueListenableBuilder<bool>(
            valueListenable: visible,
            builder: (_, show, __) => show
                ? Builder(builder: (context) {
                    bridge = MSXWebViewBridge(
                      context: context,
                      controller: controller,
                    );
                    return const Scaffold(body: Text('web'));
                  })
                : const Scaffold(body: Text('exited')),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(visible.dispose);
    addTearDown(controller.onClose);

    await tester.pumpWidget(
      MaterialApp.router(
        routerConfig: router,
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shareV2 已在桥上成功注册且 kJsBridgeVersion 维持 4.23.0', (tester) async {
    await open(tester);
    expect(bridge.functionMap.containsKey('shareV2'), isTrue);
    expect(bridge.functionMap.containsKey('share'), isTrue);
    expect(bridge.kJsBridgeVersion, '4.23.0');
    expect(bridge.jsBridgeVersion(null), '4.23.0');
  });

  testWidgets('合法 text 调用在首帧展示后回调 success，关闭弹窗不重复回调', (tester) async {
    await open(tester);
    final callback = _TestCallback();
    final shareV2 = bridge.functionMap['shareV2']!;

    shareV2(
      {
        'type': 'text',
        'content': '活动宣传文案',
        'url': 'https://example.com/share',
      },
      callback,
    );

    // 等待异步参数校验与弹窗动画
    await tester.pump();
    await tester.pumpAndSettle();

    expect(callback.results, ['success']);
    expect(callback.progress, isEmpty);
    expect(find.byKey(const Key('msx_web_share_close_btn')), findsOneWidget);

    // 点击右上角关闭按钮
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pumpAndSettle();

    // 关闭后不追加任何回调，结果保持恰好一次
    expect(callback.results, ['success']);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });

  testWidgets('非法参数立即回传 error 且不弹出分享弹窗', (tester) async {
    await open(tester);
    final callback = _TestCallback();
    final shareV2 = bridge.functionMap['shareV2']!;

    // 非法 URL
    shareV2(
      {
        'type': 'text',
        'url': 'invalid url with spaces',
      },
      callback,
    );

    await tester.pumpAndSettle();
    expect(callback.results, ['error']);
    expect(callback.progress, isEmpty);
    expect(find.byKey(const Key('msx_web_share_close_btn')), findsNothing);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });

  testWidgets('并发 shareV2 请求被全局互斥拦截，后续调用独立返回 error', (tester) async {
    await open(tester);
    final callback1 = _TestCallback();
    final callback2 = _TestCallback();
    final shareV2 = bridge.functionMap['shareV2']!;

    // 第一个调用
    shareV2(
      {
        'type': 'text',
        'url': 'https://example.com/share',
      },
      callback1,
    );

    await tester.pump();
    await tester.pumpAndSettle();
    expect(callback1.results, ['success']);

    // 第二个并发调用（会话被占用中）
    shareV2(
      {
        'type': 'text',
        'url': 'https://example.com/share2',
      },
      callback2,
    );

    await tester.pump();
    expect(callback2.results, ['error']);
    expect(callback1.results, ['success']);

    // 关闭首个弹窗后释放
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });

  testWidgets('页面退出或销毁后发起调用返回 error', (tester) async {
    await open(tester);
    final callback = _TestCallback();
    final shareV2 = bridge.functionMap['shareV2']!;

    // 退出当前页面
    visible.value = false;
    await tester.pumpAndSettle();

    shareV2(
      {
        'type': 'text',
        'url': 'https://example.com/share',
      },
      callback,
    );
    await tester.pumpAndSettle();

    expect(callback.results, ['error']);
  });

  testWidgets('合法 image 调用在首帧展示后回调 success 并展示原图预览', (tester) async {
    await open(tester);
    final callback = _TestCallback();
    final shareV2 = bridge.functionMap['shareV2']!;

    shareV2(
      {
        'type': 'image',
        'imageBase64': kValid1x1PngBase64,
        'url': 'https://example.com/share',
      },
      callback,
    );

    await tester.runAsync(() async {
      await Future.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();

    expect(callback.results, ['success']);
    expect(callback.progress, isEmpty);
    expect(find.byType(Image), findsOneWidget);

    // 点击遮罩关闭
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });
}
