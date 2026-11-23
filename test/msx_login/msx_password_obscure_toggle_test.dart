import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_widget/msx_auth_password_form.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_center_input_widget.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';

import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();

  authTest('失焦报错后点击眼睛图标：保留密码并切换明文，不因抢焦点导致误清空', (tester) async {
    final focusNode = FocusNode();
    final controller = MSXSecurityCenterInputController();
    addTearDown(focusNode.dispose);
    addTearDown(controller.dispose);

    await pumpAuthPage(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: MSXSecurityCenterInputWidget(
            key: const ValueKey('pwd-input'),
            controller: controller,
            focusNode: focusNode,
            inputType: MSXSecurityCenterInputType.password,
            title: '密码',
            hintText: '请输入密码',
          ),
        ),
      ),
    );

    final textFieldFinder = find.byType(TextField);
    await tester.enterText(textFieldFinder, 'Secret@123');
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    expect(find.byKey(MSXTextFieldWidget.clearButtonKey), findsOneWidget);

    // 模拟提交校验报错或点击登录后的失焦状态，此时清除按钮隐藏，仅展示眼睛图标
    controller.setErrorText('密码错误');
    focusNode.unfocus();
    await tester.pumpAndSettle();

    expect(focusNode.hasFocus, isFalse);
    expect(find.byKey(MSXTextFieldWidget.clearButtonKey), findsNothing);
    expect(find.byKey(MSXTextFieldWidget.obscureButtonKey), findsOneWidget);
    expect(tester.widget<TextField>(textFieldFinder).obscureText, isTrue);

    // 分帧模拟 PointerDown -> Pump -> PointerUp，覆盖 onPointerDown 抢焦点路径
    final eyeCenter =
        tester.getCenter(find.byKey(MSXTextFieldWidget.obscureButtonKey));
    final gesture = await tester.startGesture(eyeCenter);
    await tester.pump();
    await gesture.up();
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(textFieldFinder);
    expect(field.controller?.text, 'Secret@123');
    expect(field.obscureText, isFalse);
    expect(focusNode.hasFocus, isFalse);
  });

  authTest('按下眼睛图标期间即使输入框获焦重建插入清除按钮，Key 隔离确保只切换明文不清空密码', (tester) async {
    final focusNode = FocusNode();
    final controller = MSXSecurityCenterInputController();
    addTearDown(focusNode.dispose);
    addTearDown(controller.dispose);

    await pumpAuthPage(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: MSXSecurityCenterInputWidget(
            controller: controller,
            focusNode: focusNode,
            inputType: MSXSecurityCenterInputType.password,
            title: '密码',
            hintText: '请输入密码',
          ),
        ),
      ),
    );

    final textFieldFinder = find.byType(TextField);
    await tester.enterText(textFieldFinder, 'Secret@123');
    focusNode.unfocus();
    await tester.pumpAndSettle();

    // 在眼睛按钮按下期间主动触发获焦重建，使清除按钮插到下标 0
    final eyeCenter =
        tester.getCenter(find.byKey(MSXTextFieldWidget.obscureButtonKey));
    final gesture = await tester.startGesture(eyeCenter);
    focusNode.requestFocus();
    await tester.pump();
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    expect(find.byKey(MSXTextFieldWidget.clearButtonKey), findsOneWidget);

    await gesture.up();
    await tester.pumpAndSettle();

    final field = tester.widget<TextField>(textFieldFinder);
    expect(field.controller?.text, 'Secret@123');
    expect(field.obscureText, isFalse);
  });

  authTest('注册双密码框聚焦报错时：清除与眼睛保留缓冲间距、扩大纵向热区，点间距不误删，点清除可正常清空', (tester) async {
    await pumpAuthPage(
      tester,
      Scaffold(
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: MSXAuthPasswordForm(onChanged: (_, __) {}),
        ),
      ),
    );

    final confirmWidgetFinder =
        find.byKey(const ValueKey('auth-confirm-password'));
    final confirmTextFieldFinder = find.descendant(
      of: confirmWidgetFinder,
      matching: find.byType(TextField),
    );
    await tester.enterText(
      find.byKey(const ValueKey('auth-new-password')),
      'Password123!',
    );
    await tester.pump();
    await tester.enterText(confirmWidgetFinder, 'Password123?');
    await tester.pumpAndSettle();

    expect(find.text('两次密码输入不一致'), findsOneWidget);

    final clearFinder = find.descendant(
      of: confirmWidgetFinder,
      matching: find.byKey(MSXTextFieldWidget.clearButtonKey),
    );
    final obscureFinder = find.descendant(
      of: confirmWidgetFinder,
      matching: find.byKey(MSXTextFieldWidget.obscureButtonKey),
    );
    final gapFinder = find.descendant(
      of: confirmWidgetFinder,
      matching: find.byKey(MSXTextFieldWidget.suffixGapKey),
    );

    expect(clearFinder, findsOneWidget);
    expect(obscureFinder, findsOneWidget);
    expect(gapFinder, findsOneWidget);

    final clearRect = tester.getRect(clearFinder);
    final obscureRect = tester.getRect(obscureFinder);
    final clearIconRect = tester.getRect(
      find.descendant(of: clearFinder, matching: find.byType(SvgPicture)),
    );
    final obscureIconRect = tester.getRect(
      find.descendant(of: obscureFinder, matching: find.byType(SvgPicture)),
    );
    expect(obscureRect.left - clearRect.right, 4.0);
    expect(obscureIconRect.left - clearIconRect.right, 12.0);
    expect(obscureRect.height, greaterThanOrEqualTo(40.0));

    // 点击清除与眼睛之间的缓冲间隔：不触发清空
    final gapCenter = Offset(
      (clearRect.right + obscureRect.left) / 2,
      obscureRect.center.dy,
    );
    await tester.tapAt(gapCenter);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(confirmTextFieldFinder).controller?.text,
      'Password123?',
    );

    // 点击眼睛上方 10dp 扩展纵向热区：正常切换明文且不清空密码
    await tester.tapAt(obscureRect.center.translate(0, -10));
    await tester.pumpAndSettle();
    final afterEye = tester.widget<TextField>(confirmTextFieldFinder);
    expect(afterEye.obscureText, isFalse);
    expect(afterEye.controller?.text, 'Password123?');

    // 主动点击清除按钮：密码正常清空
    await tester.tap(clearFinder);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(confirmTextFieldFinder).controller?.text,
      isEmpty,
    );
  });

  authTest('点击密码输入框文本区域时仍保留正常获焦行为', (tester) async {
    final focusNode = FocusNode();
    addTearDown(focusNode.dispose);

    await pumpAuthPage(
      tester,
      Scaffold(
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: MSXSecurityCenterInputWidget(
            focusNode: focusNode,
            inputType: MSXSecurityCenterInputType.password,
            title: '密码',
            hintText: '请输入密码',
          ),
        ),
      ),
    );

    expect(focusNode.hasFocus, isFalse);
    final fieldRect = tester.getRect(find.byType(TextField));
    await tester.tapAt(Offset(fieldRect.left + 24, fieldRect.center.dy));
    await tester.pumpAndSettle();

    expect(focusNode.hasFocus, isTrue);
  });
}
