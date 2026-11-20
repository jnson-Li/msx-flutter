import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_config/msx_futures_market_data_repository.dart';
import 'package:msx/msx_apis/msx_home/msx_home_repository.dart';
import 'package:msx/msx_apis/msx_k_line/msx_spot_k_line_repository.dart';
import 'package:msx/msx_apis/msx_quota/msx_futures_ticker_store.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';

/// 记录每次请求是否带了 gzip 协商头、期望的响应类型，并按路径返回压缩过的业务响应。
class _GzipAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    final data = options.path.contains('q/tickers') ||
            options.path.contains('ticker/24h')
        ? <dynamic>[]
        : options.path.contains('currencies')
            ? {'currencies': <dynamic>[]}
            : <dynamic>[];
    final body = jsonEncode({'code': 200, 'msg': 'SUCCESS', 'data': data});
    // 和真实服务端一致：请求带 gzip 协商才返回压缩字节，否则返回原文。
    final negotiated = options.headers['accept-encoding'] == 'gzip';
    if (!negotiated) {
      return ResponseBody.fromString(body, 200, headers: {
        'content-type': ['application/json'],
      });
    }
    return ResponseBody.fromBytes(gzip.encode(utf8.encode(body)), 200,
        headers: {
          'content-encoding': ['gzip'],
          'content-type': ['application/json'],
        });
  }

  @override
  void close({bool force = false}) {}

  bool wasGzip(String pathPart) => requests.any((r) =>
      r.path.contains(pathPart) &&
      r.headers['accept-encoding'] == 'gzip' &&
      r.responseType == ResponseType.bytes);

  bool wasPlain(String pathPart) => requests.any((r) =>
      r.path.contains(pathPart) &&
      r.headers['accept-encoding'] != 'gzip' &&
      r.responseType != ResponseType.bytes);
}

/// 夹具：记录适配器和使用它的请求对象。
class _Fixture {
  _Fixture(this.adapter, this.request);

  final _GzipAdapter adapter;
  final MSXRequest request;
}

/// 每个用例独立一份 Dio 和适配器，避免用例间互相污染。
_Fixture _install() {
  final adapter = _GzipAdapter();
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  return _Fixture(
    adapter,
    MSXRequest.forTesting(dio, host: 'example.invalid'),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  MSXOpenPriceManager.debugSkipPlatformBindings = true;

  group('RWA 行情接口按压缩响应还原业务数据', () {
    test('RWA 合约行情快照走 gzip，解压后得到列表', () async {
      final fixture = _install();
      final store = MSXFuturesTickerStore(request: fixture.request);

      final rows = await store.load(MSXKlineMarketType.rwaFutures);

      expect(rows, isEmpty);
      expect(
          fixture.adapter.wasGzip('/future-u/market/public/q/tickers'), isTrue);
      expect(
          fixture.adapter.requests.single.queryParameters['assetType'], 'rwa');
    });

    test('普通合约行情快照保持原请求，不带 gzip 协商', () async {
      final fixture = _install();
      final store = MSXFuturesTickerStore(request: fixture.request);

      await store.load(MSXKlineMarketType.uType);

      expect(fixture.adapter.wasPlain('/future-u/market/public/q/tickers'),
          isTrue);
      expect(fixture.adapter.wasGzip('q/tickers'), isFalse);
    });
  });

  group('请求入口是否带 gzip 的开关', () {
    test('币种配置默认保持原请求，gzip=true 才协商压缩', () async {
      final plain = _install();
      await _currencies(plain.request, gzip: false);
      expect(plain.adapter.wasPlain('currencies'), isTrue);

      final compressed = _install();
      await _currencies(compressed.request, gzip: true);
      expect(compressed.adapter.wasGzip('currencies'), isTrue);
      expect(
          compressed.adapter.requests.single.queryParameters['assetType'], 3);
    });

    test('24h 行情默认保持原请求，gzip=true 才协商压缩', () async {
      final plain = _install();
      await _ticker(plain.request, gzip: false);
      expect(plain.adapter.wasPlain('ticker/24h'), isTrue);

      final compressed = _install();
      await _ticker(compressed.request, gzip: true);
      expect(compressed.adapter.wasGzip('ticker/24h'), isTrue);
      expect(
          compressed.adapter.requests.single.queryParameters['assetType'], 1);
    });
  });

  group('RWA 合约目录请求', () {
    test('目录路径和参数仍隔离 RWA 与普通合约', () {
      expect(
        futuresMarketSymbolListPath(MSXKlineMarketType.rwaFutures),
        '/ex/future-u/market/public/symbol/list',
      );
      expect(
        futuresMarketSymbolListParams(MSXKlineMarketType.rwaFutures),
        {'assetType': 'rwa'},
      );
      expect(
        futuresMarketSymbolListParams(MSXKlineMarketType.uType)
            .containsKey('assetType'),
        isFalse,
      );
    });
  });
}

/// 用注入的请求对象复现 [MSXHomeRepository.currencies] 的取数逻辑。
Future<dynamic> _currencies(MSXRequest request, {required bool gzip}) async {
  final query = MSXHomeRepository.currenciesQuery(assetType: 3);
  const path = '/ex/spot/balance/public/currencies';
  return gzip
      ? request.getGzipJson(path: path, queryParameters: query)
      : request.get(path: path, queryParameters: query);
}

/// 用注入的请求对象复现 [MSXSpotRepository] 24h 行情的取数逻辑。
Future<dynamic> _ticker(MSXRequest request, {required bool gzip}) async {
  const path = '/ex/spot/market/public/ticker/24h';
  final query = {'assetType': 1};
  return gzip
      ? request.getGzipJson(path: path, queryParameters: query)
      : request.get(path: path, queryParameters: query);
}
