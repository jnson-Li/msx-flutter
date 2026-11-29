import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_common/msx_request/msx_gzip_json.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';

/// 按预设状态码、字节和响应头返回，并记录请求，用来验证 gzip 协商与解压。
class _BytesAdapter implements HttpClientAdapter {
  _BytesAdapter(this.body, {this.statusCode = 200, this.headers = const {}});

  final List<int> body;
  final int statusCode;
  final Map<String, List<String>> headers;
  RequestOptions? lastOptions;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    lastOptions = options;
    return ResponseBody.fromBytes(body, statusCode, headers: headers);
  }

  @override
  void close({bool force = false}) {}
}

const _path = '/ex/spot/market/public/symbol';
const _query = {'assetType': 1};

const _payload = {
  'biz': 'spot',
  'code': 200,
  'msg': 'SUCCESS',
  'data': {
    'version': 'v1',
    'symbols': [
      {'symbol': 'aapl_usdt', 'displayName': 'AAPL.M/USDT'},
    ],
  },
};

const _gzipHeaders = {
  'content-encoding': ['gzip'],
  'content-type': ['application/json'],
};

List<int> _gzipJson(Object value) =>
    gzip.encode(utf8.encode(jsonEncode(value)));

MSXRequest _request(HttpClientAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  return MSXRequest.forTesting(dio, host: 'example.invalid');
}

/// 损坏 deflate 数据区中间的字节，保留 gzip 魔数，验证不会把坏数据当成功。
List<int> _corruptedGzip() {
  final bytes = List<int>.from(_gzipJson(_payload));
  for (var i = 20; i < 40; i++) {
    bytes[i] ^= 0xff;
  }
  return bytes;
}

List<int> _truncatedGzip() {
  final bytes = _gzipJson(_payload);
  return bytes.sublist(0, bytes.length ~/ 2);
}

