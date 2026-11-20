import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  // 以固定原始张数验证两侧杠杆、档位价格及重复重算，避免展示金额被再次当作数量。
  MSXJCDepthComputeMessage message({
    bool coinBased = false,
    int? bidLeverage = 10,
    int? askLeverage = 20,
    String? price = '100',
    MSXUnitType unit = MSXUnitType.costValue,
  }) =>
      MSXJCDepthComputeMessage(
        marketType:
            coinBased ? MSXKlineMarketType.cType : MSXKlineMarketType.uType,
        currentPrice: '200',
        futuresMarketConfig:
            MSXFuturesSymbolModel.fromMap({'contractSize': '1'})
              ..quoteCoinDisplayPrecision = 4
              ..baseCoinDisplayPrecision = 8,
        bids: [
          MSXDepthItemModel(price: price, amount: '2', amountDecimal: '2')
        ],
        asks: [
          MSXDepthItemModel(price: price, amount: '2', amountDecimal: '2')
        ],
        futuresUnitType: unit,
        bidLeverage: bidLeverage,
        askLeverage: askLeverage,
        isChineseLang: false,
        isChineseSimple: false,
        mGroupingSeparator: ',',
        mDecimalSeparator: '.',
      );

  Future<List<String?>> values(MSXJCDepthComputeMessage input) async {
    final result = await MSXJCFuturesWSHelper().recalculateDepthAmount(input);
    return [
      for (final side in result)
        (side as List<MSXDepthItemModel>).first.showAmount,
    ];
  }

  test('U cost divides level notional by each side leverage', () async {
    expect(await values(message()), ['20', '10']);
    expect(
        await values(message(unit: MSXUnitType.nominalValue)), ['200', '200']);
    expect(
        await values(message(bidLeverage: 1, askLeverage: 1)), ['200', '200']);
  });

  test('depth amount uses the exact configured face value', () async {
    final input = message(unit: MSXUnitType.amount);
    input.futuresMarketConfig = MSXFuturesSymbolModel.fromMap({
      'contractSize': '1.000000000000000001',
    });
    expect(await values(input),
        ['2.000000000000000002', '2.000000000000000002']);
  });

  test('coin cost divides coin-denominated value by leverage', () async {
    expect(await values(message(coinBased: true)), ['0.002', '0.001']);
  });

  test('invalid level price falls back to latest price', () async {
    for (final price in [null, 'invalid', '0']) {
      expect(await values(message(price: price)), ['40', '20']);
    }
  });

  test('missing or non-positive leverage does not display notional as cost',
      () async {
    for (final leverage in [null, 0, -1]) {
      expect(
          await values(message(bidLeverage: leverage, askLeverage: leverage)),
          ['--', '--']);
    }
  });

  test('leverage changes recalculate original quantity without mutating it',
      () async {
    final input = message();
    expect(await values(input), ['20', '10']);
    expect(await values(input), ['20', '10']);
    expect(input.bids.first.amountDecimal, '2');
    expect(
        await values(message(bidLeverage: 20, askLeverage: 40)), ['10', '5']);
  });
}
