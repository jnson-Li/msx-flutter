import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

void main() {
  test('显示原生导航栏的页面仍按浏览器进度撤掉遮罩', () {
    final controller = MSXWebViewController.withoutPlatformView();
    controller.loadProgress.value = 35;
    expect(controller.showLoadingOverlay, isTrue);
    controller.loadProgress.value = 100;
    expect(controller.showLoadingOverlay, isFalse);
    expect(controller.showNativeClose, isFalse);
  });

  test('隐藏原生导航栏的页面在进度已满时继续等待文档完成', () {
    final controller = MSXWebViewController.withoutPlatformView();
    controller.needHideNav.value = true;
    controller.loadProgress.value = 100;
    expect(controller.showLoadingOverlay, isTrue);
    expect(controller.showNativeClose, isTrue);
  });

  // 挂载页面实际使用的动画组件，隔离原生 WebView 和网络，只验证加载样式与释放。
  for (final brightness in [Brightness.light, Brightness.dark]) {
    for (final darkOnly in [false, true]) {
      testWidgets('$brightness / darkOnly=$darkOnly 复用 show loading 的 Logo 样式',
          (tester) async {
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: Center(
              child: MSXWebViewLoadingIndicator(isDarkOnlyPage: darkOnly),
            ),
          ),
        ));

        final logo = find.byType(MSXLogoLoadingIndicator);
        expect(logo, findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(MSXLogoLoadingBox), findsNothing);
        expect(tester.getSize(logo), const Size(36, 36));
        expect(tester.getCenter(logo), tester.getCenter(find.byType(Scaffold)));

        final painter = tester
            .widgetList<CustomPaint>(find.byType(CustomPaint))
            .map((widget) => widget.painter)
            .whereType<MSXLogoRefreshPainter>()
            .single;
        final isDark = darkOnly || brightness == Brightness.dark;
        expect(
            painter.trackColor,
            isDark
                ? MSXLogoLoadingIndicator.darkTrackColor
                : MSXLogoLoadingIndicator.lightTrackColor);
        expect(
            painter.strokeColor,
            isDark
                ? MSXLogoLoadingIndicator.darkStrokeColor
                : MSXLogoLoadingIndicator.lightStrokeColor);
        expect(Theme.of(tester.element(find.byType(Scaffold))).brightness,
            brightness);

        await tester.pump(const Duration(milliseconds: 500));
        expect(painter.loop.isAnimating, isTrue);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump();
        expect(tester.binding.transientCallbackCount, 0);
        expect(tester.takeException(), isNull);
      });
    }
  }

  test('WebView 和 MSXLoading.show 配置使用相同指示器类型', () {
    final oldIndicator = EasyLoading.instance.indicatorWidget;
    addTearDown(() => EasyLoading.instance.indicatorWidget = oldIndicator);
    MSXLoading.config(false);
    expect(
        EasyLoading.instance.indicatorWidget, isA<MSXLogoLoadingIndicator>());
  });
}
