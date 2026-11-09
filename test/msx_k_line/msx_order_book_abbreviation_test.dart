import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_depth_repository.dart';
import 'package:msx/msx_futures/msx_enums.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_share_widgets/msx_futures_ws_helper.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_k_line/msx_order_book_quantity_format.dart';

void main() {
  test('千进位边界、截取及原始十进制精度', () {
    const cases = {
      '0': '0',
      '999.999999999999999999': '999.999999999999999999',
      '1000': '1K',
      '10000': '10K',
      '100000': '100K',
      '999999.999999999999999999': '999.9K',
      '1000000': '1M',
      '100000000': '100M',
      '1000000000': '1B',
      '1099.999999999999999999': '1K',
      '1100': '1.1K',
      '-100000': '-100K',
      'invalid': null,
      'NaN': null,
      'Infinity': null,
    };
    for (final entry in cases.entries) {
      expect(
        formatOrderBookQuantity(entry.key,
            mDecimalSeparator: '.', mGroupingSeparator: ','),
        entry.value,
        reason: entry.key,
      );
    }
    expect(
        formatOrderBookQuantity('123456',
            mDecimalSeparator: ',', mGroupingSeparator: '.'),
        '123,4K');
  });

  for (final chinese in [true, false]) {
    for (final simple in [true, false]) {
      for (final viaWs in [true, false]) {
        test('现货/RWA现货共用入口 中文=$chinese 简体=$simple WS=$viaWs', () async {
          final snapshot = MSX_DepthModel(
            symbol: 'AAPL_USDT',
            bids: {
              '99.2': '99999.999999999999999999',
              '99.1': '0.000000000000000001',
              '98': '1000'
            },
            asks: {
              '100.1': '99999.999999999999999999',
              '100.2': '0.000000000000000001',
              '102': '1000'
            },
          );
          final data = viaWs
              ? MSX_DepthModel(bids: {}, asks: {}).combine(snapshot)
              : snapshot;
          final result = (await MSXDepthProducer.computeDepthData(
            MSXDepthComputeMessage(
              data: data,
              mGroupingSeparator: ',',
              mDecimalSeparator: '.',
              askLevel: 20,
              bidLevel: 20,
              isChineseLang: chinese,
              isChineseSimple: simple,
              pricePrecision: 2,
              amountPrecision: 2,
              depthStep: '1',
              needFormatted: true,
            ),
          ))!;
          for (final side in [
            result.bidFormattedLists!,
            result.askFormattedList!
          ]) {
            expect(side.first.showAmount, '100K');
            expect(side.first.rawAmountDecimal, '100000');
            expect(side.first.amountDecimal, '100000');
            expect(side.last.showAmount, '1K');
            expect(side.last.showTotalAmount, '101K');
          }
          // 合并档位按原始价格计算金额，不能用聚合价或当前行情重算。
          expect(result.bidFormattedLists!.first.showAmountInQuote, '9.9M');
          expect(result.askFormattedList!.first.showAmountInQuote, '10M');
          expect(snapshot.bids['99.2'], '99999.999999999999999999');
        });
      }
    }
  }

  test('合约缩写与本地化回填不经过浮点数，边界不会进位', () async {
    final input = MSXJCDepthComputeMessage(
      marketType: MSXKlineMarketType.uType,
      futuresMarketConfig: MSXFuturesSymbolModel.fromMap({'contractSize': '1'}),
      bids: [MSXDepthItemModel(amountDecimal: '1099.999999999999999999')],
      asks: [MSXDepthItemModel(amount: '1.099,999999999999999999')],
      futuresUnitType: MSXUnitType.cont,
      isChineseLang: true,
      isChineseSimple: true,
      mGroupingSeparator: '.',
      mDecimalSeparator: ',',
    );
    final result = await MSXJCFuturesWSHelper().recalculateDepthAmount(input);
    for (final side in result) {
      final item = (side as List<MSXDepthItemModel>).single;
      expect(item.showAmount, '1K');
      expect(item.amountDecimal, '1099.999999999999999999');
    }
  });

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    for (final unit in [
      MSXUnitType.cont,
      MSXUnitType.amount,
      MSXUnitType.nominalValue,
      MSXUnitType.costValue
    ]) {
      test('$market $unit 面值、价格、杠杆换算后再缩写', () async {
        final input = MSXJCDepthComputeMessage(
          marketType: market,
          currentPrice: null,
          futuresMarketConfig:
              MSXFuturesSymbolModel.fromMap({'contractSize': '0.001'})
                ..baseCoinDisplayPrecision = 8
                ..quoteCoinDisplayPrecision = 4,
          bids: [MSXDepthItemModel(price: '350', amountDecimal: '1000000')],
          asks: [MSXDepthItemModel(price: '350', amountDecimal: '1000000')],
          futuresUnitType: unit,
          bidLeverage: 20,
          askLeverage: 20,
          isChineseLang: true,
          isChineseSimple: false,
          mGroupingSeparator: ',',
          mDecimalSeparator: '.',
        );
        final expected = {
          MSXUnitType.cont: '1M',
          MSXUnitType.amount: '1K',
          MSXUnitType.nominalValue: '350K',
          MSXUnitType.costValue: '17.5K',
        }[unit];
        for (var i = 0; i < 2; i++) {
          final result =
              await MSXJCFuturesWSHelper().recalculateDepthAmount(input);
          for (final side in result) {
            expect(
                (side as List<MSXDepthItemModel>).single.showAmount, expected);
          }
          expect(input.bids.single.amountDecimal, '1000000');
        }
        input.bids.single.price = null;
        final noPrice =
            await MSXJCFuturesWSHelper().recalculateDepthAmount(input);
        expect(
            (noPrice[0] as List<MSXDepthItemModel>).single.showAmount,
            unit == MSXUnitType.cont || unit == MSXUnitType.amount
                ? expected
                : '--');
      });
    }
  }
}
