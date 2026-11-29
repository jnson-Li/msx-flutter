import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';

// 只拦截请求边界，使用真实响应解析和缓存发布，避免测试绕开 HTTP 契约。
class _Request implements MSXRequest {
  final paths = <String>[];
  final queries = <Map<String, dynamic>>[];
  dynamic result = [
    {
      's': 'AAPL-USDT',
      'c': '0.580000000000000001',
      'r': '0.58',
      'v': '999999999999999999'
    },
  ];

  @override
  dynamic noSuchMethod(Invocation invocation) {
    // RWA 行情走 getGzipJson，其余仍走 get，两者对调用方的返回契约一致。
    if (invocation.memberName == #get ||
        invocation.memberName == #getGzipJson) {
      paths.add(invocation.namedArguments[#path] as String);
      queries.add(Map<String, dynamic>.from(
          invocation.namedArguments[#queryParameters] as Map));
      return Future<dynamic>.value(result);
    }
    return super.noSuchMethod(invocation);
  }
}

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('HTTP ${market.name} 保留精度、隔离参数并通知监听者', () async {
      final request = _Request();
      final store = MSXFuturesTickerStore(request: request);
      var notifications = 0;
      final subscription = store.changes(market).listen((rows) {
        notifications++;
        expect(rows.single.close, '0.580000000000000001');
      });
      addTearDown(subscription.cancel);
      final rows = await store.load(market);
      await store.load(market);
      final rwa = market == MSXKlineMarketType.rwaFutures;
      expect(request.paths, [
        '/ex/${market == MSXKlineMarketType.cType ? 'future-c' : 'future-u'}/market/public/q/tickers'
      ]);
      expect(
          request.queries.single,
          {
            'isDelivery': true,
            'isPredict': false,
            // RWA 传 1、U 本位币合约传 0，币本位不带该参数。
            if (market != MSXKlineMarketType.cType)
              'assetType': rwa ? '1' : '0',
          });
      expect(rows.single.symbol, 'AAPL-USDT');
      expect(MSXFuturesTickerStore.legacy(rows.single).symbol, 'AAPL-USDT');
      expect(rows.single.volume, '999999999999999999');
      expect(rows.single.changeRate, '0.58');
      expect(notifications, 1);
    });
  }

  test('非法 HTTP 响应不清掉缓存，修复响应后可重试', () async {
    final request = _Request();
    final store = MSXFuturesTickerStore(request: request);
    const market = MSXKlineMarketType.uType;
    await store.load(market);
    request.result = {'unexpected': true};
    await expectLater(store.load(market, refresh: true), throwsStateError);
    expect(store.peek(market).single.close, '0.580000000000000001');
    request.result = [];
    expect(await store.load(market, refresh: true), isEmpty);
  });
}
