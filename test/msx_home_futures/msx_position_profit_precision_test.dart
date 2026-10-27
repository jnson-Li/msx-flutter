import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_position_profit_precision.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  group('futuresPositionProfitPrecision', () {
    test('uses quote currency precision for RWA futures', () {
      expect(
        futuresPositionProfitPrecision(
          market: MSXKlineMarketType.rwaFutures,
          quotePrecision: 2,
          basePrecision: 8,
        ),
        2,
      );
    });

    test('keeps coin-margined futures on base currency precision', () {
      expect(
        futuresPositionProfitPrecision(
          market: MSXKlineMarketType.cType,
          quotePrecision: 2,
          basePrecision: 8,
        ),
        8,
      );
    });

    test('returns no precision for unsupported markets', () {
      expect(
        futuresPositionProfitPrecision(
          market: MSXKlineMarketType.spot,
          quotePrecision: 2,
          basePrecision: 8,
        ),
        isNull,
      );
    });
  });
}
