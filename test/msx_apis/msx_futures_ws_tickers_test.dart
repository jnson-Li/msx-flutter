import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_assist_price_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_ticker_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_quota_repo.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

/// 合约行情 WS 合并。折算价格由测试替身返回，不读取缓存，也不访问网络。

class _ConvertPrices implements MSXAssistPriceRepository {
  @override
  String? calculateConvertPriceSting({
    required String coin,
    required String amount,
    String? fiat,
    bool isNeedGroupSeparator = true,
  }) =>
      '$coin|$amount|${fiat ?? ''}';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

MSXFuturesQuotaListBean _row(
  String symbol, {
  int? pricePrecision,
  String? close,
  String quote = 'usdt',
}) {
  return MSXFuturesQuotaListBean(
    symbol: symbol,
    quoteCurrency: quote,
    close: close,
    pricePrecision: pricePrecision,
    isOptional: true,
    deliveryDate: 0,
    labels: const [],
  );
}

MSXTickerModel _ticker(
  String symbol, {
  String? close,
  String? changeRate,
  String? volume,
}) {
  return MSXTickerModel(
    symbol: symbol,
    close: close,
    changeRate: changeRate,
    volume: volume,
  );
}

void main() {
  final repo = MSXFuturesQuotaRepo(assistPriceRepository: _ConvertPrices());

  test('命中行情保留超额小数并补齐精度，涨跌幅带符号和百分号，未命中交易对不变', () async {
    final page = [
      _row('btc_usdt', pricePrecision: 2),
      _row('eth_usdt', close: '9'),
      _row('sol_usdt', pricePrecision: 4),
      _row('xrp_usdt', pricePrecision: 0),
    ];

    final updated = await repo.dealWsTickersDatas(
      [
        _ticker('BTC-USDT',
            close: '1234.56789', changeRate: '0.58', volume: '10'),
        _ticker('DOGE-USDT', close: '1', changeRate: '0.1'),
        _ticker('sol_usdt', close: '0.5', changeRate: '-0.015', volume: '2'),
        _ticker('xrp_usdt', close: '1000', changeRate: '0.58199', volume: '3'),
      ],
      page,
    );

    final rows = updated!;
    final btc = rows[0];
    final eth = rows[1];
    final sol = rows[2];
    final xrp = rows[3];

    expect(rows.map((item) => item.symbol), [
      'btc_usdt',
      'eth_usdt',
      'sol_usdt',
      'xrp_usdt',
    ]);
    // 价格精度只补足小数位，超出的小数仍保留。
    expect(btc.close, '1,234.56789');
    expect(btc.realClose, '1234.56789');
    expect(btc.cr, '+58.00%');
    expect(btc.realCr, '0.58');
    expect(btc.vol, '10');
    expect(btc.convert, 'usdt|1234.56789|USD');
    expect(btc.isOptional, isTrue);
    expect(page.first.close, isNull);

    expect(identical(eth, page[1]), isTrue);
    expect(eth.close, '9');

    expect(sol.close, '0.5000');
    expect(sol.cr, '-1.50%');
    expect(sol.realCr, '-0.015');
    expect(sol.vol, '2');

    expect(xrp.close, '1,000');
    expect(xrp.cr, '+58.19%');
    expect(xrp.realCr, '0.58199');
  });

  test('空涨跌幅不生成百分比，空价格按 0 折算，未设置精度不补零', () async {
    final page = [
      _row('btc_usdt', pricePrecision: 2),
      _row('eth_usdt'),
      _row('sol_usdt'),
    ];

    final updated = await repo.dealWsTickersDatas(
      [
        _ticker('btc_usdt', close: '1.2', changeRate: ''),
        _ticker('eth_usdt', close: '8', changeRate: null),
        _ticker('sol_usdt', close: null, changeRate: '0'),
      ],
      page,
    );

    final rows = updated!;
    expect(rows[0].close, '1.20');
    expect(rows[0].cr, isNull);
    expect(rows[0].realCr, '');
    expect(rows[1].close, '8');
    expect(rows[1].cr, isNull);
    expect(rows[1].realCr, isNull);
    expect(rows[2].close, isNull);
    expect(rows[2].realClose, isNull);
    expect(rows[2].cr, '+0.00%');
    expect(rows[2].convert, 'usdt|0|USD');
  });
}
