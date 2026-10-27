import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_common/msx_toast.dart';

void main() {
  // 在真实 Overlay 中覆盖窄屏、大字体及各类 toast，确保长标题和副标题不越界。
  for (final width in [320.0, 390.0]) {
    for (final scale in [1.0, 2.0]) {
      for (final type in XCMToastType.values) {
        testWidgets('toast wraps at $width scale $scale type $type',
            (tester) async {
          tester.view.physicalSize = Size(width, 1000);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          await tester.pumpWidget(MaterialApp(
            navigatorKey: Global.navigatorKey,
            // 与应用一致，在 Navigator 上方提供 Overlay，供全局 toast 使用。
            builder: (context, child) => Overlay(initialEntries: [OverlayEntry(builder: (_) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(scale)),
              child: child!,
            ))]),
            home: const Scaffold(),
          ));
          const title =
              '密码输入错误，请检查后重新输入。Password verification failed, please try again.';
          const subtitle = '/fixture/long/subtitle/for/toast/layout/regression';
          switch (type) {
            case XCMToastType.message:
              XCMToast.message(title, subtitle: subtitle);
              break;
            case XCMToastType.success:
              XCMToast.success(title, subtitle: subtitle);
              break;
            case XCMToastType.error:
              XCMToast.error(title, subtitle: subtitle);
              break;
            case XCMToastType.warning:
              XCMToast.warning(title, subtitle: subtitle);
              break;
          }
          await tester.pump();
          expect(find.text(title), findsOneWidget);
          expect(find.text(subtitle), findsOneWidget);
          expect(tester.takeException(), isNull);
          final textBounds = tester.getRect(find.text(title));
          expect(textBounds.left, greaterThanOrEqualTo(24));
          expect(textBounds.right, lessThanOrEqualTo(width - 24));
          await tester.pump(const Duration(seconds: 3));
          expect(find.text(title), findsNothing);
        });
      }
    }
  }
}
