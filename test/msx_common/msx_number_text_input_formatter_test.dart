import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_text-input-formatter/msx_formatter.dart';

void main() {
  group('MSXNumberTextInputFormatter', () {
    test('rejects decimal point when decimalDigits is 0', () {
      final formatter = MSXNumberTextInputFormatter(decimalDigits: 0);

      final result = formatter.formatEditUpdate(
        const TextEditingValue(text: '1'),
        const TextEditingValue(text: '1.'),
      );

      expect(result.text, '1');
    });

    test('allows decimal point when decimalDigits is greater than 0', () {
      final formatter = MSXNumberTextInputFormatter(
        decimalDigits: 6,
        decimalSeparator: '.',
        groupSeparator: ',',
      );

      final result = formatter.formatEditUpdate(
        const TextEditingValue(text: '1'),
        const TextEditingValue(text: '1.'),
      );

      expect(result.text, '1.');
    });

    test('rejects dot when device locale uses dot as grouping separator', () {
      final formatter = MSXNumberTextInputFormatter(
        decimalDigits: 6,
        decimalSeparator: ',',
        groupSeparator: '.',
      );

      final result = formatter.formatEditUpdate(
        const TextEditingValue(text: '1'),
        const TextEditingValue(text: '1.'),
      );

      expect(result.text, '1');
    });
  });
}
