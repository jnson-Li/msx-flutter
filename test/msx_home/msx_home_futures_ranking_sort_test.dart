import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home/msx_model/msx_top_market_repository_new.dart';

void main() {
  // 调用首页合约榜单实际入口；可区分的近似键按升降序排列，同键允许任意顺序，原值不变。
  for (final values in [
    ['0.58', '0.59'],
    ['0.58', '0.580000000000000001'],
    ['0.000000000000000000000000000001', '0.000000000000000000000000000002'],
    ['100000000000000000000000000001', '100000000000000000000000000002'],
    ['-0.580000000000000001', '-0.58'],
    ['0', '0.000000000000000000000000000001'],
  ]) {
    for (final type in [MSXTopType.up, MSXTopType.down]) {
      test('首页合约榜单允许近似排序 ${values.first} ${type.name}', () async {
        final rows = await MSXTopMarketNewRepository.filterContractWith(
          type,
          tickers: [
            MSXTickerModel(symbol: 'low_usdt', changeRate: values.first),
            MSXTickerModel(symbol: 'high_usdt', changeRate: values.last),
          ],
          maxLength: 2,
          mDecimalSeparator: '.',
          mGroupingSeparator: ',',
          futuresUMarketConfigs: {
            for (final symbol in ['low_usdt', 'high_usdt'])
              symbol: MSXFuturesSymbolModel.fromMap({
                'symbol': symbol,
                'isDisplay': true,
                'contractType': 'PERPETUAL',
              }),
          },
        );
        final tied = double.parse(values.first) == double.parse(values.last);
        if (tied) {
          expect(rows.map((row) => row.symbol),
              unorderedEquals(['low_usdt', 'high_usdt']));
        } else {
          expect(
              rows.map((row) => row.symbol),
              type == MSXTopType.up
                  ? ['high_usdt', 'low_usdt']
                  : ['low_usdt', 'high_usdt']);
        }
        expect({for (final row in rows) row.symbol: row.rate},
            {'low_usdt': values.first, 'high_usdt': values.last});
      });
    }
  }

  for (final invalid in ['NaN', 'Infinity', '-Infinity', 'bad', '']) {
    test('非法涨跌幅按零值排序并过滤不可展示合约：$invalid', () async {
      final rows = await MSXTopMarketNewRepository.filterContractWith(
        MSXTopType.up,
        tickers: [
          MSXTickerModel(symbol: 'invalid', changeRate: invalid),
          MSXTickerModel(symbol: 'negative', changeRate: '-0.1'),
          MSXTickerModel(symbol: 'hidden', changeRate: '99'),
          MSXTickerModel(symbol: 'delivery', changeRate: '100'),
        ],
        maxLength: 10,
        mDecimalSeparator: '.',
        mGroupingSeparator: ',',
        futuresUMarketConfigs: {
          for (final symbol in ['invalid', 'negative', 'hidden', 'delivery'])
            symbol: MSXFuturesSymbolModel.fromMap({
              'symbol': symbol,
              'isDisplay': symbol != 'hidden',
              'contractType':
                  symbol == 'delivery' ? 'CURRENT_WEEK' : 'PERPETUAL',
            }),
        },
      );
      expect(rows.map((row) => row.symbol), ['invalid', 'negative']);
    });
  }
}
