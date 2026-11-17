import 'dart:async';

import 'package:dsbridge_flutter/dsbridge_flutter.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_js_bridge/msx_webview_bridge.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_web_share_sheet.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_share_bottom_action_widget.dart';
import 'package:share_plus/share_plus.dart';

import 'msx_web_share_test_fixtures.dart';

class _Callback implements CompletionHandler {
  final results = <Object?>[];
  final progress = <Object?>[];
  @override
  void complete([dynamic value]) => results.add(value);
  @override
  void setProgressData(dynamic value) => progress.add(value);
}

class _PendingAdapter extends MockWebSharePlatformAdapter {
  Completer<bool>? saving;
  Completer<bool>? copying;
  Completer<ShareResultStatus>? sharing;
  @override
  Future<bool> saveImageFile(bytes, format) async {
    await super.saveImageFile(bytes, format);
    return saving == null ? true : await saving!.future;
  }

  @override
  Future<bool> copyText(String text) async {
    await super.copyText(text);
    return copying == null ? true : await copying!.future;
  }

  @override
  Future<ShareResultStatus> shareText(String text,
      {BuildContext? context, Rect? sharePositionOrigin}) async {
    await super.shareText(text,
        context: context, sharePositionOrigin: sharePositionOrigin);
    return sharing == null
        ? ShareResultStatus.dismissed
        : await sharing!.future;
  }
}

// 模拟真实 WebView 页释放时由 MSXBaseState 删除 Controller 的时序。
class _ControllerOwner extends StatefulWidget {
  final MSXWebViewController controller;
  final Widget child;
  const _ControllerOwner(this.controller, this.child);
  @override
  State<_ControllerOwner> createState() => _ControllerOwnerState();
}

