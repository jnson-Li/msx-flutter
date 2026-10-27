import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

void main() {
  test('U-based PnL precision follows quote currency precision', () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'U_BASED',
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 6,
    });

    expect(symbol.coinPrecision, 2);
  });

  test('coin-based PnL precision follows base settlement currency precision',
      () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'C_BASED',
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 6,
    });

    expect(symbol.coinPrecision, 6);
  });
}
