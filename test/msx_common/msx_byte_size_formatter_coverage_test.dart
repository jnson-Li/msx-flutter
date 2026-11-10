import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_byte_size_formatter.dart';

void main() {
  // 按 UTF-8 字节限制昵称，覆盖 ASCII、多字节中文及光标位置。
  const samples = {'abcd': 'abcd', 'abcde': 'abcd', '中文': '中', 'a中文': 'a中'};
  for (final entry in samples.entries) {
    test('四字节限制输入 ${entry.key}', () {
      final result = MSXByteSizeFormatter(sizeInBytes: 4).formatEditUpdate(
        TextEditingValue.empty,
        TextEditingValue(
            text: entry.key,
            selection: TextSelection.collapsed(offset: entry.key.length)),
      );
      expect(result.text, entry.value);
      expect(utf8.encode(result.text).length, lessThanOrEqualTo(4));
      expect(result.selection.extentOffset, entry.value.length);
    });
  }
  test('未超限或内容不变时返回原输入且不触发截断回调', () {
    var calls = 0;
    final formatter = MSXByteSizeFormatter(
        sizeInBytes: 8, onTruncate: (_, __, ___) => calls++);
    const input = TextEditingValue(text: '中a');
    expect(
        formatter.formatEditUpdate(TextEditingValue.empty, input), same(input));
    expect(formatter.formatEditUpdate(input, input), same(input));
    expect(calls, 0);
  });
  test('截断回调收到完整输入，选择范围在截断文本内时保持范围', () {
    const old = TextEditingValue(text: 'a');
    const input = TextEditingValue(
        text: 'abcde',
        selection: TextSelection(baseOffset: 0, extentOffset: 2));
    TextEditingValue? observed;
    final formatter = MSXByteSizeFormatter(
        sizeInBytes: 4,
        onTruncate: (before, requested, result) {
          expect(before, old);
          expect(requested, input);
          observed = result;
        });
    final result = formatter.formatEditUpdate(old, input);
    expect(result.text, 'abcd');
    expect(result.selection, input.selection);
    expect(observed, result);
  });
  test('零字节配额清空输入，从指定位置截取只保留完整中文', () {
    expect(MSXByteSizeFormatter.truncate('prefix中文', 3, 6), '中');
    expect(MSXByteSizeFormatter.truncate('abc', 0), '');
    expect(MSXByteSizeFormatter.truncate('', 4), '');
    expect(
        MSXByteSizeFormatter(sizeInBytes: 0)
            .formatEditUpdate(
                TextEditingValue.empty, const TextEditingValue(text: 'a'))
            .text,
        '');
  });
}
