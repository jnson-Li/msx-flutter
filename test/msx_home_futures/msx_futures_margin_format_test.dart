import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_margin_format.dart';

void main() {
  test('risk ratio preserves unavailable data and displays valid percentages', () {
    expect(formatFuturesRiskRate('--'), '--');
    expect(formatFuturesRiskRate(''), '--');
    expect(formatFuturesRiskRate('0'), '0.00%');
    expect(formatFuturesRiskRate('0.050001'), '5.01%');
    expect(formatFuturesRiskRate('1'), '100.00%');
  });

  test('margin omits padding without losing meaningful decimal places', () {
    for (final entry in {
      '0': '0',
      '12.34000000': '12.34',
      '12': '12',
      '0.00000001': '0.00000001',
      '0.000000001': '0.00000001',
      '12.345678901': '12.34567891',
    }.entries) {
      expect(formatFuturesMargin(Decimal.parse(entry.key), precision: 8),
          entry.value);
    }
  });

  test('margin respects settlement precision and rounds upwards', () {
    expect(formatFuturesMargin(Decimal.parse('12.341'), precision: 2), '12.35');
    expect(formatFuturesMargin(Decimal.parse('0.001'), precision: 2), '0.01');
    expect(formatFuturesMargin(Decimal.parse('1.1'), precision: 0), '2');
  });

  test('available balance always displays settlement precision', () {
    for (final entry in {
      '12': '12.0000',
      '12.3': '12.3000',
      '12.3456': '12.3456',
    }.entries) {
      expect(
        formatFuturesAvailableBalance(entry.key, precision: 4),
        entry.value,
      );
    }
    expect(formatFuturesAvailableBalance('--', precision: 4), '--');
    expect(formatFuturesAvailableBalance('12', precision: 2), '12.00');
  });
}
