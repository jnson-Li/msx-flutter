import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_unit_helper.dart';

void main() {
  test('U-based order book nominal value uses each level price', () {
    expect(
      MSXUnitHelper.depthNominalValue(
        contractCount: 10,
        price: 2000,
        contractSize: 0.01,
        futuresType: MSXFuturesType.uFuturesPerpetual,
      ),
      200,
    );
  });

  test('coin-based order book nominal value uses inverse contract value', () {
    expect(
      MSXUnitHelper.depthNominalValue(
        contractCount: 10,
        price: 2000,
        contractSize: 100,
        futuresType: MSXFuturesType.coinFuturesPerpetual,
      ),
      0.5,
    );
  });

  test('U-based order book cost uses level price and leverage', () {
    expect(
      MSXUnitHelper.depthCostValue(
        contractCount: 10,
        price: 2000,
        contractSize: 0.01,
        leverage: 5,
        futuresType: MSXFuturesType.uFuturesPerpetual,
      ),
      40,
    );
  });

  test('coin-based order book cost is denominated in base coin', () {
    expect(
      MSXUnitHelper.depthCostValue(
        contractCount: 10,
        price: 2000,
        contractSize: 100,
        leverage: 5,
        futuresType: MSXFuturesType.coinFuturesPerpetual,
      ),
      0.1,
    );
  });

  test('contract quantity converts to cost using explicit leverage', () {
    expect(
      MSXUnitHelper.contToCostValue(
        contNum: 10,
        price: 2000,
        futuresSize: 0.01,
        leverage: 5,
        futuresType: MSXFuturesType.uFuturesPerpetual,
      ),
      40,
    );
  });

  test('contract cost conversion returns zero for invalid leverage', () {
    expect(
      MSXUnitHelper.contToCostValue(
        contNum: 10,
        price: 2000,
        futuresSize: 0.01,
        leverage: 0,
        futuresType: MSXFuturesType.uFuturesPerpetual,
      ),
      0,
    );
  });

  test('invalid cost inputs return zero', () {
    expect(
      MSXUnitHelper.depthCostValue(
        contractCount: 10,
        price: 0,
        contractSize: 1,
        leverage: 5,
        futuresType: MSXFuturesType.uFuturesPerpetual,
      ),
      0,
    );
  });
}
