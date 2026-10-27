import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';

void main() {
  group('msxDecimalDigitsFromTickSize', () {
    test('returns 0 for null or integer tick size', () {
      expect(msxDecimalDigitsFromTickSize(null), 0);
      expect(msxDecimalDigitsFromTickSize(0), 0);
      expect(msxDecimalDigitsFromTickSize(1), 0);
    });

    test('counts decimals from fractional tick size', () {
      expect(msxDecimalDigitsFromTickSize(0.00001), 5);
      expect(msxDecimalDigitsFromTickSize(0.01), 2);
    });
  });

  group('MSXSpotMarketConfig.quantityInputDecimalDigits', () {
    test('uses quantityPrecision when it is greater than 0', () {
      final config = MSXSpotMarketConfig(
        quantityPrecision: 6,
        baseCurrencyPrecision: 8,
      );

      expect(config.quantityInputDecimalDigits(tickerSize: 0.01), 6);
    });

    test('does not treat quantityPrecision 0 as integer-only', () {
      final config = MSXSpotMarketConfig(
        quantityPrecision: 0,
        baseCurrencyPrecision: 8,
      );

      expect(config.quantityInputDecimalDigits(), 8);
    });

    test('falls back to tick size when precision fields are unset', () {
      final config = MSXSpotMarketConfig(quantityPrecision: 0);

      expect(config.quantityInputDecimalDigits(tickerSize: 0.00001), 5);
    });

    test('falls back to default when no precision source exists', () {
      final config = MSXSpotMarketConfig();

      expect(config.quantityInputDecimalDigits(), 16);
    });
  });

  group('MSXSpotMarketConfig.turnoverDecimalDigits', () {
    test('adds price precision and quantity precision', () {
      final config = MSXSpotMarketConfig(
        pricePrecision: 2,
        quantityPrecision: 6,
        quoteCurrencyPrecision: 4,
      );

      expect(config.turnoverDecimalDigits(), 8);
    });

    test('treats a missing side as zero', () {
      final config = MSXSpotMarketConfig(pricePrecision: 2);

      expect(config.turnoverDecimalDigits(), 2);
    });

    test('keeps a configured zero instead of the fallback', () {
      final config = MSXSpotMarketConfig(
        pricePrecision: 0,
        quantityPrecision: 4,
      );

      expect(config.turnoverDecimalDigits(), 4);
    });

    test('uses fallback when both precisions are unset', () {
      final config = MSXSpotMarketConfig(quoteCurrencyPrecision: 8);

      expect(config.turnoverDecimalDigits(), 16);
      expect(config.turnoverDecimalDigits(fallback: 18), 18);
    });
  });
}
