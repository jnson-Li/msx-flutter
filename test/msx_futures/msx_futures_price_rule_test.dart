import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_price_rule.dart';
import 'package:decimal/decimal.dart';

void main() {
  test('aligns an off-tick price upward to the next valid tick', () {
    expect(
      MSXFuturesPriceRule.alignUp(
        price: Decimal.parse('100.12'),
        tickSize: Decimal.parse('0.05'),
      ),
      Decimal.parse('100.15'),
    );
  });

  test('accepts prices that match both decimal precision and tick grid', () {
    expect(
      MSXFuturesPriceRule.isValid(
        price: Decimal.parse('100.15'),
        tickSize: Decimal.parse('0.05'),
        precision: 2,
      ),
      isTrue,
    );
  });

  test('rejects a price with valid decimal places but invalid tick', () {
    expect(
      MSXFuturesPriceRule.isValid(
        price: Decimal.parse('100.12'),
        tickSize: Decimal.parse('0.05'),
        precision: 2,
      ),
      isFalse,
    );
  });

  test('rejects excess decimal places and missing tick configuration', () {
    expect(
      MSXFuturesPriceRule.isValid(
        price: Decimal.parse('100.125'),
        tickSize: Decimal.parse('0.025'),
        precision: 2,
      ),
      isFalse,
    );
    expect(
      MSXFuturesPriceRule.isValid(
        price: Decimal.parse('100.12'),
        tickSize: Decimal.zero,
        precision: 2,
      ),
      isFalse,
    );
  });
}
