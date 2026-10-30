import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_mana/flutter_mana.dart';
import 'package:flutter_test/flutter_test.dart';

// 用无网络适配器复现失败；断言错误仍原样传给调用方，不重试或伪造 HTTP 响应。
class _Adapter implements HttpClientAdapter {
  _Adapter({this.type, this.cause, this.status = 200});
  final DioExceptionType? type;
  final Object? cause;
  final int status;
  int calls = 0;
  DioException? failure;

  @override
  Future<ResponseBody> fetch(RequestOptions options,
      Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async {
    calls++;
    if (type != null) {
      failure =
          DioException(requestOptions: options, type: type!, error: cause);
      throw failure!;
    }
    return ResponseBody.fromString('{"code":0,"data":[]}', status, headers: {
      Headers.contentTypeHeader: [Headers.jsonContentType]
    });
  }

  @override
  void close({bool force = false}) {}
}

// 同步采集测试使用 spy 接收转发，避免手动创建 Dio handler 留下无人消费的错误 Future。
// 真正的拦截器传播由上面的适配器用例验证。
class _ErrorHandler extends ErrorInterceptorHandler {
  DioException? forwarded;

  @override
  void next(DioException error) => forwarded = error;
}

Dio _client(_Adapter adapter) {
  final collector = ManaDioCollector();
  final dio = Dio()..httpClientAdapter = adapter;
  dio.interceptors.add(InterceptorsWrapper(
    onRequest: collector.onRequest,
    onResponse: collector.onResponse,
    onError: collector.onError,
  ));
  return dio;
}

void main() {
  final collector = ManaDioCollector();
  setUp(collector.clear);
  tearDown(collector.clear);

  // 遍历全部 Dio 错误类别：无响应进入独立列表，原异常对象和单次请求保持不变。
  for (final type in DioExceptionType.values) {
    test('无响应 $type 单独统计且不改变原异常', () async {
      final adapter = _Adapter(
          type: type,
          cause: type == DioExceptionType.badCertificate
              ? const HandshakeException('fixture TLS failure')
              : const SocketException('fixture network failure'));
      final dio = _client(adapter);
      addTearDown(dio.close);
      DioException? caught;
      try {
        await dio
            .get('https://fixture.invalid/ex/spot/market/public/top/config');
      } on DioException catch (error) {
        caught = error;
      }
      expect(adapter.calls, 1);
      expect(caught, same(adapter.failure));
      expect(caught!.response, isNull);
      expect(collector.responses.value, isEmpty);
      expect(collector.failures.value, hasLength(1));
      final item = collector.failures.value.single;
      expect(item.type, type);
      expect(item.method, 'GET');
      expect(item.endpoint,
          'https://fixture.invalid/ex/spot/market/public/top/config');
      expect(
          item.errorClass,
          type == DioExceptionType.badCertificate
              ? 'HandshakeException'
              : 'SocketException');
      expect(item.startedAt, isNotNull);
      expect(item.duration!.isNegative, isFalse);
    });
  }

  // 有响应的正常/错误 HTTP 继续进入原列表，不能重复计入无响应数量。
  for (final status in [200, 503]) {
    test('HTTP $status 留在原响应列表不重复计入无响应', () async {
      final adapter = _Adapter(status: status);
      final dio = _client(adapter);
      addTearDown(dio.close);
      if (status == 200) {
        await dio.get('https://fixture.invalid/http');
      } else {
        await expectLater(dio.get('https://fixture.invalid/http'),
            throwsA(isA<DioException>()));
      }
      expect(adapter.calls, 1);
      expect(collector.failures.value, isEmpty);
      expect(collector.responses.value.single.statusCode, status);
    });
  }

  test('内部诊断保留完整端点、请求和异常文本', () {
    final item = ManaDioFailure.fromException(DioException(
      requestOptions: RequestOptions(
        path: 'https://fixture-user:fixture-pass@fixture.invalid/user/12345/'
            'token/path-fixture?token=query-fixture#fragment-fixture',
        headers: {'Authorization': 'header-fixture'},
        data: {'password': 'body-fixture'},
      ),
      type: DioExceptionType.connectionError,
      message: 'message-fixture',
      error: const SocketException('exception-fixture'),
    ));
    expect(item.endpoint,
        'https://fixture-user:fixture-pass@fixture.invalid/user/12345/'
        'token/path-fixture?token=query-fixture#fragment-fixture');
    expect(item.curl, contains('header-fixture'));
    expect(item.curl, contains('body-fixture'));
    expect(item.requestDetails, contains('query-fixture'));
    expect(item.errorDetails, contains('message-fixture'));
    expect(item.errorDetails, contains('exception-fixture'));
    expect(item.errorClass, 'SocketException');
    expect(item.startedAt, isNull);
    expect(item.duration, isNull);
  });

  test('缺失或错误开始时间安全降级，校时不会显示负耗时', () {
    for (final start in [
      null,
      'invalid',
      DateTime.now().add(const Duration(days: 1))
    ]) {
      final item = ManaDioFailure.fromException(DioException(
        requestOptions: RequestOptions(
            path: '/public/test', extra: {'manaDioRequestStartTime': start}),
        type: DioExceptionType.cancel,
      ));
      expect(item.duration, start is DateTime ? Duration.zero : isNull);
    }
  });
  test('清空同时删除两类记录，独立无响应缓存只保留最近 1000 条', () {
    collector.addResponse(Response(
        requestOptions: RequestOptions(path: '/response'), statusCode: 200));
    for (var index = 0; index < 1002; index++) {
      collector.onError(
        DioException(
          requestOptions: RequestOptions(path: '/failure/entry-$index'),
          type: DioExceptionType.connectionTimeout,
        ),
        _ErrorHandler(),
      );
    }
    expect(collector.responses.value, hasLength(1));
    expect(collector.failures.value, hasLength(1000));
    expect(collector.failures.value.first.endpoint, '/failure/entry-2');
    expect(collector.failures.value.last.endpoint, '/failure/entry-1001');
    expect(() => collector.failures.value.clear(), throwsUnsupportedError);
    collector.clear();
    expect(collector.responses.value, isEmpty);
    expect(collector.failures.value, isEmpty);
  });

  test('前置拦截没有开始时间仍可记录，原请求修改不会污染快照', () {
    final request = RequestOptions(path: '/public/original');
    collector.onError(
      DioException(requestOptions: request, type: DioExceptionType.cancel),
      _ErrorHandler(),
    );
    request.path = '/public/changed';
    request.headers['Authorization'] = 'fixture-private';
    final item = collector.failures.value.single;
    expect(item.endpoint, '/public/original');
    expect(item.curl, contains('/public/original'));
    expect(item.curl, isNot(contains('fixture-private')));
    expect(item.startedAt, isNull);
    expect(item.duration, isNull);
    expect(item.errorClass, isNull);
  });

  test('完整路径保留，不合法 URI 不影响原错误传播', () {
    for (final segment in [
      'fixture@example.invalid',
      '0x1234567890abcdef1234567890abcdef12345678',
      'A' * 44,
      '12345678-abcd-1234-abcd-123456789abc',
    ]) {
      final item = ManaDioFailure.fromException(DioException(
        requestOptions: RequestOptions(path: '/public/$segment'),
      ));
      expect(item.endpoint, '/public/$segment');
    }
    final invalid = ManaDioFailure.fromException(DioException(
      requestOptions: RequestOptions(path: 'http://[invalid'),
    ));
    expect(invalid.endpoint, 'http://[invalid');
    expect(invalid.curl, contains('cURL unavailable'));
  });
}
