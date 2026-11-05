import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_dialog/msx_futures_dialog_data.dart';

void main() {
  MSXFuturesSymbolModel symbol({String face = '0.001'}) =>
      MSXFuturesSymbolModel.fromMap({
        'symbol': 'aapl_usdt',
        'baseCoin': 'aapl',
        'quoteCoin': 'usdt',
        'underlyingType': 'U_BASED',
        'contractType': 'PERPETUAL',
        'contractSize': face,
        'minQty': '1',
      });

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('${market.name} 使用交易状态配置，不依赖另一个仓库已经加载', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final config = symbol();
      container
          .read(futuresStateProvider(type: market).notifier)
          .updateAllSymbolList([config]);
      final emptyRepository =
          MSXFuturesMarketDataRepository(loader: (_) async => []);
      final result = futuresDialogSymbol(
          container.read(futuresStateProvider(type: market)), 'AAPL_USDT',
          repository: emptyRepository);
      expect(result, same(config));
      expect(result!.contractType, 'PERPETUAL');
      expect(result.contractSizeString, '0.001');
    });

    test('${market.name} 四种单位回填再反算使用实际杠杆，币数量不依赖行情', () {
      final expected = {
        MSXUnitType.cont: '1000',
        MSXUnitType.amount: '1',
        MSXUnitType.nominalValue: '350',
        MSXUnitType.costValue: '17.5',
      };
      for (final unit in MSXUnitType.values) {
        final text = futuresDialogQuantity(
            symbol: symbol(),
            unit: unit,
            contracts: '1000',
            price: '350',
            leverage: 20,
            digits: 8);
        expect(Decimal.parse(text), Decimal.parse(expected[unit]!));
        final contracts = MSXUnitConverter.getDecimalZhang(
            unitType: unit,
            sideType: MSXLongShortDirection.LONG,
            isUBased: true,
            par: '0.001',
            amounts: text,
            inputPrice: '350',
            newestPrice: '350',
            leverage: BigInt.from(20));
        expect(contracts, Decimal.fromInt(1000));
      }
      expect(
          Decimal.parse(futuresDialogQuantity(
              symbol: symbol(),
              unit: MSXUnitType.amount,
              contracts: '1000',
              price: '',
              leverage: 20,
              digits: 8)),
          Decimal.one);
      expect(
          futuresDialogQuantity(
              symbol: symbol(),
              unit: MSXUnitType.costValue,
              contracts: '1000',
              price: '',
              leverage: 20,
              digits: 8),
          isEmpty);
      expect(
          futuresDialogQuantity(
              symbol: symbol(),
              unit: MSXUnitType.costValue,
              contracts: '1000',
              price: '350',
              leverage: 0,
              digits: 8),
          isEmpty);
    });
  }

  test('面值从原始十进制字符串保留精度，极小数和大额回填不经 double', () {
    final config = symbol(face: '0.000000000000000000123456789');
    expect(config.contractSizeString, '0.000000000000000000123456789');
    expect(
        futuresDialogQuantity(
            symbol: config,
            unit: MSXUnitType.amount,
            contracts: '1000000000000000000000',
            price: '',
            leverage: 20,
            digits: 9),
        '123.456789000');
  });

  test('缺失、零及非法行情统一显示未知，大小写不同的标记价仍按同一币对读取', () {
    for (final price in <String?>[null, '', '0', '-1', 'invalid']) {
      expect(futuresDialogPriceText(price, 2), '--');
    }
    expect(futuresDialogPriceText('350.25', 2), '350.25');
    final mark =
        MSXFuturesPriceModel.fromMap({'s': 'AAPL_USDT', 'p': '350.25'});
    expect(futuresDialogPrice({'AAPL_USDT': mark}, 'aapl_usdt'), same(mark));
    expect(futuresDialogPrice({'AAPL_USDT': mark}, 'btc_usdt'), isNull);
  });
}
