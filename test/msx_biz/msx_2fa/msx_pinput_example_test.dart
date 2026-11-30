import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_pinput_example.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_code_form.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:pinput/pinput.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  Widget buildTestHost({required double containerWidth, Key? key}) {
    return MaterialApp(
      locale: const Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(
        body: Center(
          child: SizedBox(
            width: containerWidth,
            child: MSXPinputExample(key: key),
          ),
        ),
      ),
    );
  }

  group('MSXPinputExample 宽度自适应与两端对齐验证', () {
    testWidgets('在 iPhone 15/16 宽度(361)下，整组输入框自适应撑满容器并两端对齐', (tester) async {
      const containerWidth = 361.0;
      await tester.pumpWidget(buildTestHost(containerWidth: containerWidth));
      await tester.pump();

      final pinputFinder = find.byType(Pinput);
      expect(pinputFinder, findsOneWidget);

      final pinputRenderBox = tester.renderObject(pinputFinder) as RenderBox;
      final pinputTopLeft = pinputRenderBox.localToGlobal(Offset.zero);
      final pinputSize = pinputRenderBox.size;

      // 验证 Pinput 整体宽度与容器宽度 361 完全一致
      expect(pinputSize.width, closeTo(containerWidth, 0.01));

      // 验证第 1 个格子左边缘贴齐左边界，第 6 个格子右边缘贴齐右边界
      final pinItemFinders = find.descendant(
        of: pinputFinder,
        matching: find.byType(AnimatedContainer),
      );
      expect(pinItemFinders, findsNWidgets(6));

      final firstBox = tester.renderObject(pinItemFinders.first) as RenderBox;
      final lastBox = tester.renderObject(pinItemFinders.last) as RenderBox;
      final firstTopLeft = firstBox.localToGlobal(Offset.zero);
      final lastTopLeft = lastBox.localToGlobal(Offset.zero);

      expect(firstTopLeft.dx, closeTo(pinputTopLeft.dx, 0.01));
      expect(lastTopLeft.dx + lastBox.size.width,
          closeTo(pinputTopLeft.dx + containerWidth, 0.01));
    });

    testWidgets('在 iPhone Pro Max 宽度(398)下，整组输入框自适应撑满容器并两端对齐', (tester) async {
      const containerWidth = 398.0;
      await tester.pumpWidget(buildTestHost(containerWidth: containerWidth));
      await tester.pump();

      final pinputFinder = find.byType(Pinput);
      final pinputRenderBox = tester.renderObject(pinputFinder) as RenderBox;
      final pinputTopLeft = pinputRenderBox.localToGlobal(Offset.zero);
      final pinputSize = pinputRenderBox.size;

      expect(pinputSize.width, closeTo(containerWidth, 0.01));

      final pinItemFinders = find.descendant(
        of: pinputFinder,
        matching: find.byType(AnimatedContainer),
      );
      expect(pinItemFinders, findsNWidgets(6));

      final firstBox = tester.renderObject(pinItemFinders.first) as RenderBox;
      final lastBox = tester.renderObject(pinItemFinders.last) as RenderBox;
      final firstTopLeft = firstBox.localToGlobal(Offset.zero);
      final lastTopLeft = lastBox.localToGlobal(Offset.zero);

      expect(firstTopLeft.dx, closeTo(pinputTopLeft.dx, 0.01));
      expect(lastTopLeft.dx + lastBox.size.width,
          closeTo(pinputTopLeft.dx + containerWidth, 0.01));
    });

    testWidgets('在 iPhone SE 宽度(343)下，整组输入框自适应撑满容器并两端对齐', (tester) async {
      const containerWidth = 343.0;
      await tester.pumpWidget(buildTestHost(containerWidth: containerWidth));
      await tester.pump();

      final pinputFinder = find.byType(Pinput);
      final pinputRenderBox = tester.renderObject(pinputFinder) as RenderBox;
      final pinputTopLeft = pinputRenderBox.localToGlobal(Offset.zero);

      expect(pinputRenderBox.size.width, closeTo(containerWidth, 0.01));

      final pinItemFinders = find.descendant(
        of: pinputFinder,
        matching: find.byType(AnimatedContainer),
      );
      final firstBox = tester.renderObject(pinItemFinders.first) as RenderBox;
      final lastBox = tester.renderObject(pinItemFinders.last) as RenderBox;

      expect(firstBox.localToGlobal(Offset.zero).dx,
          closeTo(pinputTopLeft.dx, 0.01));
      expect(lastBox.localToGlobal(Offset.zero).dx + lastBox.size.width,
          closeTo(pinputTopLeft.dx + containerWidth, 0.01));
    });

    testWidgets('在极窄屏幕(240)下，输入框单格宽度自适应缩小无溢出', (tester) async {
      const containerWidth = 240.0;
      await tester.pumpWidget(buildTestHost(containerWidth: containerWidth));
      await tester.pump();

      expect(tester.takeException(), isNull);
      final pinputFinder = find.byType(Pinput);
      final pinputRenderBox = tester.renderObject(pinputFinder) as RenderBox;
      expect(pinputRenderBox.size.width, closeTo(containerWidth, 0.01));
    });

    testWidgets('pasteFromButton 和 cleanAllCode 能正确填充和清空验证码', (tester) async {
      final pinKey = GlobalKey<MSXPinputExampleState>();
      String? completedCode;
      String? changedCode;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 358,
              child: MSXPinputExample(
                key: pinKey,
                onCompleted: (val) => completedCode = val,
                onChanage: (val) => changedCode = val,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 测试外部通过按钮粘贴
      pinKey.currentState?.pasteFromButton('123456');
      await tester.pump();

      expect(changedCode, '123456');
      expect(completedCode, '123456');

      // 测试外部清空
      pinKey.currentState?.cleanAllCode();
      await tester.pump();

      expect(pinKey.currentState?.pinController.text, '');
    });

    testWidgets('在登录/注册表单 MSXAuthCodeForm 中，输入框左右两端与下方下一步按钮完全对齐',
        (tester) async {
      const containerWidth = 361.0; // 模拟 iPhone 15/16 页面可用宽度 (393 - 32)
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(
            body: Center(
              child: SizedBox(
                width: containerWidth,
                child: MSXAuthCodeForm(
                  onSubmit: (_) async {},
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      // 获取 Pinput 和 MSXCommonButton（下一步按钮）的渲染对象
      final pinputFinder = find.byType(Pinput);
      final buttonFinder = find.byType(MSXCommonButton);

      expect(pinputFinder, findsOneWidget);
      expect(buttonFinder, findsOneWidget);

      final pinputBox = tester.renderObject(pinputFinder) as RenderBox;
      final buttonBox = tester.renderObject(buttonFinder) as RenderBox;

      final pinputTopLeft = pinputBox.localToGlobal(Offset.zero);
      final buttonTopLeft = buttonBox.localToGlobal(Offset.zero);

      // 验证左边缘对齐：输入框左端与按钮左端 X 坐标严格一致
      expect(pinputTopLeft.dx, closeTo(buttonTopLeft.dx, 0.01));

      // 验证右边缘对齐：输入框右端与按钮右端 X 坐标严格一致
      final pinputRight = pinputTopLeft.dx + pinputBox.size.width;
      final buttonRight = buttonTopLeft.dx + buttonBox.size.width;
      expect(pinputRight, closeTo(buttonRight, 0.01));
      expect(buttonBox.size.width, closeTo(containerWidth, 0.01));
    });

    for (final isDark in [false, true]) {
      testWidgets(
        'MSXPinputExample 默认背景色在 ${isDark ? "dark 为 #2B2E33" : "light 为 #F2F4F6"}',
        (tester) async {
          await tester.pumpWidget(
            MSXAppTheme(
              theme: isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
              child: MaterialApp(
                locale: const Locale('en'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales,
                home: const Scaffold(
                  body: Center(
                    child: SizedBox(
                      width: 358,
                      child: MSXPinputExample(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pump();

          final pinItem = tester.widget<AnimatedContainer>(
            find
                .descendant(
                  of: find.byType(Pinput),
                  matching: find.byType(AnimatedContainer),
                )
                .first,
          );
          final decoration = pinItem.decoration! as BoxDecoration;
          expect(
            decoration.color,
            isDark ? const Color(0xFF2B2E33) : const Color(0xFFF2F4F6),
          );
        },
      );
    }
  });
}
