import 'package:decimal/decimal.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_models/msx_position_history_model.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_share.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

Decimal d(String value) => Decimal.parse(value);

void main() {
  group('formatShareProfit 收益展示', () {
    test('正数与零补“+”，负数保留“-”', () {
      expect(formatShareProfit(d('129.12'), scale: 2), '+129.12');
      expect(formatShareProfit(Decimal.zero, scale: 2), '+0.00');
      expect(formatShareProfit(d('-50'), scale: 2), '-50.00');
    });

    test('大额精确展示并带千分位，不经 double 丢失尾数', () {
      expect(
        formatShareProfit(d('123456789012345.6789'), scale: 4),
        '+123,456,789,012,345.6789',
      );
    });

    test('按入口传入的舍入方式处理负数：截断与向下取整结果不同', () {
      expect(formatShareProfit(d('-1.239'), scale: 2), '-1.23');
      expect(
        formatShareProfit(d('-1.239'), scale: 2, mode: MSXRoundingMode.floor),
        '-1.24',
      );
    });
  });

  group('shareRoiPercent / formatShareRoi 收益率', () {
    String roi(String profit, String margin,
            {MSXRoundingMode mode = MSXRoundingMode.truncate}) =>
        formatShareRoi(shareRoiPercent(d(profit), d(margin)), mode: mode);

    test('原始字符串 0.58 按百分比保留两位截断得到 58.00%', () {
      // double 计算 0.58 * 100 = 57.99999999999999，截断会得到 57.99%
      expect(roi('0.58', '1'), '58.00%');
    });

    test('0.3 / 0.1 精确得到 300.00%，不因浮点误差变为 299.99%', () {
      expect(roi('0.3', '0.1'), '300.00%');
      expect(shareRoiPercent(d('0.3'), d('0.1')), d('300'));
    });

    test('保证金为 0 时收益率为 0.00%', () {
      expect(roi('129.12', '0'), '0.00%');
      expect(shareRoiPercent(d('129.12'), Decimal.zero), Decimal.zero);
    });

    test('无限小数按两位截断，负数向下取整', () {
      expect(roi('1', '3'), '33.33%');
      expect(roi('-1', '3'), '-33.33%');
      expect(roi('-1', '3', mode: MSXRoundingMode.floor), '-33.34%');
    });

    test('极小收益截断为 0.00%，向下取整的负极小值为 -0.01%', () {
      expect(roi('0.00000001', '1'), '0.00%');
      expect(roi('-0.00000001', '1', mode: MSXRoundingMode.floor), '-0.01%');
    });

    test('大额收益率精确计算', () {
      expect(roi('123456789012345.67', '1'), '12,345,678,901,234,567.00%');
    });
  });

  group('MSXJCPositionHistoryModel.releaseMargin 精确除法', () {
    final symbol = MSXFuturesSymbolModel.fromMap({'contractSize': '1'});

    MSXJCPositionHistoryModel history({
      required String openPrice,
      required String size,
      required int leverage,
    }) {
      return MSXJCPositionHistoryModel.fromJson({
        'closeOpenPrice': openPrice,
        'closePositionSize': size,
        'startLeverage': leverage,
        'closeProfit': '0',
      });
    }

    test('U 本位保证金 = 开仓价 × 数量 × 面值 / 杠杆，保留全部有效位', () {
      final model =
          history(openPrice: '1234567890.123456789', size: '1', leverage: 1);
      // 经 double 中转会丢失为 1234567890.1234567
      expect(
        model.releaseMargin(
            coinType: MSXKlineMarketType.uType, symbolModel: symbol),
        d('1234567890.123456789'),
      );
    });

    test('U 本位无限小数保留 18 位，后续收益率仍精确', () {
      final model = history(openPrice: '1', size: '1', leverage: 3);
      final margin = model.releaseMargin(
          coinType: MSXKlineMarketType.uType, symbolModel: symbol);
      expect(margin, d('0.333333333333333333'));
    });

    test('币本位保证金 = 数量 × 面值 / (开仓价 × 杠杆)', () {
      final model = history(openPrice: '0.1', size: '3', leverage: 10);
      expect(
        model.releaseMargin(
            coinType: MSXKlineMarketType.cType, symbolModel: symbol),
        d('3'),
      );
    });

    for (final market in [
      MSXKlineMarketType.uType,
      MSXKlineMarketType.rwaFutures,
      MSXKlineMarketType.cType,
    ]) {
      test('${market.name} 高精度面值按原始字符串计算保证金', () {
        final preciseSymbol = MSXFuturesSymbolModel.fromMap({
          'contractSize': '0.1234567890123456789',
        });
        final margin = history(openPrice: '1', size: '1', leverage: 1)
            .releaseMargin(coinType: market, symbolModel: preciseSymbol);
        expect(margin, d('0.1234567890123456789'));
      });
    }

    test('杠杆或开仓价为 0 时保证金为 0', () {
      expect(
        history(openPrice: '0', size: '1', leverage: 10).releaseMargin(
            coinType: MSXKlineMarketType.uType, symbolModel: symbol),
        Decimal.zero,
      );
      expect(
        history(openPrice: '100', size: '1', leverage: 0).releaseMargin(
            coinType: MSXKlineMarketType.uType, symbolModel: symbol),
        Decimal.zero,
      );
    });
  });
}
