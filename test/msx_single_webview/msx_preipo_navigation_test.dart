import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_scaffold.dart';

void main() {
  testWidgets('Pre-IPO 展开和折叠遵循 H5 导航声明，仍可显式显示原生栏', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 700);
    addTearDown(tester.view.reset);
    final controller = MSXWebViewController.withoutPlatformView(
        sourceUrl: 'https://h5.example.com/zh/preipo?hidNav=true');
    controller.needHideNav.value = true;
    Get.put<MSXWebViewController>(controller);
    addTearDown(Get.reset);
    await tester.pumpWidget(MaterialApp(
      home: Obx(() => MSXWebViewScaffold(
            hideNavigationBar: controller.needHideNav.value,
            fullScreen: false,
            horizontalSafeArea: true,
            resizeToAvoidBottomInset: false,
            appBar: MSXWebViewAppBar(),
            child: const SizedBox.expand(key: ValueKey('real-web-body')),
          )),
    ));
    await tester.pumpAndSettle();
    final back = find.byKey(const ValueKey('msx-app-bar-back'));
    expect(back, findsNothing);
    tester.view.physicalSize = const Size(466, 840);
    await tester.pumpAndSettle();
    expect(back, findsNothing);
    expect(controller.needHideNav.value, isTrue);
    tester.view.physicalSize = const Size(1100, 700);
    await tester.pumpAndSettle();
    expect(back, findsNothing);
    controller.applyHidNavDecision('https://h5.example.com/zh/preipo?hidNav=false');
    await tester.pumpAndSettle();
    expect(back, findsOneWidget);
    expect(
        tester.getRect(back).bottom,
        lessThanOrEqualTo(
            tester.getRect(find.byKey(const ValueKey('real-web-body'))).top));
    expect(tester.takeException(), isNull);
  });

  Widget page({bool hidden = true, bool fullScreen = false}) =>
      MaterialApp(
          home: MSXWebViewScaffold(
        hideNavigationBar: hidden,
        fullScreen: fullScreen,
        horizontalSafeArea: true,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
            leading: const BackButton(), title: const Text('native-nav')),
        child: const TextField(key: ValueKey('web-probe')),
      ));

  testWidgets('自绘导航在窗口切换后保持隐藏原生栏且正文不重挂', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 840);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(page());
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    final state = tester.state(find.byKey(const ValueKey('web-probe')));
    for (final size in [
      const Size(1100, 700),
      const Size(466, 840),
      const Size(1100, 700)
    ]) {
      tester.view.physicalSize = size;
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);
      expect(
          tester.state(find.byKey(const ValueKey('web-probe'))), same(state));
      expect(tester.takeException(), isNull);
    }
    await tester.pumpWidget(page(hidden: false));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(tester.state(find.byKey(const ValueKey('web-probe'))), same(state));
  });

  testWidgets('已有原生导航在折叠和展开时均显示，自绘全屏模式隐藏原生栏', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(466, 840);
    await tester.pumpWidget(page(hidden: false));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    tester.view.physicalSize = const Size(1100, 700);
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    await tester.pumpWidget(page(fullScreen: true));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
