import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_stocks/msx_model/msx_stock_model.dart';
import 'package:msx/msx_stocks/msx_model/msx_stocks_market_model.dart';
import 'package:msx/msx_stocks/msx_util/msx_stocks_sort_util.dart';

MSXStocksMarketModel _stock(String? symbol, String? value) =>
    MSXStocksMarketModel(MSXSpotMarketConfig(symbol: symbol))
      ..ticker.value =
          MSXStocksTicker24h(close: value, volume: value, changeRate: value);

void main() {
  // 排序只决定行情展示次序，原列表及 ticker 的十进制原文不能被改写。
  for (final type in MSXQuotaSortTypeEnum.values) {
    test('股票排序 ${type.name} 保持来源列表及行情数据', () {
      final high = _stock('B', '2.000000000000000001');
      final low = _stock('A', '-1.2300');
      final missing = _stock(null, null);
      final source = [high, missing, low];
      final sorted = MSXStocksSortUtil.sortLists(type: type, sortList: source);
      final descending = [
        MSXQuotaSortTypeEnum.nameDown,
        MSXQuotaSortTypeEnum.volDown,
        MSXQuotaSortTypeEnum.lastDown,
        MSXQuotaSortTypeEnum.crDown
      ].contains(type);
      final expected = type == MSXQuotaSortTypeEnum.none
          ? source
          : (descending ? [high, low, missing] : [low, high, missing]);
      expect(sorted, orderedEquals(expected));
      expect(sorted, isNot(same(source)));
      expect(source, orderedEquals([high, missing, low]));
      expect(high.ticker.value!.close, '2.000000000000000001');
      expect(low.ticker.value!.changeRate, '-1.2300');
    });
    test('股票排序 ${type.name} 兼容空列表及缺失行情', () {
      expect(MSXStocksSortUtil.sortLists(type: type, sortList: []), isEmpty);
      final first = MSXStocksMarketModel(MSXSpotMarketConfig());
      final second = MSXStocksMarketModel(MSXSpotMarketConfig());
      expect(MSXStocksSortUtil.sortLists(type: type, sortList: [first, second]),
          unorderedEquals([first, second]));
    });
  }
  for (final type in [
    MSXQuotaSortTypeEnum.lastUp,
    MSXQuotaSortTypeEnum.lastDown,
    MSXQuotaSortTypeEnum.volUp,
    MSXQuotaSortTypeEnum.volDown,
    MSXQuotaSortTypeEnum.crUp,
    MSXQuotaSortTypeEnum.crDown
  ]) {
    test('非法数字在 ${type.name} 排到有效行情之后', () {
      final invalid = _stock('INVALID', 'bad');
      final valid = _stock('VALID', '0');
      expect(
          MSXStocksSortUtil.sortLists(type: type, sortList: [invalid, valid]),
          [valid, invalid]);
    });
  }
}
