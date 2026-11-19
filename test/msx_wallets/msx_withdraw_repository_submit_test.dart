import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/msx_wallest/msx_withdraw_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 记录提现提交请求体，隔离网络与登录插件。
class _RecordingAdapter implements HttpClientAdapter {
  final requests = <RequestOptions>[];

  RequestOptions get last => requests.last;

  Map<String, dynamic> get lastBody {
    final data = last.data;
    if (data is Map<String, dynamic>) {
      return data;
    }
    if (data is Map) {
      return Map<String, dynamic>.from(data);
    }
    throw StateError('unexpected body: $data');
  }

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    requests.add(options);
    return ResponseBody.fromString(
      jsonEncode({
        'code': 0,
        'data': {'id': 'biz-1'},
      }),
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
  late _RecordingAdapter adapter;
  late MSXWithdrawRepository repository;

  setUp(() {
    adapter = _RecordingAdapter();
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    repository = MSXWithdrawRepository.forTesting(
      MSXRequest.forTesting(dio, host: 'fixture.invalid'),
    );
  });

  group('withdrawChainCurrency 请求体', () {
    test('链上提现带 id/type/flag，memo 为空不传字段', () async {
      await repository.withdrawChainCurrency(
        'addr-1',
        '12.5',
        'fa-1',
        '88',
        '0',
        null,
        '1',
        null,
        null,
      );

      expect(adapter.last.method, 'POST');
      expect(adapter.last.uri.path, '/ex/spot/wallet/withdraw');
      expect(adapter.lastBody, {
        'address': 'addr-1',
        'amount': '12.5',
        'faResultId': 'fa-1',
        'type': '0',
        'id': '88',
        'flag': '1',
      });
      expect(adapter.lastBody.containsKey('memo'), isFalse);
      expect(adapter.lastBody.containsKey('transactionType'), isFalse);
    });

    test('护航提现带 ESCORT_TRANSFER 与 memo', () async {
      await repository.withdrawChainCurrency(
        'addr-2',
        '1',
        'fa-2',
        '9',
        '0',
        'memo-x',
        '0',
        'ESCORT_TRANSFER',
        null,
      );

      expect(adapter.lastBody, {
        'address': 'addr-2',
        'amount': '1',
        'faResultId': 'fa-2',
        'type': '0',
        'id': '9',
        'flag': '0',
        'transactionType': 'ESCORT_TRANSFER',
        'memo': 'memo-x',
      });
    });
  });

  group('withdrawInnerCurrency 请求体', () {
    test('内部转账固定 type=1，countryCode 为空不传', () async {
      await repository.withdrawInnerCurrency(
        'user-1',
        '3.14',
        'fa-3',
        '3',
        null,
        '0',
        '1',
        null,
      );

      expect(adapter.last.uri.path, '/ex/spot/wallet/withdraw');
      expect(adapter.lastBody, {
        'address': 'user-1',
        'amount': '3.14',
        'faResultId': 'fa-3',
        'type': '1',
        'currencyId': '3',
        'transactionType': 'INTERNAL_TRANSFER',
        'flag': '0',
        'accountType': '1',
      });
      expect(adapter.lastBody.containsKey('countryCode'), isFalse);
    });

    test('内部转账带 countryCode', () async {
      await repository.withdrawInnerCurrency(
        '13800138000',
        '10',
        'fa-4',
        '3',
        '86',
        '1',
        '3',
        null,
      );

      expect(adapter.lastBody['countryCode'], '86');
      expect(adapter.lastBody['accountType'], '3');
      expect(adapter.lastBody['flag'], '1');
    });
  });

  group('withdrawSafetyWalletCurrency 请求体', () {
    test('护航安全钱包走独立路径，memo 为空不传', () async {
      await repository.withdrawSafetyWalletCurrency(
        'addr-3',
        '2',
        'fa-5',
        '11',
        '0',
        null,
        '0',
        null,
      );

      expect(adapter.last.uri.path, '/ex/spot/asset/safety-wallet/deposit');
      expect(adapter.lastBody, {
        'address': 'addr-3',
        'amount': '2',
        'faResultId': 'fa-5',
        'type': '0',
        'id': '11',
        'flag': '0',
      });
      expect(adapter.lastBody.containsKey('memo'), isFalse);
    });
  });
}
