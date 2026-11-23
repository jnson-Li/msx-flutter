import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_spot_funds_history/msx_spot_funds_history_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

// 内存 HTTP 适配器：记录充值历史请求参数，隔离真实网络。
class _DepositAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];
  Object? data = {
    'totalCount': 1,
    'pageCount': 1,
    'items': [
      {
        'id': 'd-rwa-1',
        'type': 0,
        'currency': 'usdt',
        'amount': '10',
        'status': 3,
        'createdTimes': 1700000000000,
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
  late _DepositAdapter adapter;
  late MSXSpotFundsHistoryRepository repository;

  setUp(() {
    adapter = _DepositAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    repository = MSXSpotFundsHistoryRepository(
      request: MSXRequest.forTesting(dio, host: 'fixture.invalid'),
    );
  });

  test('RWA 现货映射为充提历史 bizType=16', () {
    expect(
      MSXSpotFundsHistoryRepository.depositHistoryBizType(MSXSpotProduct.rwa),
      MSXSpotFundsHistoryRepository.rwaSpotWalletBizType,
    );
    expect(
      MSXSpotFundsHistoryRepository.depositHistoryBizType(MSXSpotProduct.spot),
      isNull,
    );
  });

  test('RWA 现货充值历史请求附带 bizType=16', () async {
    final result = await repository.getDepositHistoryList(
      1,
      null,
      null,
      0,
      0,
      bizType: MSXSpotFundsHistoryRepository.depositHistoryBizType(
        MSXSpotProduct.rwa,
      ),
    );

    final request = adapter.requests.single;
    expect(request.method, 'GET');
    expect(request.uri.path, '/ex/spot/wallet/deposit/history');
    expect(request.uri.queryParameters['page'], '1');
    expect(request.uri.queryParameters['size'], '20');
    expect(request.uri.queryParameters['bizType'], '16');
    expect(result?.items?.single.id, 'd-rwa-1');
  });

  test('未指定 bizType 时充值历史请求不附带该参数', () async {
    await repository.getDepositHistoryList(1, null, null, 0, 0);

    expect(
      adapter.requests.single.uri.queryParameters.containsKey('bizType'),
      isFalse,
    );
  });
}
