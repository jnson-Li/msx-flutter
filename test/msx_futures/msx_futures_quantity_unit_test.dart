import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_adjust_lever_dialog.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';

void main() {
  testWidgets('manual order amount clears an active slider percentage',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: MaterialApp(
        home: Consumer(builder: (context, ref, child) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ),
    ));
    final notifier = kGlobalRef.read(
        futuresStateProvider(type: MSXKlineMarketType.uType).notifier);
    notifier.updateSliderValue(50);
    expect(notifier.state.sliderValue, 50);

    notifier.updateCountInputValue('1');

    expect(notifier.state.countInputValue, '1');
    expect(notifier.state.sliderValue, 0);
  });

  test('leverage input can be cleared and entered as a multi-digit value', () {
    expect(MSX_FuturesAdjustLeverDialogState.parseLeverInput(''), isNull);
    expect(
      MSX_FuturesAdjustLeverDialogState.parseLeverInput('20'),
      Decimal.fromInt(20),
    );
  });

  test('leverage dialog can resolve symbol default before bracket data loads',
      () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'initLeverage': 12,
    });

    expect(
      MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
        symbolM: symbol,
        positionM: null,
        leverList: [],
      ),
      Decimal.fromInt(12),
    );
    expect(
      MSX_FuturesAdjustLeverDialogState.resolveCurrentLeverage(
        symbolM: symbol,
        positionM: null,
        leverList: [
          MSXFuturesLeverageModel(
            maxLeverage: '10',
            maxNominalValue: '1000',
            maintMarginRate: '0.01',
          ),
        ],
      ),
      Decimal.fromInt(10),
    );
  });

  test('margin mode changes are blocked by positions or orders on any symbol',
      () {
    final position = MSXFuturesPositionModel.fromMap({
      'symbol': 'BTCUSDT',
      'positionSide': 'SHORT',
      'positionSize': '0.01',
      'welfareAccount': false,
    });
    final order = MSXFuturesOrderModel.fromMap({
      'symbol': 'ETHUSDT',
      'positionSide': 'SHORT',
      'state': 'NEW',
      'welfareAccount': false,
    });

    expect(
      MSXFuturesDataCenter.hasAnyPositionOrEntrust(
        positions: [position],
        orders: [],
      ),
      isTrue,
    );
    expect(
      MSXFuturesDataCenter.hasAnyPositionOrEntrust(
        positions: [],
        orders: [order],
      ),
      isTrue,
    );
    expect(
      MSXFuturesDataCenter.hasAnyPositionOrEntrust(
        positions: [],
        orders: [
          MSXFuturesOrderModel.fromMap({
            'symbol': 'BTCUSDT',
            'state': 'CANCELED',
            'welfareAccount': false,
          }),
        ],
      ),
      isFalse,
    );
    expect(
      MSXFuturesDataCenter.hasAnyPositionOrEntrust(
        positions: [
          MSXFuturesPositionModel.fromMap({
            'symbol': 'ETHUSDT',
            'positionSize': '0',
            'welfareAccount': false,
          }),
        ],
        orders: [],
      ),
      isFalse,
    );
  });

  test('U futures default to coin amount but can select and restore contracts',
      () {
    for (final type in [MSXKlineMarketType.uType, MSXKlineMarketType.deUType]) {
      expect(MSXFuturesState.init(type).unitType, MSXUnitType.amount);
      final notifier = MSXFuturesSateNotifier(type);
      notifier.updateUnitType(MSXUnitType.cont);
      expect(notifier.state.unitType, MSXUnitType.cont);
      notifier.dispose();
      expect(MSXFuturesState.init(type).unitType, MSXUnitType.amount);
    }
    expect(MSXUnitType.fromInt(1), MSXUnitType.cont);
  });

  test('preserves value modes and coin-margined contract mode', () {
    final notifier = MSXFuturesSateNotifier(MSXKlineMarketType.uType);
    for (final unit in [MSXUnitType.costValue, MSXUnitType.nominalValue]) {
      notifier.updateUnitType(unit);
      expect(notifier.state.unitType, unit);
    }
    notifier.dispose();
    final coinNotifier = MSXFuturesSateNotifier(MSXKlineMarketType.cType);
    coinNotifier.updateUnitType(MSXUnitType.cont);
    expect(coinNotifier.state.unitType, MSXUnitType.cont);
    coinNotifier.dispose();
  });

  test('U futures contract unit converts and submits whole contract quantities',
      () {
    final quantity = MSXUnitConverter.getDecimalZhang(
      unitType: MSXUnitType.cont,
      sideType: MSXLongShortDirection.LONG,
      isUBased: true,
      par: '0.001',
      amounts: '2',
      inputPrice: '60000',
      newestPrice: '60000',
      leverage: BigInt.one,
    );

    expect(quantity, Decimal.fromInt(2));
    expect(MSXFuturesOrderQuantity.serialize(quantity), '2');
    expect(MSXFuturesOrderQuantity.isValid(Decimal.fromInt(2)), isTrue);
    expect(MSXFuturesOrderQuantity.isValid(Decimal.parse('2.1')), isFalse);
  });

  test('contract slider floors to whole contracts and rejects sub-contract size',
      () {
    final belowOneContract = MSXUnitConverter.getSliderZhang(
      maximum: Decimal.parse('0.08781496'),
      percent: 9,
      minimum: Decimal.parse('0.00000001'),
    );
    expect(belowOneContract, Decimal.zero);
    expect(
      MSXUnitConverter.getSliderZhang(
        maximum: Decimal.parse('10.9'),
        percent: 50,
        minimum: Decimal.parse('0.00000001'),
      ),
      Decimal.fromInt(5),
    );
  });

  // 下单接口使用合约张数：BTC 数量必须按合约面值换算后再提交。
  test('BTC amount converts to decimal contract quantity without truncation', () {
    final zhang = MSXUnitConverter.getDecimalZhang(
      unitType: MSXUnitType.amount,
      sideType: MSXLongShortDirection.LONG,
      isUBased: true,
      par: '0.001',
      amounts: '0.055',
      inputPrice: '75994.4',
      newestPrice: '75994.4',
      leverage: BigInt.one,
    );
    expect(zhang, Decimal.fromInt(55));
    expect(
      MSXUnitConverter.normalizeOrderZhang(
        value: zhang,
        minimum: Decimal.parse('0.001'),
      ),
      Decimal.fromInt(55),
    );
  });

  test('fractional minimum quantity never permits fractional contract orders', () {
    final symbol = MSXFuturesSymbolModel.fromMap({})
      ..contractSize = 1
      ..minQty = 0.00000001
      ..quoteCoinDisplayPrecision = 8
      ..baseCoinDisplayPrecision = 8;

    expect(
      MSXUnitConverter.maxDisplayPrecision(
        unitType: MSXUnitType.cont,
        symbol: symbol,
        unitPrecision: 0,
      ),
      8,
    );
    expect(
      MSXUnitConverter.normalizeOrderZhang(
        value: Decimal.parse('0.055'),
        minimum: Decimal.parse('0.00000001'),
      ),
      Decimal.zero,
    );
    expect(
      MSXUnitConverter.normalizeOrderZhang(
        value: Decimal.parse('2.9'),
        minimum: Decimal.parse('0.00000001'),
      ),
      Decimal.fromInt(2),
    );
  });

  test('slider preserves integer-contract minimum and rejects unavailable size',
      () {
    expect(
      MSXUnitConverter.getSliderZhang(
        maximum: Decimal.fromInt(17),
        percent: 9,
        minimum: Decimal.one,
      ),
      Decimal.one,
    );
    expect(
      MSXUnitConverter.getSliderZhang(
        maximum: Decimal.parse('0.000000001'),
        percent: 100,
        minimum: Decimal.parse('0.00000001'),
      ),
      Decimal.zero,
    );
    expect(MSXFuturesOrderQuantity.floor(
        Decimal.parse('0.5'), minQty: Decimal.parse('0.1')), Decimal.zero);
  });

  // 切换交易对后读取各自币种简称，同时验证币数量与接口张数可往返换算。
  test('BTC and ETH units and quantities follow symbol configuration', () {
    final notifier = MSXFuturesSateNotifier(MSXKlineMarketType.uType);
    for (final coin in ['btc', 'eth']) {
      final symbol = MSXFuturesSymbolModel.fromMap({})
        ..baseCoin = coin
        ..quoteCoin = 'usdt'
        ..contractSize = 0.001;
      notifier.updateSymbol(symbol);
      expect(MSXJCFuturesWSHelper.orderBookQuantityUnit(notifier.state.symbolM),
          coin.toUpperCase());
      final amount = MSXUnitConverter.getShowAmounts(
        unitType: notifier.state.unitType,
        isUBased: true,
        zhang: BigInt.from(17),
        par: '0.001',
        price: '30000',
      );
      expect(amount, '0.017');
      expect(
          MSXUnitConverter.getZhang(
            unitType: notifier.state.unitType,
            sideType: MSXLongShortDirection.LONG,
            isUBased: true,
            par: '0.001',
            amounts: amount,
            inputPrice: '30000',
            newestPrice: '30000',
            leverage: BigInt.one,
          ),
          BigInt.from(17));
    }
    expect(
        MSXJCFuturesWSHelper.orderBookQuantityUnit(
            MSXFuturesSymbolModel.fromMap({})),
        '--');
    notifier.dispose();
  });

  test('cost value display divides position notional by its leverage', () {
    final nominalValue = MSXUnitConverter.getShowAmounts(
      unitType: MSXUnitType.nominalValue,
      isUBased: true,
      zhang: BigInt.from(2),
      par: '1',
      price: '2000',
    );
    final costValue = MSXUnitConverter.getShowAmounts(
      unitType: MSXUnitType.costValue,
      isUBased: true,
      zhang: BigInt.from(2),
      par: '1',
      price: '2000',
      lever: 10,
    );

    expect(nominalValue, '4000');
    expect(costValue, '400');
  });

  test('minimum cost value uses contract face, price, and leverage', () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'U_BASED',
      'contractSize': '0.01',
      'minQty': 1,
      'baseCoin': 'eth',
      'quoteCoin': 'usdt',
    });

    expect(
      MSXFuturesQuantityText.minimumCostValue(
        symbol: symbol,
        price: Decimal.fromInt(2000),
        leverage: BigInt.from(20),
      ),
      Decimal.one,
    );
  });

  test('minimum nominal value uses contract face and price without leverage',
      () {
    final symbol = MSXFuturesSymbolModel.fromMap({
      'underlyingType': 'U_BASED',
      'contractSize': '0.01',
      'minQty': 1,
      'baseCoin': 'eth',
      'quoteCoin': 'usdt',
    });

    expect(
      MSXFuturesQuantityText.minimumNominalValue(
        symbol: symbol,
        price: Decimal.fromInt(2000),
      ),
      Decimal.fromInt(20),
    );
  });
}
