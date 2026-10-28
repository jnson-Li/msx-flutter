import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

void main() {
  late Dio dio;
  late MSXRequest request;
  late List<RequestOptions> sent;

  setUp(() {
    sent = [];
    // 在 Dio 发送边界截获最终 URI，所有响应均在内存返回，不访问外部服务。
    dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        sent.add(options);
        final isTips = options.path.endsWith('/market-tips-config');
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'rc': 0,
            'result': isTips
                ? [
                    {'marketName': options.queryParameters['marketName']},
                  ]
                : [
                    {'s': 'aapl_usdt', 'p': '350', 't': 1},
                  ],
          },
        ));
      }));
    request = MSXRequest.forTesting(dio, host: 'example.invalid');
  });

  tearDown(() => dio.close(force: true));

  for (final market in [
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
  ]) {
    test('${market.name} 全量指数查询不携带空币对，并保持正确市场范围', () async {
      final repository = MSXFuturesRepository(type: market);
      for (final symbol in [null, '', '  ']) {
        final result = await repository.allIndexPrice(
          symbol: symbol,
          request: request,
        );
        expect(result.single.s, 'aapl_usdt');
        expect(result.single.p, '350');
        expect(sent.last.uri.queryParameters.containsKey('symbol'), isFalse);
        expect(sent.last.uri.path,
            '/ex/${market.futuresTypeApi()}/market/public/q/index-price');
        expect(
            sent.last.uri.queryParameters,
            market == MSXKlineMarketType.rwaFutures
                ? {'assetType': 'rwa'}
                : {});
      }
    });

    test('${market.name} 指定币对查询保留目标币对', () async {
      await MSXFuturesRepository(type: market).allIndexPrice(
        symbol: ' aapl_usdt ',
        request: request,
      );
      expect(sent.single.uri.queryParameters['symbol'], 'aapl_usdt');
    });
  }

  test('Debug 下市场提示接口也使用实际 RWA 币对', () async {
    expect(kDebugMode, isTrue);
    final result =
        await MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures)
            .marketTipsConfig(symbol: 'aapl_usdt', request: request);
    expect(sent.single.uri.path, '/ex/app/public/market-tips-config');
    expect(sent.single.uri.queryParameters,
        {'bizType': '1', 'marketName': 'aapl_usdt'});
    expect(result.marketName, 'aapl_usdt');
  });

  test('追单路径按普通合约与 RWA 合约区分', () {
    expect(
      futuresFollowUpOrderPath(MSXKlineMarketType.uType),
      '${MSXKlineMarketType.uType.futuresApiPath('trade')}/order/follow-up',
    );
    expect(
      futuresFollowUpOrderPath(MSXKlineMarketType.rwaFutures),
      '/ex/future-u/trade/rwa/order/follow-up',
    );
  });
}
