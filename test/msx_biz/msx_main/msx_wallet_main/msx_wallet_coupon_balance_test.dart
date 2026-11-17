import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_api/msx_wallet_repository.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 按预设返回体应答，并记录请求路径和查询参数，不访问外部服务。
class _JsonAdapter implements HttpClientAdapter {
  _JsonAdapter(this.body, {this.statusCode = 200});

  /// 原始 JSON 文本。直接给文本而不是 Dart 对象，才能区分 `5`、`5.0` 与 `"5.10"`。
  final String body;
  final int statusCode;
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
      statusCode,
      headers: {
        'content-type': ['application/json'],
      },
    );
  }

  @override
  void close({bool force = false}) {}
}

MSXWalletRepository _repository(_JsonAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  return MSXWalletRepository(
    balanceRequest: MSXRequest.forTesting(dio, host: 'example.invalid'),
  );
}

/// 后端统一包装：{"code":..,"data":..}。
String _wrap(String data) => '{"code":0,"data":$data}';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('代金券余额解析', () {
    test('接口返回字符串时按十进制解析并去掉多余尾零，不经过浮点转换', () async {
      final repository = _repository(_JsonAdapter(_wrap('"5.10"')));

      expect(await repository.fetchCouponBalanceText(), '5.1');
    });

    test('超过 double 有效位数的高精度金额不丢精度', () async {
      final repository =
          _repository(_JsonAdapter(_wrap('"1234567890123456.123456789"')));

      expect(await repository.fetchCouponBalanceText(),
          '1234567890123456.123456789');
    });

    test('接口返回整数时显示为整数，不被补成 5.0', () async {
      final repository = _repository(_JsonAdapter(_wrap('5')));

      expect(await repository.fetchCouponBalanceText(), '5');
    });

    test('接口返回 JSON 小数时输出最短十进制表示', () async {
      final repository = _repository(_JsonAdapter(_wrap('0.1')));

      expect(await repository.fetchCouponBalanceText(), '0.1');
    });

    test('极小金额不被转成科学计数法', () async {
      // double.toString() 会把 0.0000001 写成 1e-7，页面会直接显示成 "1e-7"。
      final repository = _repository(_JsonAdapter(_wrap('"0.0000001"')));

      expect(await repository.fetchCouponBalanceText(), '0.0000001');
    });

    test('嵌套对象里依次按 amount、couponAmount、coupon、value、data 取值', () async {
      expect(
        await _repository(_JsonAdapter(_wrap('{"amount":"3.5"}')))
            .fetchCouponBalanceText(),
        '3.5',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('{"couponAmount":"4.5"}')))
            .fetchCouponBalanceText(),
        '4.5',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('{"coupon":"6"}')))
            .fetchCouponBalanceText(),
        '6',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('{"value":7}')))
            .fetchCouponBalanceText(),
        '7',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('{"data":"8.25"}')))
            .fetchCouponBalanceText(),
        '8.25',
      );
    });

    test('前面的候选字段无法解析时，继续尝试后面的合法字段', () async {
      final repository = _repository(
        _JsonAdapter(_wrap('{"amount":"abc","couponAmount":"2.5"}')),
      );

      expect(await repository.fetchCouponBalanceText(), '2.5');
    });

    test('空响应、非法字符串、无可用字段都按 0 处理', () async {
      expect(
        await _repository(_JsonAdapter(_wrap('null'))).fetchCouponBalanceText(),
        '0',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('"abc"')))
            .fetchCouponBalanceText(),
        '0',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('{"foo":"1"}')))
            .fetchCouponBalanceText(),
        '0',
      );
      expect(
        await _repository(_JsonAdapter(_wrap('""'))).fetchCouponBalanceText(),
        '0',
      );
    });

    test('NaN、Infinity 等非有限数值字符串按 0 处理', () async {
      for (final text in ['"NaN"', '"Infinity"', '"-Infinity"']) {
        final repository = _repository(_JsonAdapter(_wrap(text)));
        expect(await repository.fetchCouponBalanceText(), '0', reason: text);
      }
    });

    test('负数代金券按 0 处理，不把负值展示给用户', () async {
      final repository = _repository(_JsonAdapter(_wrap('"-3"')));

      expect(await repository.fetchCouponBalanceText(), '0');
    });

    test('请求失败时返回 0，不向上抛出', () async {
      final repository =
          _repository(_JsonAdapter('{"code":500}', statusCode: 500));

      expect(await repository.fetchCouponBalanceText(), '0');
    });

    test('isU 决定请求 future-u 或 future-b 路径，且固定查询 usdt', () async {
      final u = _JsonAdapter(_wrap('"1"'));
      await _repository(u).fetchCouponBalanceText();
      expect(u.lastOptions?.path, contains('/ex/future-u/user/welfare/coupon'));
      expect(u.lastOptions?.queryParameters['coin'], 'usdt');

      final b = _JsonAdapter(_wrap('"1"'));
      await _repository(b).fetchCouponBalanceText(isU: false);
      expect(b.lastOptions?.path, contains('/ex/future-b/user/welfare/coupon'));
    });
  });
}
