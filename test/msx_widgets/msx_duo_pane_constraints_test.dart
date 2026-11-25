import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_widgets/msx_duo_layout.dart';

void main() {
  // 分栏只替换有限宽度，安全区、键盘和无障碍文字比例仍由宿主提供。
  for (final bounded in [true, false]) {
    for (final overrideWidth in [true, false]) {
      testWidgets('面板 bounded=$bounded overrideWidth=$overrideWidth 保持有限尺寸及环境',
          (tester) async {
        const original = MediaQueryData(
          size: Size(950, 670),
          padding: EdgeInsets.only(right: 24),
          viewInsets: EdgeInsets.only(bottom: 300),
          textScaler: TextScaler.linear(1.5),
        );
        MediaQueryData? received;
        final pane = MSXDuoPane(
          overrideWidth: overrideWidth,
          child: Builder(builder: (context) {
            received = MediaQuery.of(context);
            return const SizedBox(width: 100, height: 100);
          }),
        );
        await tester.pumpWidget(Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: original,
            child: Align(
              alignment: Alignment.topLeft,
              child: bounded
                  ? SizedBox(width: 320, child: pane)
                  : SingleChildScrollView(
                      scrollDirection: Axis.horizontal, child: pane),
            ),
          ),
        ));
        expect(received!.size.width,
            bounded && overrideWidth ? 320 : original.size.width);
        expect(received!.size.width.isFinite, isTrue);
        expect(received!.size.height, original.size.height);
        expect(received!.padding, original.padding);
        expect(received!.viewInsets, original.viewInsets);
        expect(received!.textScaler.scale(12), 18);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
