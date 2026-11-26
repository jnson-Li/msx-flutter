import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_error_feedback.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 按预设状态码、字节和响应头返回，并记录请求。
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

const _path = '/ex/invite/partner/asset/export';
const _query = {'uid': '11'};

/// xlsx 实际是 zip，以 PK 开头
final _xlsx = [0x50, 0x4b, 0x03, 0x04, 1, 2, 3, 4];

const _excelHeaders = {
  'content-type': [
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
  ],
};

const _jsonHeaders = {
  'content-type': ['application/json'],
};

MSXRequest _request(HttpClientAdapter adapter) {
  final dio = Dio()..httpClientAdapter = adapter;
  addTearDown(dio.close);
  return MSXRequest.forTesting(dio, host: 'example.invalid');
}

Future<Object?> _errorOf(Future<Object?> future) =>
    future.then<Object?>((_) => null, onError: (Object e) => e);

void main() {
  // 失败分支会进入通用错误处理，需要 Flutter binding。
  TestWidgetsFlutterBinding.ensureInitialized();

  test('GET 默认按 JSON 解包，显式 plain 将响应原文交给解码器', () async {
    const body = '{"code":200,"data":{"amount":123456789.123456789}}';
    final adapter = _BytesAdapter(utf8.encode(body), headers: _jsonHeaders);
    final request = _request(adapter);

    final decoded = await request.get(path: _path);
    expect(adapter.lastOptions?.responseType, ResponseType.json);
    expect(decoded, isA<Map<String, dynamic>>());

    final raw = await request.get(
      path: _path,
      responseType: ResponseType.plain,
      responseDecoder: (response) => response.data,
    );
    expect(adapter.lastOptions?.responseType, ResponseType.plain);
    expect(raw, body);
  });

  test('GET 自定义解码失败时保留原始异常', () async {
    final adapter = _BytesAdapter(utf8.encode('{}'), headers: _jsonHeaders);
    const error = FormatException('invalid response');

    final result = _request(adapter).get(
      path: _path,
      responseType: ResponseType.plain,
      responseDecoder: (_) => throw error,
    );

    await expectLater(result, throwsA(same(error)));
  });

  test('文件下载请求显式使用 Excel 的 Accept，而不是 application/json', () async {
    final adapter = _BytesAdapter(_xlsx, headers: _excelHeaders);

    await _request(adapter).getBytes(path: _path, queryParameters: _query);

    expect(adapter.lastOptions?.headers['Accept'], 'application/vnd.ms-excel');
  });

  test('响应头误标 json 但内容是 xlsx（PK 魔数）：按文件返回，不按 JSON 解码', () async {
    final adapter = _BytesAdapter(_xlsx, headers: _jsonHeaders);

    final bytes = await _request(adapter).getBytes(path: _path);

    expect(bytes, _xlsx);
  });

  test('成功：按字节请求，原样返回文件内容并携带查询参数', () async {
    final adapter = _BytesAdapter(_xlsx, headers: _excelHeaders);

    final bytes =
        await _request(adapter).getBytes(path: _path, queryParameters: _query);

    expect(bytes, _xlsx);
    expect(adapter.lastOptions?.responseType, ResponseType.bytes);
    expect(adapter.lastOptions?.queryParameters, _query);
    expect(adapter.lastOptions?.uri.path, _path);
  });

  test('getBytes 与 get 经过同一条 Dio 拦截器链，拦截器写入的请求头都会带上', () async {
    final adapter = _BytesAdapter(_xlsx, headers: _excelHeaders);
    final dio = Dio()..httpClientAdapter = adapter;
    addTearDown(dio.close);
    // 用测试头代替公共拦截器注入的 Authorization、lang 等头，验证两种请求一致
    dio.interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
      options.headers['x-test-header'] = 'from-interceptor';
      handler.next(options);
    }));
    final request = MSXRequest.forTesting(dio, host: 'example.invalid');

    await request.getBytes(path: _path, queryParameters: _query);
    final bytesHeaders = adapter.lastOptions?.headers;
    // get 的响应不是业务 JSON，会抛错；这里只关心发出的请求头
    await _errorOf(request.get(path: _path, queryParameters: _query));
    final getHeaders = adapter.lastOptions?.headers;

    expect(bytesHeaders?['x-test-header'], 'from-interceptor');
    expect(getHeaders?['x-test-header'], 'from-interceptor');
  });

  test('HTTP 200 返回 JSON 业务错误：抛 MSXJCBizError 并交给 apiErrorHandler', () async {
    final adapter = _BytesAdapter(
      utf8.encode(jsonEncode({'code': 1001, 'msg': '导出失败'})),
      headers: _jsonHeaders,
    );
    final handled = <MSXJCBizError>[];

    final error = await _errorOf(_request(adapter).getBytes(
      path: _path,
      apiErrorHandler: (e) {
        handled.add(e);
        return true;
      },
    ));

    expect(error, isA<MSXJCBizError>());
    expect((error as MSXJCBizError).code, '1001');
    expect(handled, [same(error)]);
    expect(MSXErrorFeedback.wasHandled(error), isTrue);
  });

  test('没有 content-type 但内容是 JSON 时同样按业务错误处理', () async {
    final adapter =
        _BytesAdapter(utf8.encode(jsonEncode({'code': 500, 'msg': 'x'})));

    expect(await _errorOf(_request(adapter).getBytes(path: _path)),
        isA<MSXJCBizError>());
  });

  test('JSON 业务码成功却不是文件：抛 FormatException，不当作文件返回', () async {
    final adapter = _BytesAdapter(
      utf8.encode(jsonEncode({'code': 200, 'data': 'ok'})),
      headers: _jsonHeaders,
    );

    expect(await _errorOf(_request(adapter).getBytes(path: _path)),
        isA<FormatException>());
  });

  test('空文件抛 FormatException', () async {
    final adapter = _BytesAdapter(const [], headers: _excelHeaders);

    expect(await _errorOf(_request(adapter).getBytes(path: _path)),
        isA<FormatException>());
  });

  test('HTTP 500 抛 DioException，错误体解析成 JSON，不走 apiErrorHandler', () async {
    final body = {'code': 500, 'msg': 'server error'};
    final adapter = _BytesAdapter(
      utf8.encode(jsonEncode(body)),
      statusCode: 500,
      headers: _jsonHeaders,
    );
    var handlerCalls = 0;

    final error = await _errorOf(_request(adapter).getBytes(
      path: _path,
      apiErrorHandler: (_) {
        handlerCalls++;
        return true;
      },
    ));

    expect(
      error,
      isA<DioException>()
          .having((e) => e.response?.statusCode, 'statusCode', 500)
          .having((e) => e.response?.data, 'data', body),
    );
    expect(handlerCalls, 0);
  });
}
