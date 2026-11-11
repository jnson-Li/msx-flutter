import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_aliyun_captcha_overlay.dart';
import 'package:msx/msx_widgets/msx_logo_loading_indicator.dart';

Future<void> _pump(WidgetTester tester, Brightness brightness) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      home: const Scaffold(body: MSXAliyunCaptchaLoadingView()),
    ),
  );
  await tester.pump(const Duration(milliseconds: 100));
}

/// 取底框的填充色。
Color _boxColor(WidgetTester tester) {
  final box = find.descendant(
    of: find.byType(MSXLogoLoadingBox),
    matching: find.byType(DecoratedBox),
  );
  final decoration = tester.widget<DecoratedBox>(box.first).decoration;
  return (decoration as BoxDecoration).color!;
}

void main() {
  for (final brightness in [Brightness.light, Brightness.dark]) {
    group('验证码加载 loading（$brightness）', () {
      testWidgets('使用带底框的 Logo 动画，不再使用菊花', (tester) async {
        await _pump(tester, brightness);

        expect(find.byType(MSXLogoLoadingBox), findsOneWidget);
        expect(find.byType(MSXLogoLoadingIndicator), findsOneWidget);
        expect(find.byType(CupertinoActivityIndicator), findsNothing);
        expect(tester.getSize(find.byType(MSXLogoLoadingIndicator)),
            const Size(36, 36));
        expect(
            tester.getSize(find.byType(MSXLogoLoadingBox)), const Size(64, 64));
      });

      testWidgets('底框颜色：亮色 #FFFFFF，暗色 #222429', (tester) async {
        await _pump(tester, brightness);

        final expected = brightness == Brightness.light
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF222429);
        expect(_boxColor(tester), expected);
      });

      testWidgets('位于可用区域正中', (tester) async {
        await _pump(tester, brightness);

        final center = tester.getCenter(find.byType(MSXLogoLoadingBox));
        expect(center, tester.getCenter(find.byType(Scaffold)));
      });
    });
  }
}
