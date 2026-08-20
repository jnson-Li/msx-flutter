
import 'package:flutter/services.dart';

class MSXJCFuturesTextInputFormatter extends TextInputFormatter {

  MSXJCFuturesTextInputFormatter({
    required this.maxValue,
  });

  /// 最大值
  final double maxValue;

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {

    if (newValue.text.isEmpty) {
      return newValue;
    }

    final double value = double.tryParse(newValue.text) ?? 0.0;

    if (value > maxValue) {
      return oldValue;
    }

    return newValue;
  }

}

