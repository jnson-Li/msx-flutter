import 'package:flutter/services.dart';

/// 数量超精度时拒绝整次编辑（包括粘贴），避免静默截断成另一笔订单。
class MSXFuturesQuantityFormatter extends TextInputFormatter {
  MSXFuturesQuantityFormatter({
    required this.digits,
    this.onRejected,
    this.allowFractionalInput = false,
  });

  final int digits;
  final VoidCallback? onRejected;
  final bool allowFractionalInput;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;
    // 兼容中文输入法全角标点：全角句点（。U+3002）与全角小数点（．U+FF0E）
    // 归一化为半角小数点，避免 Mac 实体键盘中文输入法下无法输入小数。
    // 全角→半角为 1:1 替换，文本长度不变，光标偏移无需调整。
    final normalizedText = newValue.text
        .replaceAll('。', '.')
        .replaceAll('．', '.');
    final pattern = allowFractionalInput
        ? RegExp(r'^\d*(?:\.\d{0,18})?$')
        : digits == 0
            ? RegExp(r'^\d*$')
            : RegExp('^\\d*(?:\\.\\d{0,$digits})?\$');
    if (pattern.hasMatch(normalizedText)) {
      final normalizedValue = normalizedText == newValue.text
          ? newValue
          : newValue.copyWith(text: normalizedText);
      return _removeRedundantLeadingZeros(normalizedValue);
    }
    onRejected?.call();
    return oldValue;
  }

  // 数量按数值处理，去掉整数部分多余的前导零，避免输入 0500 后仍显示为 0500。
  TextEditingValue _removeRedundantLeadingZeros(TextEditingValue value) {
    final match = RegExp(r'^0+(?=\d)').firstMatch(value.text);
    if (match == null) return value;

    final normalized = value.text.replaceFirst(match[0]!, '');
    final removedCount = match[0]!.length;
    int adjustOffset(int offset) =>
        (offset - removedCount).clamp(0, normalized.length);

    return value.copyWith(
      text: normalized,
      selection: TextSelection(
        baseOffset: adjustOffset(value.selection.baseOffset),
        extentOffset: adjustOffset(value.selection.extentOffset),
        affinity: value.selection.affinity,
        isDirectional: value.selection.isDirectional,
      ),
      composing: TextRange.empty,
    );
  }
}
