import 'package:flutter/services.dart';

class MSXWeb3DecimalTextInputFormatter extends TextInputFormatter {
  final int decimal;
  MSXWeb3DecimalTextInputFormatter({this.decimal = 6});

  @override TextEditingValue formatEditUpdate(
      TextEditingValue oldValue,
      TextEditingValue newValue,
      ) {
    // 使用正则表达式匹配最多6位小数
    final regex = _generateDecimalRegExp(decimal);
    if (regex.hasMatch(newValue.text)) {
      return newValue;
    }
    // 不符合条件则保留旧值
    return oldValue;
  }

  RegExp _generateDecimalRegExp(int decimalDigits) {
    return RegExp(r'^\d*\.?\d{0,' + decimalDigits.toString() + r'}$');
  }
}