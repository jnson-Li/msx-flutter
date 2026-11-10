import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_home_futures/msx_ex/msx_ticker_model_ex.dart';
import 'package:msx/msx_home_futures/msx_models/msx_futures_coin_adl_model.dart';

void main() {
  // WS ticker 转换只搬运协议数据，行情数量与成交额不能互换。
  test('ticker 转合约模型保留全部价格、数量、成交额与涨跌幅', () {
    final source = MSXTickerModel(
        symbol: 'btc_usdt',
        open: '300.0001',
        low: '290.0002',
        high: '350.0003',
        close: '340.0004',
        quantity: '9007199254740993.000000000000000001',
        volume: '123456789.00000001',
        changeRate: '-0.0058');
    final converted = source.toFuturesTickertModel();
    expect([
      converted.s,
      converted.o,
      converted.l,
      converted.h,
      converted.c,
      converted.a,
      converted.v,
      converted.r
    ], [
      'btc_usdt',
      '300.0001',
      '290.0002',
      '350.0003',
      '340.0004',
      '9007199254740993.000000000000000001',
      '123456789.00000001',
      '-0.0058'
    ]);
    expect(source.close, '340.0004');
    expect(converted.isCollection, isFalse);
  });
  test('未返回 ticker 字段不生成有效行情', () {
    final ticker = MSXTickerModel().toFuturesTickertModel();
    expect([
      ticker.s,
      ticker.o,
      ticker.l,
      ticker.h,
      ticker.c,
      ticker.a,
      ticker.v,
      ticker.r
    ], everyElement(''));
  });
  for (final quantile in [0, 1, 4]) {
    test('ADL 多空分位独立解析 $quantile', () {
      final model = MSXJCFuturesCoinAdlModel.fromMap({
        'longQuantile': '$quantile',
        'shortQuantile': 4 - quantile,
        'symbol': 'btc_usdt',
        'welfareAccount': true,
      });
      expect(model.longQuantile, quantile);
      expect(model.shortQuantile, 4 - quantile);
      expect(model.symbol, 'btc_usdt');
      expect(model.welfareAccount, isTrue);
    });
  }
  test('缺失或非法 ADL 分位回退零，不能误标为体验金账户', () {
    final model = MSXJCFuturesCoinAdlModel.fromMap(
        {'longQuantile': 'bad', 'shortQuantile': null});
    expect(model.longQuantile, 0);
    expect(model.shortQuantile, 0);
    expect(model.symbol, '');
    expect(model.welfareAccount, isFalse);
  });
}
