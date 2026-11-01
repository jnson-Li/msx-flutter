import 'package:back_button_interceptor/back_button_interceptor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_loading.dart';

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
}
