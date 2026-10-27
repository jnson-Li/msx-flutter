import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_futures_close_pop_widget.dart';

void main() {
  test('limit close requires a positive price and accepts grouped input', () {
    for (final text in ['', ' ', '0', '-1', 'invalid']) {
      expect(parseFuturesCloseLimitPrice(text), isNull);
    }
    expect(parseFuturesCloseLimitPrice('0.01').toString(), '0.01');
    expect(parseFuturesCloseLimitPrice(' 1,234.50 ').toString(), '1234.5');
  });
  group('close quantity input upper limit', () {
    test('excess coin, contract and value quantities fill the maximum', () {
      for (final entry in {
        '0.016': '0.015',
        '16': '15',
        '1001.00': '1000.00',
        '9007199254740993': '9007199254740992',
      }.entries) {
        final result = clampFuturesCloseQuantityInput(
          TextEditingValue(text: entry.key),
          entry.value,
        );
        expect(result.text, entry.value);
        expect(result.selection.baseOffset, entry.value.length);
        expect(result.composing, TextRange.empty);
        expect(clampFuturesCloseQuantityInput(result, entry.value), result);
      }
    });

    test('within-limit edits retain text and cursor without rounding or top-up',
        () {
      for (final text in [
        '',
        '0',
        '0.',
        '0.001',
        '0.015',
        '0.0015',
        '-1',
        'invalid'
      ]) {
        final value = TextEditingValue(
          text: text,
          selection: const TextSelection.collapsed(offset: 0),
        );
        expect(clampFuturesCloseQuantityInput(value, '0.015'), same(value));
      }
    });

    test('zero available quantity clears excess without increasing exposure',
        () {
      expect(
        clampFuturesCloseQuantityInput(
          const TextEditingValue(text: '0.001'),
          '0',
        ).text,
        '0',
      );
    });

    test('invalid upper limit leaves input for existing validation', () {
      const value = TextEditingValue(text: '1');
      for (final maximum in ['', 'invalid', '-1']) {
        expect(clampFuturesCloseQuantityInput(value, maximum), same(value));
      }
    });
  });
}
