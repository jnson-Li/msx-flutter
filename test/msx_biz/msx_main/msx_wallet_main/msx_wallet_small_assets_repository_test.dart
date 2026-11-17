import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_small_assets_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 按预设 JSON 应答并记录请求，不访问外部服务。
class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.body);

  final String body;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromString(
      body,
      200,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

MSXRequest _request(_JsonAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  return MSXRequest.forTesting(dio, host: 'example.invalid');
}

String _wrap(String data) => '{"code":0,"data":$data}';

const _record = '''
{
  "currency": "doge",
  "amount": "100.10",
  "swapCurrency": "ju",
  "swapAmount": "1.50",
  "fee": "0.01",
  "createTime": 1700000000000,
  "orderStatus": 3
}''';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('smallAssetsExchangeRecords', () {
    test('正常响应解析记录，币种转大写，金额保持字符串', () async {
      final adapter = _JsonAdapter(_wrap('{"items":[$_record]}'));

      final records =
          await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
        pageIndex: 2,
        pageSize: 20,
        request: _request(adapter),
      );

      expect(records, hasLength(1));
      expect(records!.single.currency, 'DOGE');
      expect(records.single.swapCurrency, 'JU');
      expect(records.single.amount, '100.10');
      expect(records.single.swapAmount, '1.50');
      expect(records.single.fee, '0.01');
      expect(records.single.createTime, 1700000000000);
      expect(records.single.orderStatus, 3);
      expect(adapter.lastOptions?.path, contains('/ex/instant-swap/orders'));
      expect(adapter.lastOptions?.queryParameters, {
        'pageIndex': 2,
        'pageSize': 20,
      });
    });

    test('items 为空列表时返回空列表，调用方据此判断没有更多数据', () async {
      final records =
          await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
        pageIndex: 1,
        pageSize: 10,
        request: _request(_JsonAdapter(_wrap('{"items":[]}'))),
      );

      expect(records, isEmpty);
    });

    test('data 为 null 的空响应返回 null，不抛空指针', () async {
      final records =
          await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
        pageIndex: 1,
        pageSize: 10,
        request: _request(_JsonAdapter(_wrap('null'))),
      );

      expect(records, isNull);
    });

    test('响应缺少 items 字段时返回 null', () async {
      final records =
          await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
        pageIndex: 1,
        pageSize: 10,
        request: _request(_JsonAdapter(_wrap('{"total":0}'))),
      );

      expect(records, isNull);
    });

    test('items 为 null 或类型错误时返回 null', () async {
      for (final data in ['{"items":null}', '{"items":"x"}', '{"items":{}}']) {
        final records =
            await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
          pageIndex: 1,
          pageSize: 10,
          request: _request(_JsonAdapter(_wrap(data))),
        );

        expect(records, isNull, reason: data);
      }
    });

    test('data 不是对象（如直接返回数组）时返回 null', () async {
      final records =
          await MSXWalletSmallAssetsJuRepository.smallAssetsExchangeRecords(
        pageIndex: 1,
        pageSize: 10,
        request: _request(_JsonAdapter(_wrap('[]'))),
      );

      expect(records, isNull);
    });
  });
}
