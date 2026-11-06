import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

// 内存 HTTP 适配器：记录 Repository 实际发出的请求，隔离真实网络。
class _TradeAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data = {
    'hasNext': false,
    'hasPrev': false,
    'items': [
      {
        'symbol': 'aapl.m_usdt',
        'orderSide': 'BUY',
        'orderId': '1',
        'tradeId': '100',
        'time': 1790000000000,
        'baseCurrency': 'aapl.m',
        'quoteCurrency': 'usdt',
        'price': '338.305',
        'quantity': '0.12345678',
        'feeCurrency': 'aapl.m',
        'fee': '0.00012345',
        'quoteQty': '41.76604938',
        'takerMaker': 'TAKER',
      },
    ],
  };

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({'code': 0, 'data': data}),
      200,
      headers: {
        Headers.contentTypeHeader: ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  late _TradeAdapter adapter;
  late MSXSpotFundsHistoryRepository repository;

  setUp(() {
    adapter = _TradeAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    repository = MSXSpotFundsHistoryRepository(
        request: MSXRequest.forTesting(dio, host: 'fixture.invalid'));
  });

  test('RWA 现货资金历史的交易记录请求 RWA 成交接口，不查币币成交', () async {
    final result = await repository.getSpotFundsTradeList(
        'aapl.m_usdt', '', 1, 2, 'BUY',
        product: MSXSpotProduct.rwa);

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/ex/spot/order/rwa/trade');
    expect(request.queryParameters['bizType'], 'SPOT');
    expect(request.queryParameters['symbol'], 'aapl.m_usdt');
    expect(request.queryParameters['orderSide'], 'BUY');

    final item = result?.items?.single;
    expect(item?.symbol, 'aapl.m_usdt');
    expect(item?.quantity, '0.12345678');
    expect(item?.quoteQty, '41.76604938');
  });

  test('币币现货资金历史的交易记录默认仍请求币币成交接口', () async {
    await repository.getSpotFundsTradeList(null, '', null, null, '');

    final request = adapter.requests.single;
    expect(request.uri.path, '/ex/spot/order/trade');
    expect(request.queryParameters['bizType'], 'SPOT');
  });

  test('RWA 成交接口无数据时返回 null，页面按空列表处理', () async {
    adapter.data = null;

    final result = await repository.getSpotFundsTradeList(
        null, '', null, null, '',
        product: MSXSpotProduct.rwa);

    expect(adapter.requests.single.uri.path, '/ex/spot/order/rwa/trade');
    expect(result, isNull);
  });
}
