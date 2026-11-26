import 'package:device_info_plus/device_info_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'package:msx/msx_common/msx_device_info_util.dart';
import 'package:msx/msx_common/msx_textfield_widget.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';

import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();

  _iosAuthTest('登录页的完成工具栏跟随 Duo 窗口和软件键盘', (tester) async {
    addTearDown(tester.view.resetViewInsets);

    await pumpAuthPage(
      tester,
      MSXLoginPage(
        loginRepository: FakeLoginRepository(),
        securityService: FakeSecurityRepository(),
        challengeService: FakeChallenge(),
      ),
    );
    tester.view.physicalSize = const Size(669, 951);
    await tester.pump();

    final email = find.byType(TextField).first;
    final focusNode = tester.widget<TextField>(email).focusNode!;
    final done = find.text('完成');
    await tester.tap(email);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    expect(done, findsNothing);

    tester.view.viewInsets = const FakeViewPadding(bottom: 340);
    await tester.pump();
    expect(done, findsOneWidget);
    expect(tester.getCenter(done).dy, closeTo(951 - 340 - 22.5, 8));
    final expandedButtonX = tester.getCenter(done).dx;

    tester.view.physicalSize = const Size(466, 678);
    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pump();
    expect(focusNode.hasFocus, isTrue);
    expect(done, findsOneWidget);
    expect(tester.getCenter(done).dx, closeTo(expandedButtonX - 203, 1));
    expect(tester.getCenter(done).dy, closeTo(678 - 280 - 22.5, 8));

    tester.view.viewInsets = const FakeViewPadding();
    await tester.pump();
    expect(done, findsNothing);
    expect(focusNode.hasFocus, isTrue);

    tester.view.viewInsets = const FakeViewPadding(bottom: 280);
    await tester.pump();
    await tester.tap(done);
    await tester.pump();
    expect(focusNode.hasFocus, isFalse);
    expect(done, findsNothing);
  });

  _iosAuthTest('普通手机上窄内容区的完成按钮距窗口右边缘 20', (tester) async {
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);

    final fieldEntry = OverlayEntry(
      builder: (_) => const MSXTextFieldWidget(
        keyboardType: TextInputType.emailAddress,
      ),
    );
    await pumpAuthPage(
      tester,
      Scaffold(
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: 250,
            height: 90,
            child: Overlay(initialEntries: [fieldEntry]),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    tester.view.viewPadding = const FakeViewPadding(right: 12);
    tester.view.padding = const FakeViewPadding(right: 12);
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pump();

    final done = find.text('完成');
    expect(done, findsOneWidget);
    expect(tester.getTopRight(done).dx, closeTo(390 - 20, 0.1));
    expect(tester.getCenter(done).dy, closeTo(844 - 300 - 22.5, 8));

    tester.view.physicalSize = const Size(844, 390);
    tester.view.viewPadding = const FakeViewPadding(right: 47);
    tester.view.padding = const FakeViewPadding(right: 47);
    tester.view.viewInsets = const FakeViewPadding(bottom: 151);
    await tester.pump();
    expect(tester.getTopRight(done).dx, closeTo(844 - 47 - 20, 0.1));
    await tester.tap(done);
    await tester.pump();
    expect(done, findsNothing);
  });

  _iosAuthTest('Duo 外屏和横向内屏的交易数字键盘完成按钮距右边缘 20', (tester) async {
    addTearDown(tester.view.resetViewInsets);
    addTearDown(tester.view.resetViewPadding);
    addTearDown(tester.view.resetPadding);
    final deviceInfo = MSXDeviceInfoUtil();
    final previousDevice = deviceInfo.deviceInfo;
    addTearDown(() => deviceInfo.deviceInfo = previousDevice);
    deviceInfo.deviceInfo = IosDeviceInfo.fromMap({
      'name': 'iPhone Duo',
      'systemName': 'iOS',
      'systemVersion': '27.2',
      'model': 'iPhone',
      'localizedModel': 'iPhone',
      'isPhysicalDevice': 'false',
      'utsname': {
        'sysname': 'Darwin',
        'nodename': '',
        'release': '',
        'version': '',
        'machine': 'iPhone19,4',
      },
    });
    final focusNode = FocusNode();
    final controller = TextEditingController();
    addTearDown(focusNode.dispose);
    addTearDown(controller.dispose);

    await pumpAuthPage(
      tester,
      ProviderScope(
        child: Scaffold(
          body: SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: SizedBox(
                width: 200,
                child: MSXCommonTradeTextfieldWidget(
                  focusNode: focusNode,
                  controller: controller,
                  topText: '数量(BTC)',
                ),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(TextField));
    const poses = [
      MapEntry(Size(466, 678), 268.0),
      MapEntry(Size(951, 669), 251.0),
    ];
    final done = find.text('完成');
    for (final pose in poses) {
      final size = pose.key;
      final keyboardHeight = pose.value;
      tester.view.physicalSize = size;
      tester.view.viewPadding = const FakeViewPadding(right: 84);
      tester.view.padding = const FakeViewPadding(right: 84);
      tester.view.viewInsets = FakeViewPadding(bottom: keyboardHeight);
      await tester.pump(const Duration(milliseconds: 300));

      expect(focusNode.hasFocus, isTrue);
      expect(done.hitTestable(), findsOneWidget);
      expect(tester.getTopRight(done).dx, closeTo(size.width - 20, 0.1));
      expect(
        tester.getCenter(done).dy,
        closeTo(size.height - keyboardHeight - 22.5, 8),
      );
    }

    await tester.tap(done);
    await tester.pump(const Duration(milliseconds: 300));
    expect(focusNode.hasFocus, isFalse);
    expect(done, findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

void _iosAuthTest(
    String description, Future<void> Function(WidgetTester) body) {
  authTest(description, (tester) async {
    final previous = debugDefaultTargetPlatformOverride;
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    try {
      await body(tester);
    } finally {
      debugDefaultTargetPlatformOverride = previous;
    }
  });
}