class _ControllerOwnerState extends State<_ControllerOwner> {
  @override
  void dispose() {
    widget.controller.onDelete();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

void main() {
  late MSXWebViewController controller;
  late MSXWebViewBridge bridge;
  late ValueNotifier<bool> visible;
  late GlobalKey<NavigatorState> navigator;
  late _PendingAdapter adapter;
  late _Callback callback;

  setUp(() async {
    await Lokalise.initMock();
    MSXWebShareCoordinator().reset();
    controller = MSXWebViewController.withoutPlatformView();
    visible = ValueNotifier(true);
    navigator = GlobalKey<NavigatorState>();
    adapter = _PendingAdapter();
    MSXWebShareCoordinator.mockAdapter = adapter;
    callback = _Callback();
  });
  tearDown(() {
    MSXWebShareCoordinator().reset();
    MSXWebShareCoordinator.mockAdapter = null;
    visible.dispose();
  });

  Future<void> open(WidgetTester tester, {bool image = false}) async {
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorKey: navigator,
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
            body: ValueListenableBuilder<bool>(
          valueListenable: visible,
          builder: (_, show, __) => show
              ? _ControllerOwner(controller, Builder(builder: (context) {
                  bridge = MSXWebViewBridge(
                      context: context, controller: controller);
                  return const Text('web');
                }))
              : const Text('exited'),
        )),
      ),
    ));
    await tester.pumpAndSettle();
    bridge.functionMap['shareV2']!({
      'type': image ? 'image' : 'text',
      'content': '  正文\n原样保留  ',
      'url': 'https://example.com/a?ref=x&a=1&a=2#part',
      if (image) 'imageBase64': kValid1x1PngBase64,
    }, callback);
    if (image) {
      await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)));
    }
    await tester.pumpAndSettle();
    expect(callback.results, ['success']);
    expect(callback.progress, isEmpty);
  }

  MSXShareBottomActionWidget actions(WidgetTester tester) =>
      tester.widget(find.byType(MSXShareBottomActionWidget));

  testWidgets('普通关闭动画未结束时保持全局占用，动画结束可重新调用', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pump();
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    final duplicate = _Callback();
    bridge.functionMap['shareV2']!(
        {'type': 'text', 'url': 'https://example.com'}, duplicate);
    expect(duplicate.results, ['error']);
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(callback.results, ['success']);
  });

  testWidgets('更多等待关闭动画，系统分享 Future 完成前不释放占用', (tester) async {
    adapter.sharing = Completer();
    await open(tester);
    actions(tester).actions.last.onTap();
    expect(adapter.shareTextCalls, isEmpty);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(adapter.shareTextCalls, isEmpty);
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    await tester.pumpAndSettle();
    expect(adapter.shareTextCalls,
        ['  正文\n原样保留  \nhttps://example.com/a?ref=x&a=1&a=2#part']);
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    adapter.sharing!.complete(ShareResultStatus.dismissed);
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(callback.results, ['success']);
  });

  testWidgets('宿主卸载清理所属弹窗与会话，不向 H5 追加回调', (tester) async {
    await open(tester);
    visible.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(MSXShareBottomActionWidget), findsNothing);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(callback.results, ['success']);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Controller 关闭时即使 context 尚有效也清理弹窗', (tester) async {
    await open(tester);
    controller.onDelete();
    await tester.pumpAndSettle();
    expect(find.byType(MSXShareBottomActionWidget), findsNothing);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });

  testWidgets('保存期间被新业务页覆盖，保存返回不得 pop 新路由', (tester) async {
    adapter.saving = Completer();
    await open(tester, image: true);
    actions(tester).actions[3].onTap();
    navigator.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('unrelated'))));
    await tester.pumpAndSettle();
    adapter.saving!.complete(true);
    await tester.pumpAndSettle();
    expect(find.text('unrelated'), findsOneWidget);
    expect(callback.results, ['success']);
  });

  testWidgets('保存中宿主释放，等待平台动作完成后才解锁', (tester) async {
    adapter.saving = Completer();
    await open(tester, image: true);
    actions(tester).actions[3].onTap();
    visible.value = false;
    await tester.pumpAndSettle();
    expect(find.byType(MSXShareBottomActionWidget), findsNothing);
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    adapter.saving!.complete(true);
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('复制处理中关闭按钮仍可用，迟到结果不再操作 UI', (tester) async {
    adapter.copying = Completer();
    await open(tester);
    actions(tester).actions[2].onTap();
    await tester.pump();
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pumpAndSettle();
    expect(find.byType(MSXShareBottomActionWidget), findsNothing);
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    adapter.copying!.complete(true);
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('更多关闭动画期间宿主销毁，不启动系统分享', (tester) async {
    await open(tester);
    actions(tester).actions.last.onTap();
    visible.value = false;
    await tester.pumpAndSettle();
    expect(adapter.shareTextCalls, isEmpty);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('小屏横屏图片弹窗无溢出，动作可滚动到达，预览限定解码尺寸', (tester) async {
    tester.view.physicalSize = const Size(640, 200);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await open(tester, image: true);
    expect(tester.takeException(), isNull);
    final image = tester.widget<Image>(find.byType(Image));
    expect(image.image, isA<ResizeImage>());
    final view = find.byType(SingleChildScrollView).first;
    await tester.drag(view, const Offset(0, -250));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.byType(MSXShareBottomActionWidget)).bottom,
        lessThanOrEqualTo(200));
  });

  testWidgets('旧会话异步结束不能清除新会话', (tester) async {
    await open(tester);
    final coordinator = MSXWebShareCoordinator();
    final oldHost = coordinator.hostContext!;
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pumpAndSettle();
    final newSession = coordinator.tryAcquireSession(oldHost)!;
    coordinator.markActionEnd(newSession - 1);
    coordinator.releaseSession(newSession - 1);
    expect(coordinator.isSessionValid(newSession), isTrue);
    coordinator.releaseSession(newSession);
  });
  testWidgets('系统分享 unavailable 时仍全局占用直到宿主恢复', (tester) async {
    await open(tester);
    MSXWebShareCoordinator.mockAdapter = null;
    // 弹窗创建时已绑定适配器，重新打开以使用真实局部适配器。
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pumpAndSettle();
    const channel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
        channel, (_) async => 'dev.fluttercommunity.plus/share/unavailable');
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    bridge.functionMap['shareV2']!(
        {'type': 'text', 'url': 'https://example.com'}, _Callback());
    await tester.pumpAndSettle();
    actions(tester).actions.last.onTap();
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(MSXWebShareCoordinator().isBusy, isTrue);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });

  testWidgets('不同 WebView 的并发分享在系统动作期间也返回 error', (tester) async {
    adapter.sharing = Completer();
    await open(tester);
    actions(tester).actions.last.onTap();
    await tester.pumpAndSettle();
    late MSXWebViewBridge other;
    final otherController = MSXWebViewController.withoutPlatformView();
    addTearDown(otherController.onDelete);
    navigator.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => Builder(builder: (context) {
              other = MSXWebViewBridge(
                  context: context, controller: otherController);
              return const Scaffold(body: Text('other web'));
            })));
    await tester.pumpAndSettle();
    final otherCallback = _Callback();
    other.functionMap['shareV2']!(
        {'type': 'text', 'url': 'https://example.com/other'}, otherCallback);
    expect(otherCallback.results, ['error']);
    adapter.sharing!.complete(ShareResultStatus.dismissed);
    await tester.pumpAndSettle();
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    expect(find.text('other web'), findsOneWidget);
  });

  testWidgets('安全区参与整体 80% 高度计算，关闭后清理预览缓存', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1;
    tester.view.viewPadding = const FakeViewPadding(top: 24, bottom: 16);
    tester.view.padding = const FakeViewPadding(top: 24, bottom: 16);
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    await open(tester, image: true);
    final sheet = find.byWidgetPredicate(
        (w) => w is Container && w.constraints?.maxHeight == 768);
    expect(sheet, findsOneWidget);
    expect(tester.getSize(sheet).height, lessThanOrEqualTo(768));
    final provider = tester.widget<Image>(find.byType(Image)).image;
    final key = await provider.obtainKey(ImageConfiguration.empty);
    navigator.currentState!.pop();
    await tester.pumpAndSettle();
    expect(PaintingBinding.instance.imageCache.containsKey(key), isFalse);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
  });
  testWidgets('首帧前切到后台回 error 并释放，不留下未完成回调', (tester) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('msx_web_share_close_btn')));
    await tester.pumpAndSettle();
    final pending = _Callback();
    bridge.functionMap['shareV2']!(
        {'type': 'text', 'url': 'https://example.com'}, pending);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    });
    await tester.pumpAndSettle();
    expect(pending.results, ['error']);
    expect(pending.progress, isEmpty);
    expect(find.byType(MSXShareBottomActionWidget), findsNothing);
    expect(MSXWebShareCoordinator().isBusy, isFalse);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  });
}
