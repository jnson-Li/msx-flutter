import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_convert_repository.dart';
import 'package:msx/msx_apis/msx_spot_trade/msx_spot_trade_repository.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

// 使用内存 HTTP 适配器检查 Repository 发出的真实 URL，同时隔离网络与登录插件。
class _BalanceAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data = {
    'totalUsdtAmount': '1338.305',
    'totalBtcAmount': '0.01',
    'assets': [
      {
        'currency': 'usdt',
        'currencyId': 1,
        'availableAmount': '1000',
        'totalAmount': '1000',
        'frozenAmount': '0',
        'convertUsdtAmount': '1000',
      },
      {
        'currency': 'aapl.m',
        'currencyId': 2,
        'availableAmount': '0.12345678',
        'totalAmount': '1',
        'frozenAmount': '0.87654322',
        'convertUsdtAmount': '338.305',
        'costPrice': '338.305',
        'profit': '52.67847',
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

void _expectAllRwaAssetsRequest(_BalanceAdapter adapter) {
  final request = adapter.requests.single;
  expect(request.method, 'GET');
  expect(request.uri.path, '/ex/spot/balance/rwa/balances');
  expect(request.queryParameters, isEmpty);
  expect(request.uri.hasQuery, isFalse);
  expect(request.data, isNull);
}

void main() {
  late _BalanceAdapter adapter;
  late MSXRequest request;
  late MSXWalletRepository wallet;

  setUp(() {
    adapter = _BalanceAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    request = MSXRequest.forTesting(dio, host: 'fixture.invalid');
    wallet = MSXWalletRepository(balanceRequest: request);
  });

  // 兼容现有调用方传空字符串或指定币种，但 RWA 始终请求全部资产。
  for (final currencies in ['', 'usdt']) {
    test('RWA 资产列表忽略查询参数 currencies=$currencies', () async {
      final result = await wallet.getSpotAssetData(
        product: MSXSpotProduct.rwa,
        convert: currencies.isEmpty ? '' : 'usd',
        currencies: currencies,
      );

      _expectAllRwaAssetsRequest(adapter);
      expect(
          result?.assets?.map((asset) => asset?.currency), ['usdt', 'aapl.m']);
      expect(result?.assets?.last?.availableAmount, '0.12345678');
      expect(result?.assets?.last?.costPrice, '338.305');
      expect(result?.assets?.last?.profit, '52.67847');
    });
  }

  test('RWA 资产页余额入口同样不拼接空查询参数', () async {
    final result = await wallet.getRwaSpotBalances();

    _expectAllRwaAssetsRequest(adapter);
    expect(result?.assets?.map((asset) => asset?.currency), ['usdt', 'aapl.m']);
    expect(result?.totalUsdtAmount, '1338.305');
  });

  for (final coins in <List<String?>?>[
    null,
    ['usdt']
  ]) {
    test('RWA 交易可用余额忽略币种筛选 $coins', () async {
      final repository = MSXSpotTradeRepository(
        product: MSXSpotProduct.rwa,
        balanceRequest: request,
      );
      final result = await repository.getCoinAmount(coinName: coins);

      _expectAllRwaAssetsRequest(adapter);
      expect(
          result?.assets?.map((asset) => asset.currency), ['usdt', 'aapl.m']);
      expect(result?.assets?.last.availableAmount, '0.12345678');
    });
  }

  // 普通现货继续使用原路径和原始折算、筛选参数，避免 RWA 规则扩散。
  for (final currencies in ['', 'btc,usdt']) {
    test('普通现货资产保留查询参数 currencies=$currencies', () async {
      await wallet.getSpotAssetData(convert: 'cny', currencies: currencies);

      final captured = adapter.requests.single;
      expect(captured.uri.path, '/ex/spot/balance/balances');
      expect(captured.queryParameters,
          {'convert': 'cny', 'currencies': currencies});
    });
  }

  for (final coins in <List<String?>?>[
    null,
    ['btc', 'usdt']
  ]) {
    test('普通现货交易余额保留当前法币和币种筛选 $coins', () async {
      final repository = MSXSpotTradeRepository(balanceRequest: request);
      await repository.getCoinAmount(coinName: coins);

      final captured = adapter.requests.single;
      expect(captured.uri.path, '/ex/spot/balance/balances');
      expect(captured.queryParameters, {
        'convert': MSXConvertRepository().currency.toLowerCase(),
        'currencies': coins?.join(','),
      });
    });
  }

  test('RWA 返回空资产时保留空列表', () async {
    adapter.data = {'totalUsdtAmount': '0', 'assets': []};
    final result = await wallet.getSpotAssetData(
      product: MSXSpotProduct.rwa,
      convert: '',
      currencies: '',
    );

    _expectAllRwaAssetsRequest(adapter);
    expect(result?.assets, isEmpty);
    expect(result?.totalUsdtAmount, '0');
  });

  test('RWA 无余额数据时保留未知状态，不伪造零资产', () async {
    adapter.data = null;
    expect(await wallet.getRwaSpotBalances(), isNull);
    expect(
      await wallet.getSpotAssetData(
        product: MSXSpotProduct.rwa,
        convert: '',
        currencies: '',
      ),
      isNull,
    );
    final repository = MSXSpotTradeRepository(
      product: MSXSpotProduct.rwa,
      balanceRequest: request,
    );
    expect(await repository.getCoinAmount(), isNull);
  });
}