void main() {
  // 失败分支会进入通用错误提示（handlerJcBizError），需要 Flutter binding。
  TestWidgetsFlutterBinding.ensureInitialized();

  group('msxDecodeJsonBytes', () {
    test('gzip 字节先解压再解析', () {
      expect(msxDecodeJsonBytes(_gzipJson(_payload)), _payload);
    });

    test('未压缩字节直接解析，不会误解压', () {
      expect(msxDecodeJsonBytes(utf8.encode(jsonEncode(_payload))), _payload);
    });

    test('空响应抛 FormatException', () {
      expect(
          () => msxDecodeJsonBytes(const []), throwsA(isA<FormatException>()));
    });

    test('损坏的 gzip 抛 FormatException', () {
      expect(() => msxDecodeJsonBytes(_corruptedGzip()),
          throwsA(isA<FormatException>()));
    });

    test('截断的 gzip 抛 FormatException', () {
      expect(() => msxDecodeJsonBytes(_truncatedGzip()),
          throwsA(isA<FormatException>()));
    });

    test('非法 JSON（明文和 gzip）抛 FormatException', () {
      expect(() => msxDecodeJsonBytes(utf8.encode('{"code":200,')),
          throwsA(isA<FormatException>()));
      expect(() => msxDecodeJsonBytes(gzip.encode(utf8.encode('<html>'))),
          throwsA(isA<FormatException>()));
    });
  });

  group('MSXRequest.getGzipJson 解析位置', () {
    test('小响应在主线程解析，大响应才进入后台 isolate 的阈值', () {
      // 实测 626KB 目录压缩后约 104KB，主线程解析约 4ms，快于 isolate 往返。
      expect(msxGzipJsonIsolateThreshold, 512 * 1024);
      expect(104 * 1024, lessThan(msxGzipJsonIsolateThreshold));
      // 现货目录首次下载约 292KB 仍在阈值内，不会为一次几十毫秒的解析开 isolate。
      expect(292 * 1024, lessThan(msxGzipJsonIsolateThreshold));
    });

    test('小响应解析结果与大响应路径一致', () async {
      final small = _BytesAdapter(_gzipJson(_payload), headers: _gzipHeaders);
      final result = await _request(small)
          .getGzipJson(path: _path, queryParameters: _query);
      expect(result, _payload['data']);
    });
  });

  group('MSXRequest.getGzipJson 成功路径', () {
    test('请求带 accept-encoding: gzip，gzip 响应解压后按业务码解包', () async {
      final adapter = _BytesAdapter(_gzipJson(_payload), headers: _gzipHeaders);

      final result = await _request(adapter)
          .getGzipJson(path: _path, queryParameters: _query);

      expect(result, _payload['data']);
      expect(adapter.lastOptions?.headers['accept-encoding'], 'gzip');
      expect(adapter.lastOptions?.responseType, ResponseType.bytes);
      expect(adapter.lastOptions?.queryParameters['assetType'], 1);
    });

    test('明文开关向服务器协商 identity 并将 JSON 交给网络拦截器', () async {
      final adapter = _BytesAdapter(utf8.encode(jsonEncode(_payload)), headers: {
        'content-type': ['application/json'],
      });
      final dio = Dio()..httpClientAdapter = adapter;
      addTearDown(dio.close);
      final inspectorBodies = <dynamic>[];
      dio.interceptors.add(InterceptorsWrapper(onResponse: (response, handler) {
        inspectorBodies.add(response.data);
        handler.next(response);
      }));
      final request = MSXRequest.forTesting(dio, host: 'example.invalid');
      addTearDown(() => MSXDevToolConfig.setInspectUncompressedJson(false));
      MSXDevToolConfig.setInspectUncompressedJson(true);
      MSXGzipJsonTiming? timing;

      final result = await request.getGzipJson(
        path: _path,
        queryParameters: _query,
        onTiming: (value) => timing = value,
      );

      expect(result, _payload['data']);
      expect(inspectorBodies.single, _payload);
      expect(adapter.lastOptions?.headers['accept-encoding'], 'identity');
      expect(adapter.lastOptions?.responseType, ResponseType.json);
      expect(adapter.lastOptions?.queryParameters, _query);
      expect(timing?.receivedBytes, adapter.body.length);

      await request.get(path: _path, queryParameters: _query);
      expect(adapter.lastOptions?.headers, isNot(contains('accept-encoding')));

      MSXDevToolConfig.setInspectUncompressedJson(false);
      expect(await request.getGzipJson(path: _path), _payload['data']);
      expect(adapter.lastOptions?.headers['accept-encoding'], 'gzip');
      expect(adapter.lastOptions?.responseType, ResponseType.bytes);
    });
  });

  group('MSXRequest.getGzipJson HTTP 200 业务错误', () {
    const bizError = {
      'biz': 'spot',
      'code': 1001,
      'msg': '参数错误',
      'msgInfo': <dynamic>[],
    };

    test('业务错误码抛 MSXJCBizError，并交给 apiErrorHandler 拦截', () async {
      final adapter = _BytesAdapter(_gzipJson(bizError), headers: _gzipHeaders);
      final handled = <MSXJCBizError>[];

      final future = _request(adapter).getGzipJson(
        path: _path,
        queryParameters: _query,
        apiErrorHandler: (error) {
          handled.add(error);
          return true;
        },
      );

      final error =
          await future.then<Object?>((_) => null, onError: (Object e) => e);
      expect(error, isA<MSXJCBizError>());
      expect((error as MSXJCBizError).code, '1001');
      expect(handled, [same(error)]);
      // 拦截返回 true 时标记已处理，调用方不再重复提示。
      expect(MSXErrorFeedback.wasHandled(error), isTrue);
    });

    test('apiErrorHandler 返回 false 时仍抛出，且不标记为已处理', () async {
      final adapter = _BytesAdapter(_gzipJson(bizError), headers: _gzipHeaders);
      var calls = 0;

      final error = await _request(adapter)
          .getGzipJson(
            path: _path,
            queryParameters: _query,
            apiErrorHandler: (_) {
              calls++;
              return false;
            },
          )
          .then<Object?>((_) => null, onError: (Object e) => e);

      expect(error, isA<MSXJCBizError>());
      expect(calls, 1);
      expect(MSXErrorFeedback.wasHandled(error!), isFalse);
    });

    test('jc4 业务错误（mc）同样抛 MSXJCBizError', () async {
      final adapter = _BytesAdapter(
        _gzipJson({'rc': 1, 'mc': 'SYMBOL_NOT_FOUND', 'ma': <dynamic>[]}),
        headers: _gzipHeaders,
      );

      await expectLater(
        _request(adapter).getGzipJson(path: _path, queryParameters: _query),
        throwsA(isA<MSXJCBizError>()
            .having((e) => e.code, 'code', '1')
            .having((e) => e.mc, 'mc', 'SYMBOL_NOT_FOUND')),
      );
    });
  });

  group('MSXRequest.getGzipJson gzip 压缩的 4xx/5xx', () {
    for (final status in [404, 500, 503]) {
      test('$status 抛 DioException，错误体已解压成 JSON，不走 apiErrorHandler', () async {
        final body = {'code': status, 'msg': 'server error $status'};
        final adapter = _BytesAdapter(
          _gzipJson(body),
          statusCode: status,
          headers: _gzipHeaders,
        );
        var handlerCalls = 0;

        await expectLater(
          _request(adapter).getGzipJson(
            path: _path,
            queryParameters: _query,
            apiErrorHandler: (_) {
              handlerCalls++;
              return true;
            },
          ),
          throwsA(isA<DioException>()
              .having((e) => e.type, 'type', DioExceptionType.badResponse)
              .having((e) => e.response?.statusCode, 'statusCode', status)
              .having((e) => e.response?.data, 'data', body)),
        );
        expect(handlerCalls, 0);
      });
    }

    test('错误体 gzip 损坏时保留原始字节，仍抛出原 HTTP 错误', () async {
      final corrupted = _corruptedGzip();
      final adapter = _BytesAdapter(
        corrupted,
        statusCode: 502,
        headers: _gzipHeaders,
      );

      await expectLater(
        _request(adapter).getGzipJson(path: _path, queryParameters: _query),
        throwsA(isA<DioException>()
            .having((e) => e.response?.statusCode, 'statusCode', 502)
            .having((e) => e.response?.data, 'data', corrupted)),
      );
    });
  });

  group('MSXRequest.getGzipJson 响应体异常', () {
    final cases = <String, List<int>>{
      '损坏的 gzip': _corruptedGzip(),
      '截断的 gzip': _truncatedGzip(),
      '非法 JSON（明文）': utf8.encode('{"code":200,"data":'),
      '非法 JSON（gzip）': gzip.encode(utf8.encode('<html>502</html>')),
      '完整请求收到空响应': const [],
    };
    cases.forEach((name, body) {
      test('$name：抛 FormatException，不返回数据，不走 apiErrorHandler', () async {
        final adapter = _BytesAdapter(body, headers: _gzipHeaders);
        var handlerCalls = 0;

        await expectLater(
          _request(adapter).getGzipJson(
            path: _path,
            queryParameters: _query,
            apiErrorHandler: (_) {
              handlerCalls++;
              return true;
            },
          ),
          throwsA(isA<FormatException>()),
        );
        expect(handlerCalls, 0);
      });
    });
  });
}
