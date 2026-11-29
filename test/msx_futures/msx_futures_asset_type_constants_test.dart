import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('合约 assetType 常量保持字符串：RWA 为 1，币合约为 0', () {
    expect(msxRwaFuturesAssetType, isA<String>());
    expect(msxRwaFuturesAssetType, '1');
    expect(msxCryptoFuturesAssetType, isA<String>());
    expect(msxCryptoFuturesAssetType, '0');
  });

  test('RWA 合约公共请求参数使用 assetType=1，不再使用 rwa', () {
    const rwa = MSXKlineMarketType.rwaFutures;
    expect(futuresMarketAssetTypeParams(rwa), {'assetType': '1'});
    expect(futuresMarketSymbolListParams(rwa), {'assetType': '1'});
  });

  test('杠杆档位列表保留 RWA 筛选，详情只发送原始 symbol', () async {
    const connectivity = MethodChannel('dev.fluttercommunity.plus/connectivity');
    final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(connectivity, (_) async => ['wifi']);
    addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));

    final request = MSXRequest();
    final previousHost = request.host;
    request.host = 'fixture.invalid';
    final requests = <RequestOptions>[];
    const ordinaryBracket = {
      'symbol': 'btc_usdt',
      'leverageBrackets': [{'maxLeverage': '100'}],
    };
    const rwaBracket = {
      'symbol': 'aapl_usdt',
      'leverageBrackets': [{'maxLeverage': '20'}],
    };
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      requests.add(options);
      final Object result;
      if (options.uri.path.endsWith('/detail')) {
        result = options.queryParameters['symbol'] == 'aapl_usdt'
            ? rwaBracket
            : ordinaryBracket;
      } else {
        result = [
          if (options.queryParameters['assetType'] != '1') ordinaryBracket,
          rwaBracket,
        ];
      }
      handler.resolve(Response(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 200, 'data': result},
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
    });

    final ordinary = MSXFuturesRepository(type: MSXKlineMarketType.uType);
    final rwa = MSXFuturesRepository(type: MSXKlineMarketType.rwaFutures);
    expect((await ordinary.allSymbolLeverList()).map((row) => row.symbol),
        ['btc_usdt', 'aapl_usdt']);
    expect((await rwa.allSymbolLeverList()).map((row) => row.symbol),
        ['aapl_usdt']);
    final btc = await ordinary.symbolLeverBracket(symbol: 'btc_usdt');
    final aapl = await rwa.symbolLeverBracket(symbol: 'aapl_usdt');
    expect(btc.leverageBrackets.single.maxLeverage, '100');
    expect(aapl.leverageBrackets.single.maxLeverage, '20');

    const prefix = '/ex/future-u/market/public/leverage/bracket';
    expect(requests.map((options) => options.uri.path), [
      '$prefix/list',
      '$prefix/list',
      '$prefix/detail',
      '$prefix/detail',
    ]);
    expect(requests.map((options) => options.uri.queryParameters), [
      <String, String>{},
      {'assetType': '1'},
      {'symbol': 'btc_usdt'},
      {'symbol': 'aapl_usdt'},
    ]);
  });
}
