import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_frames.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';
import 'package:msx/msx_widgets/msx_logo_refresh_header.dart';

void main() {
  MSXLogoRefreshPainter findPainter(WidgetTester tester) {
    final paint = tester
        .widgetList<CustomPaint>(find.byType(CustomPaint))
        .firstWhere((w) => w.painter is MSXLogoRefreshPainter);
    return paint.painter! as MSXLogoRefreshPainter;
  }

  Widget host(Brightness brightness, Widget child) {
    return MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: Scaffold(body: Center(child: child)),
    );
  }

  testWidgets('默认尺寸为 36x36', (tester) async {
    await tester
        .pumpWidget(host(Brightness.light, const MSXLogoLoadingIndicator()));
    expect(tester.getSize(find.byType(MSXLogoLoadingIndicator)),
        const Size(36, 36));
    expect(MSXLogoLoadingIndicator.defaultSize, 36);
  });

  testWidgets('按 Loading.svg 关键帧循环播放，周期 1.9s', (tester) async {
    await tester
        .pumpWidget(host(Brightness.light, const MSXLogoLoadingIndicator()));
    final painter = findPainter(tester);
    expect(painter.loading.value, isTrue);
    expect(painter.frames, MSXLogoLoadingFrames.loading);
    expect((painter.loop as AnimationController).duration,
        const Duration(milliseconds: 1900));

    final first = painter.loop.value;
    await tester.pump(const Duration(milliseconds: 500));
    expect(painter.loop.value, isNot(first));
    // 超过一个周期后继续循环，而不是停在末尾
    await tester.pump(const Duration(milliseconds: 1900));
    expect(painter.loop.isAnimating, isTrue);
  });

  const expectedColors = {
    Brightness.light: [Color(0xFFEBEDF1), Color(0xFF0D0E0F)],
    Brightness.dark: [Color(0xFF2B2E33), Color(0xFFF2F4F6)],
  };
  for (final entry in expectedColors.entries) {
    testWidgets('${entry.key.name} 模式使用对应的轨道色与描边色', (tester) async {
      await tester.pumpWidget(host(entry.key, const MSXLogoLoadingIndicator()));
      final painter = findPainter(tester);
      expect(painter.trackColor, entry.value[0]);
      expect(painter.strokeColor, entry.value[1]);
    });
  }

  testWidgets('MSXLoading.config 将全局 EasyLoading 指示器设为 Logo 动画（36）',
      (tester) async {
    final loading = EasyLoading.instance;
    final oldIndicator = loading.indicatorWidget;
    final oldDuration = loading.animationDuration;
    MSXLoading.config(false);
    loading.animationDuration = Duration.zero;
    addTearDown(() {
      MSXLoading.dismiss();
      loading
        ..indicatorWidget = oldIndicator
        ..animationDuration = oldDuration;
    });

    expect(loading.indicatorWidget, isA<MSXLogoLoadingIndicator>());
    expect(loading.backgroundColor, Colors.transparent);
    expect(loading.indicatorSize, 36);
    expect(loading.loadingStyle, EasyLoadingStyle.custom);

    // 暗色主题下真实展示 MSXLoading.show()，指示器应取暗色配色
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(brightness: Brightness.dark),
      builder: EasyLoading.init(),
      home: const Scaffold(body: SizedBox.expand()),
    ));
    MSXLoading.show();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // 全局 loading 不带底框
    expect(find.byType(MSXLogoLoadingBox), findsNothing);
    expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
    expect(tester.getSize(find.byType(MSXLogoLoadingIndicator)),
        const Size(36, 36));
    expect(findPainter(tester).strokeColor, const Color(0xFFF2F4F6));

    MSXLoading.dismiss();
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.byType(MSXLogoLoadingIndicator), findsNothing);
  });

  for (final brightness in [Brightness.light, Brightness.dark]) {
    testWidgets('直接调用 EasyLoading.show() 也使用 Logo 动画（${brightness.name}）',
        (tester) async {
      final loading = EasyLoading.instance;
      final oldIndicator = loading.indicatorWidget;
      final oldDuration = loading.animationDuration;
      MSXLoading.config(false);
      loading.animationDuration = Duration.zero;
      addTearDown(() {
        EasyLoading.dismiss();
        loading
          ..indicatorWidget = oldIndicator
          ..animationDuration = oldDuration;
      });

      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        builder: EasyLoading.init(),
        home: const Scaffold(body: SizedBox.expand()),
      ));
      // 业务里大量页面直接调用 EasyLoading.show()，不经过 MSXLoading.show()
      EasyLoading.show();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byType(MSXLogoLoadingBox), findsNothing);
      expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
      expect(tester.getSize(find.byType(MSXLogoLoadingIndicator)),
          const Size(36, 36));
      expect(
          findPainter(tester).strokeColor,
          brightness == Brightness.dark
              ? MSXLogoLoadingIndicator.darkStrokeColor
              : MSXLogoLoadingIndicator.lightStrokeColor);

      EasyLoading.dismiss();
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));
    });
  }
}
