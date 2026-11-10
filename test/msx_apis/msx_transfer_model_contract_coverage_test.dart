import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_transfer/msx_margin_symbol_model.dart';
import 'package:msx/msx_apis/msx_transfer/msx_transfer_amount_model.dart';

void main() {
  test('现货单币资产保留可用、冻结和总额原文', () {
    final model = MSXSpotSingleAmountModel.fromJson({
      'currency': 'USDT',
      'currencyId': 7,
      'availableAmount': '9007199254740993.000000000000000001',
      'convertBtcAmount': '0.000000000000000001',
      'frozenAmount': '0.000000000000000002',
      'totalAmount': '9007199254740993.000000000000000003',
    });
    expect(model.currency, 'USDT');
    expect(model.currencyId, 7);
    expect(model.availableAmount, '9007199254740993.000000000000000001');
    expect(model.convertBtcAmount, '0.000000000000000001');
    expect(model.frozenAmount, '0.000000000000000002');
    expect(model.totalAmount, '9007199254740993.000000000000000003');
    expect(MSXSpotSingleAmountModel.fromJson({}).availableAmount, isNull);
  });
  // 两个接口的借贷字段契约相同，独立读字段避免同名字段解析错位。
  test('杠杆市场与可借额度响应的币种、精度及风险费率一致', () {
    final json = <String, dynamic>{
      'symbolId': 7,
      'symbol': 'btc_usdt',
      'buyCurrencyId': 8,
      'buyCurrency': 'BTC',
      'sellCurrencyId': 9,
      'sellCurrency': 'USDT',
      'maxLoanAmountBuy': '0.000000000000000001',
      'maxLoanAmountSell': '9007199254740993.000000000000000001',
      'maxLeverage': 20,
      'dailyInterestRate': '0.00000058',
      'liquidationRate': '0.0058',
      'tipsRate': '0.0125',
    };
    final margin = MSXMarginSymbolModel.fromJson(json);
    final futures = MSXUSDTFuturesSingleAmountModel.fromJson(json);
    final expected = json.values.toList();
    expect([
      margin.symbolId,
      margin.symbol,
      margin.buyCurrencyId,
      margin.buyCurrency,
      margin.sellCurrencyId,
      margin.sellCurrency,
      margin.maxLoanAmountBuy,
      margin.maxLoanAmountSell,
      margin.maxLeverage,
      margin.dailyInterestRate,
      margin.liquidationRate,
      margin.tipsRate
    ], expected);
    expect([
      futures.symbolId,
      futures.symbol,
      futures.buyCurrencyId,
      futures.buyCurrency,
      futures.sellCurrencyId,
      futures.sellCurrency,
      futures.maxLoanAmountBuy,
      futures.maxLoanAmountSell,
      futures.maxLeverage,
      futures.dailyInterestRate,
      futures.liquidationRate,
      futures.tipsRate
    ], expected);
  });
  test('缺失借贷响应保持未知，不能生成可借额度', () {
    final margin = MSXMarginSymbolModel.fromJson({});
    final futures = MSXUSDTFuturesSingleAmountModel.fromJson({});
    expect(margin.maxLoanAmountBuy, isNull);
    expect(margin.maxLoanAmountSell, isNull);
    expect(futures.maxLoanAmountBuy, isNull);
    expect(futures.maxLoanAmountSell, isNull);
    expect(margin.maxLeverage, isNull);
    expect(futures.maxLeverage, isNull);
  });
}
