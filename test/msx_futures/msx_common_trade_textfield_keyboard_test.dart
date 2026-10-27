import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_widgets/msx_common_trade_textfield_widget.dart';

void main() {
  test('trade numeric input defaults to unsigned decimal keyboard', () {
    final focusNode = FocusNode();
    final controller = TextEditingController();
    final input = MSXCommonTradeTextfieldWidget(
      focusNode: focusNode,
      controller: controller,
    );

    expect(
      input.keyboardType,
      const TextInputType.numberWithOptions(decimal: true),
    );

    focusNode.dispose();
    controller.dispose();
  });
}
