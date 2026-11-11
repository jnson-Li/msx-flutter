import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_invitation/msx_partner_console/common/msx_console_form_sheet.dart';
import 'package:msx/msx_widgets/msx_button.dart';

/// 浮层里的输入框是 MSXConsoleFilterInput，内部 TextField 才能输入。
Finder promotionField(Key key) =>
    find.descendant(of: find.byKey(key), matching: find.byType(TextField));

/// 表单浮层底部的确认按钮，用于断言是否可提交。
MSXGeneralButton promotionConfirmButton(WidgetTester tester) => tester.widget(
      find.descendant(
        of: find.byKey(MSXConsoleFormSheet.confirmKey),
        matching: find.byType(MSXGeneralButton),
      ),
    );

/// 滚动到目标控件可见并等待动画结束。
Future<void> promotionScrollTo(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
}
