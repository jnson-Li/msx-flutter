import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_loading.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

void main() {
  for (final dismissOnTap in [false, true, null]) {
    testWidgets('request loading respects manual dismissal: $dismissOnTap',
        (tester) async {
      MSXLoading.config(false);
      final oldIndicator = EasyLoading.instance.indicatorWidget;
      final oldAnimationDuration = EasyLoading.instance.animationDuration;
      // 固定指示器避免无限旋转干扰 pumpAndSettle；测试真实遮罩点击与返回键处理。
      EasyLoading.instance
        ..indicatorWidget = const SizedBox(width: 24, height: 24)
        ..animationDuration = Duration.zero;
      addTearDown(() async {
        MSXLoading.dismiss();
        await tester.pumpAndSettle();
        EasyLoading.instance
          ..indicatorWidget = oldIndicator
          ..animationDuration = oldAnimationDuration;
      });
      await tester.pumpWidget(MaterialApp(
        builder: EasyLoading.init(),
        home: const Scaffold(body: SizedBox.expand()),
      ));
      MSXLoading.show(dismissOnTap: dismissOnTap);
      await tester.pumpAndSettle();
      expect(EasyLoading.isShow, true);
      await tester.pump(const Duration(seconds: 2));
      expect(EasyLoading.isShow, true);
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect(EasyLoading.isShow, dismissOnTap == false);
      if (dismissOnTap == false) {
        expect(MSXLoading.interceptor(false, RouteInfo()), true);
        await tester.pumpAndSettle();
        expect(EasyLoading.isShow, true);
      }
      MSXLoading.dismiss();
      await tester.pumpAndSettle();
      expect(EasyLoading.isShow, false);
    });
  }
  testWidgets('showBackground renders loading box only when requested',
      (tester) async {
    MSXLoading.config(false);
    final loading = EasyLoading.instance;
    final oldAnimationDuration = loading.animationDuration;
    loading.animationDuration = Duration.zero;
    addTearDown(() async {
      MSXLoading.dismiss();
      await tester.pumpAndSettle();
      loading.animationDuration = oldAnimationDuration;
    });
    await tester.pumpWidget(MaterialApp(
      builder: EasyLoading.init(),
      home: const Scaffold(body: SizedBox.expand()),
    ));

    // 默认保持全局无底框样式。
    MSXLoading.show();
    await tester.pump();
    expect(find.byType(MSXLogoLoadingBox), findsNothing);
    MSXLoading.dismiss();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // 显式要求时展示带底框的 loading。
    MSXLoading.show(showBackground: true);
    await tester.pump();
    expect(find.byType(MSXLogoLoadingBox), findsOneWidget);
  });

  testWidgets('blocking loading absorbs taps and normal loading passes them',
      (tester) async {
    MSXLoading.config(false);
    final loading = EasyLoading.instance;
    final oldIndicator = loading.indicatorWidget;
    final oldAnimationDuration = loading.animationDuration;
    loading
      ..indicatorWidget = const SizedBox(width: 24, height: 24)
      ..animationDuration = Duration.zero;
    addTearDown(() async {
      MSXLoading.dismiss();
      await tester.pumpAndSettle();
      loading
        ..indicatorWidget = oldIndicator
        ..animationDuration = oldAnimationDuration;
    });

    var taps = 0;
    await tester.pumpWidget(MaterialApp(
      builder: EasyLoading.init(),
      home: Scaffold(
        body: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => taps++,
          child: const SizedBox.expand(),
        ),
      ),
    ));
    const point = Offset(10, 10);

    MSXLoading.show(blockTouches: true);
    await tester.pumpAndSettle();
    await tester.tapAt(point);
    await tester.pumpAndSettle();
    expect(taps, 0);
    expect(EasyLoading.isShow, isTrue);
    expect(MSXLoading.interceptor(false, RouteInfo()), isTrue);
    await tester.pumpAndSettle();
    expect(EasyLoading.isShow, isTrue);

    MSXLoading.dismiss();
    await tester.pumpAndSettle();
    await tester.tapAt(point);
    expect(taps, 1);

    MSXLoading.show(dismissOnTap: false);
    await tester.pumpAndSettle();
    await tester.tapAt(point);
    expect(taps, 2);
    expect(EasyLoading.isShow, isTrue);
  });
}
