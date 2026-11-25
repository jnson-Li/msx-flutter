import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_duo_trade_layout.dart';
import 'package:msx/msx_widgets/msx_page_spacing.dart';

void main() {
  // 连续更新同一个页面，模拟旋转、分屏和键盘变化，确保间距切换不丢失输入状态。
  testWidgets('消费安全区后仍按左右独立计算，旋转分屏恢复默认且保留输入', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final controller = TextEditingController(text: '123.45');
    addTearDown(controller.dispose);
    final scenarios = [
      const MapEntry(Size(390, 844), EdgeInsets.zero),
      const MapEntry(Size(466, 678), EdgeInsets.only(right: 84)),
      const MapEntry(Size(669, 951), EdgeInsets.only(bottom: 34)),
      const MapEntry(Size(951, 669), EdgeInsets.only(right: 84)),
      const MapEntry(Size(951, 669), EdgeInsets.only(left: 84)),
      const MapEntry(Size(669, 951), EdgeInsets.only(bottom: 34)),
      const MapEntry(Size(844, 466), EdgeInsets.only(left: 64)),
      const MapEntry(Size(1100, 700), EdgeInsets.only(left: 64, right: 84)),
      const MapEntry(Size(550, 700), EdgeInsets.only(right: 84)),
      const MapEntry(Size(550, 700), EdgeInsets.only(left: 64)),
      const MapEntry(Size(390, 844), EdgeInsets.zero),
    ];
    State? inputState;
    for (final scenario in scenarios) {
      final size = scenario.key;
      final safe = scenario.value;
      tester.view.physicalSize = size;
      late EdgeInsets consumed;
      for (final keyboard in [0.0, 240.0]) {
        await tester.pumpWidget(MaterialApp(
          home: MediaQuery(
            data: MediaQueryData(
              size: size,
              padding: safe,
              viewPadding: safe,
              viewInsets: EdgeInsets.only(bottom: keyboard),
            ),
            child: MSXPageSpacingScope(
              child: Scaffold(
                body: SafeArea(
                  child: MSXPageSafeArea(
                    child: Builder(builder: (context) {
                      consumed = MediaQuery.paddingOf(context);
                      return Padding(
                        padding: MSXPageSpacing.horizontal(context,
                            top: 12, bottom: 20),
                        child: SizedBox(
                          key: const ValueKey('content'),
                          width: double.infinity,
                          child: TextField(controller: controller),
                        ),
                      );
                    }),
                  ),
                ),
              ),
            ),
          ),
        ));
        final rect = tester.getRect(find.byKey(const ValueKey('content')));
        expect(consumed.horizontal, 0);
        expect(rect.left, safe.left + (safe.left > 0 ? 8 : 16));
        expect(rect.right, size.width - safe.right - (safe.right > 0 ? 8 : 16));
        expect(rect.top, 12);
        inputState ??= tester.state(find.byType(TextField));
        expect(identical(tester.state(find.byType(TextField)), inputState),
            isTrue);
        expect(controller.text, '123.45');
        expect(tester.takeException(), isNull);
      }
    }
    await tester.pumpWidget(const SizedBox());
  });

  // 覆盖真实公共交易布局，校验宽窄断点、左右表单偏好均使用同一份实际内容宽度。
  testWidgets('普通屏、Duo 外屏内屏及分屏按安全区分配宽度', (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    for (final size in [
      const Size(320, 844),
      const Size(390, 844),
      const Size(430, 844),
      const Size(466, 678),
      const Size(669, 951),
      const Size(951, 669),
      const Size(550, 700),
      const Size(840, 700),
      const Size(900, 700),
      const Size(1200, 800),
    ]) {
      tester.view.physicalSize = size;
      for (final safe in [
        EdgeInsets.zero,
        const EdgeInsets.only(left: 64),
        const EdgeInsets.only(right: 84),
        const EdgeInsets.only(left: 64, right: 84),
      ]) {
        for (final first in [true, false]) {
          await tester.pumpWidget(MaterialApp(
            home: MediaQuery(
              data:
                  MediaQueryData(size: size, padding: safe, viewPadding: safe),
              child: Scaffold(
                body: MSXPageSafeArea(
                  child: MSXDuoTradeLayout(
                    formFirst: first,
                    chartBuilder: (_) => const SizedBox(height: 100),
                    formBuilder: (width) => SizedBox(
                        key: const ValueKey('form'), width: width, height: 100),
                    bookBuilder: (width) => SizedBox(
                        key: const ValueKey('book'), width: width, height: 100),
                  ),
                ),
              ),
            ),
          ));
          final form = tester.getRect(find.byKey(const ValueKey('form')));
          final book = tester.getRect(find.byKey(const ValueKey('book')));
          final left = safe.left + (safe.left > 0 ? 8 : 16);
          final right = size.width - safe.right - (safe.right > 0 ? 8 : 16);
          if (size.width - safe.horizontal < 840) {
            expect(first ? form.left : book.left, left);
            expect(first ? book.right : form.right, right);
            expect(form.width, closeTo((right - left) * 99 / 172, .001));
          } else {
            expect(form.right, right);
            expect(book.left, greaterThan(left));
          }
          expect(tester.takeException(), isNull);
        }
      }
    }
  });
}
