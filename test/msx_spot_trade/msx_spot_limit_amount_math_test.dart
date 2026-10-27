import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_spot_trade/msx_math/msx_spot_limit_amount_math.dart';

void main() {
  group('MSXSpotLimitAmountMath.quantityFromQuote', () {
    test('5 USDT at 2649.81 rounds quantity up to 0.0019', () {
      final quantity = MSXSpotLimitAmountMath.quantityFromQuote(
        quoteAmount: '5',
        price: '2649.81',
        quantityScale: 4,
        tickerSize: 0.0001,
      );

      expect(quantity, '0.0019');
      expect(
        Decimal.parse('2649.81') * Decimal.parse(quantity!),
        greaterThan(Decimal.parse('5')),
      );
    });

    test('keeps exact quantity when no rounding is needed', () {
      expect(
        MSXSpotLimitAmountMath.quantityFromQuote(
          quoteAmount: '5',
          price: '1',
          quantityScale: 4,
          tickerSize: 0.0001,
        ),
        '5',
      );
    });

    test('returns null for zero price', () {
      expect(
        MSXSpotLimitAmountMath.quantityFromQuote(
          quoteAmount: '5',
          price: '0',
          quantityScale: 4,
          tickerSize: 0.0001,
        ),
        isNull,
      );
    });
  });
}
