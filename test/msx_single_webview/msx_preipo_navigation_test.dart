import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_appbar.dart';
import 'package:msx/msx_single_webview/msx_widget/msx_webview_scaffold.dart';

void main() {
  testWidgets('真实原生导航不会被hidNav二次隐藏，折叠保留原H5声明', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(1100, 700);
    addTearDown(tester.view.reset);
    final controller = MSXWebViewController.withoutPlatformView(
        sourceUrl: 'https://h5.example.com/zh/preipo?hidNav=true');
    controller.needHideNav.value = true;
    Get.put<MSXWebViewController>(controller);
    addTearDown(Get.reset);
    await tester.pumpWidget(MaterialApp(
        home: MSXWebViewScaffold(
      pageUrl: controller.sourceUrl,
      hideNavigationBar: true,
      fullScreen: false,
      horizontalSafeArea: true,
      resizeToAvoidBottomInset: false,
      appBar: MSXWebViewAppBar(expandedPreIpoNavigation: true),
      child: const SizedBox.expand(key: ValueKey('real-web-body')),
    )));
    await tester.pumpAndSettle();
    final back = find.byKey(const ValueKey('msx-app-bar-back'));
    expect(back, findsOneWidget);
    expect(
        tester.getRect(back).bottom,
        lessThanOrEqualTo(
            tester.getRect(find.byKey(const ValueKey('real-web-body'))).top));
    tester.view.physicalSize = const Size(466, 840);
    await tester.pumpAndSettle();
    expect(back, findsNothing);
    expect(controller.needHideNav.value, isTrue);
    tester.view.physicalSize = const Size(1100, 700);
    await tester.pumpAndSettle();
    expect(back, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  test('正式WebView将当前网页地址接入容器，SPA更新后仍按当前页判断', () {
    final source =
        File('lib/msx_single_webview/msx_webview_page.dart').readAsStringSync();
    expect(source, contains('pageUrl: controller.currentVisibleUri.value ??'));
    expect(
        source,
        contains(
            'controller.currentProcessUri.value ?? widget.initRequest.url'));
  });

  Widget page(String url, {bool hidden = true, bool fullScreen = false}) =>
      MaterialApp(
          home: MSXWebViewScaffold(
        pageUrl: url,
        hideNavigationBar: hidden,
        fullScreen: fullScreen,
        horizontalSafeArea: true,
        resizeToAvoidBottomInset: false,
        appBar: AppBar(
            leading: const BackButton(), title: const Text('native-nav')),
        child: const TextField(key: ValueKey('web-probe')),
      ));

  testWidgets('Pre-IPO内屏补导航，折叠恢复原声明且网页不重挂', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 840);
    addTearDown(tester.view.reset);
    await tester
        .pumpWidget(page('https://h5.example.com/zh/preipo?hidNav=true'));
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
      expect(find.byType(AppBar),
          size.width >= 840 ? findsOneWidget : findsNothing);
      expect(
          tester.state(find.byKey(const ValueKey('web-probe'))), same(state));
      expect(tester.takeException(), isNull);
    }
    // 由SPA进入别的自绘导航页面，不能继承Pre-IPO的宽屏补导航规则。
    await tester
        .pumpWidget(page('https://h5.example.com/celebrity?hidNav=true'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    expect(tester.state(find.byKey(const ValueKey('web-probe'))), same(state));
  });

  testWidgets('外屏已有原生导航保持显示，显式全屏与无关网页保持原规则', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    tester.view.physicalSize = const Size(466, 840);
    await tester
        .pumpWidget(page('https://h5.example.com/preipo', hidden: false));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    tester.view.physicalSize = const Size(1100, 700);
    for (final url in [
      'https://h5.example.com/preipo-v2',
      'https://h5.example.com/other?next=preipo'
    ]) {
      await tester.pumpWidget(page(url));
      await tester.pumpAndSettle();
      expect(find.byType(AppBar), findsNothing);
    }
    await tester
        .pumpWidget(page('https://h5.example.com/preipo', fullScreen: true));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsNothing);
    await tester.pumpWidget(page('https://h5.example.com/en/Pre-IPO'));
    await tester.pumpAndSettle();
    expect(find.byType(AppBar), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
