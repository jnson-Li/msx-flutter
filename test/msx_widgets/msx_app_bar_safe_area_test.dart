import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

void main() {
  // 模拟 Duo 外屏非对称安全区，验证导航控件的位置和点击能力；
  // 安全区在同一窗口变化时，导航栏应立即跟随，普通手机只消费系统安全区。
  testWidgets('导航栏按左右安全区独立避让，并响应窗口安全区变化', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(600, 800);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    var backTaps = 0;
    var registerTaps = 0;
    const titleKey = ValueKey('title');
    const actionKey = ValueKey('register');

    Future<void> pumpWithInsets(EdgeInsets padding) async {
      await tester.pumpWidget(MaterialApp(
        home: MediaQuery(
          data: MediaQueryData(
            size: const Size(600, 800),
            padding: padding,
            viewPadding: padding,
          ),
          child: Scaffold(
            appBar: MSXJCAppBar(
              isDark: false,
              titleWidgetCenter: true,
              titleWidget: const Text('欢迎回来', key: titleKey),
              onWillPop: () {
                backTaps++;
                return false;
              },
              actions: [
                TextButton(
                  key: actionKey,
                  style: TextButton.styleFrom(
                    minimumSize: const Size(48, 44),
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  onPressed: () => registerTaps++,
                  child: const Text('注册'),
                ),
              ],
            ),
            body: const SizedBox.expand(),
          ),
        ),
      ));
      await tester.pumpAndSettle();
    }

    for (final padding in [
      const EdgeInsets.only(top: 24, right: 96),
      const EdgeInsets.only(top: 24, left: 72),
      const EdgeInsets.only(top: 24),
    ]) {
      await pumpWithInsets(padding);
      final back = find.byKey(const ValueKey('msx-app-bar-back'));
      final backRect = tester.getRect(back);
      final actionRect = tester.getRect(find.byKey(actionKey));
      final titleRect = tester.getRect(find.byKey(titleKey));
      expect(backRect.left, padding.left);
      expect(actionRect.right, 600 - padding.right - 16);
      expect(titleRect.center.dx, (padding.left + 600 - padding.right) / 2);
      expect(actionRect.top, greaterThanOrEqualTo(padding.top));
      expect(tester.getSize(find.byType(MSXJCAppBar)).height, 44 + padding.top);
      await tester.tap(back);
      await tester.tap(find.byKey(actionKey));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
    expect(backTaps, 3);
    expect(registerTaps, 3);
  });
}
