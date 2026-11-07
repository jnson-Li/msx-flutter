import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:logger/logger.dart';
import 'package:msx/msx_common/logger.dart' as app_logging;
import 'package:msx/msx_common/msx_request/msx_biz_error.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

class _MemoryOutput extends LogOutput {
  final messages = <String>[];
  @override
  void output(OutputEvent event) =>
      messages.add(event.origin.message.toString());
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late _MemoryOutput output;
  // 捕获真实请求链输出，隔离全局 logger，避免测试间串日志。
  setUp(() async {
    final previous = app_logging.logger;
    output = _MemoryOutput();
    final logger = Logger(
        filter: ProductionFilter(), printer: SimplePrinter(), output: output);
    await logger.init;
    app_logging.logger = logger;
    addTearDown(() async {
      app_logging.logger = previous;
      await logger.close();
    });
  });

  MSXRequest client(dynamic body,
      {DioExceptionType? failure, String? message}) {
    // 只替代网络传输，响应解包、错误日志和异常抛出仍走生产实现。
    final dio = Dio()
      ..interceptors.add(InterceptorsWrapper(onRequest: (options, handler) {
        final response = Response<dynamic>(
            requestOptions: options,
            statusCode: failure == null ? 200 : 503,
            data: body);
        if (failure != null) {
          handler.reject(DioException(
              requestOptions: options,
              response: response,
              type: failure,
              message: message));
        } else {
          handler.resolve(response);
        }
      }));
    addTearDown(() => dio.close());
    return MSXRequest.forTesting(dio, host: 'fixture.invalid');
  }

  test('business GET logs reason and redacted body without changing the error',
      () async {
    final body = {
      'code': 500,
      'msg': 'ACCOUNT_TEMPORARILY_UNAVAILABLE',
      'data': {'token': 'fixture-body-secret', 'userId': 'fixture-user'}
    };
    await expectLater(
        client(body).get(path: '/public/config', apiErrorHandler: (_) => true),
        throwsA(isA<MSXJCBizError>()
            .having((e) => e.message, 'original reason', body['msg'])
            .having((e) => identical(e.responseBody, body), 'original body',
                true)));
    final line = output.messages.singleWhere((m) => m.contains('get url ='));
    expect(line, contains('reason = ACCOUNT_TEMPORARILY_UNAVAILABLE'));
    expect(line, contains('error_code = 500'));
    expect(line, contains('responseBody ='));
    expect(line, contains('token: {redacted: true'));
    expect(line, contains('userId: {redacted: true'));
    expect(output.messages.join(), isNot(contains('fixture-body-secret')));
    expect(output.messages.join(), isNot(contains('fixture-user')));
  });

  for (final type in [DioExceptionType.badResponse, DioExceptionType.unknown]) {
    test('Dio $type preserves original message and redacts response body',
        () async {
      const reason = 'Gateway unavailable';
      await expectLater(
          client({'code': 503, 'token': 'fixture-response-secret'},
                  failure: type, message: reason)
              .get(path: '/public/config', apiErrorHandler: (_) => true),
          throwsA(isA<DioException>()
              .having((e) => e.message, 'original reason', reason)));
      final line = output.messages.singleWhere((m) => m.contains('get url ='));
      expect(line, contains('error = Gateway unavailable'));
      expect(line, contains('statusCode = 503'));
      expect(line, contains('responseBody ='));
      expect(line, contains('code: 503'));
      expect(line, contains('token: {redacted: true'));
      expect(
          output.messages.join(), isNot(contains('fixture-response-secret')));
    });
  }

  // 普通异常沿用原来的 error.toString()，不改变解码器的异常实例或抛出流程。
  test('decoder exceptions retain original error details and propagation',
      () async {
    const error = FormatException('Unexpected response format');
    await expectLater(
        client({'code': 200, 'data': {}})
            .get(path: '/public/config', responseDecoder: (_) => throw error),
        throwsA(same(error)));
    final line = output.messages.singleWhere((m) => m.contains('get url ='));
    expect(line, contains('error = $error'));
  });

  test('nested response fields retain the existing redaction policy', () async {
    final body = {
      'code': 500,
      'msg': 'ACCOUNT_BUSY',
      'data': [
        {'password': 'fixture-nested-secret', 'code': '654321'}
      ]
    };
    await expectLater(
        client(body).get(path: '/public/config', apiErrorHandler: (_) => true),
        throwsA(isA<MSXJCBizError>()));
    final line = output.messages.singleWhere((m) => m.contains('get url ='));
    expect(line, contains('reason = ACCOUNT_BUSY'));
    expect(line, contains('responseBody ='));
    expect(line, contains('password: {redacted: true'));
    expect(line, isNot(contains('fixture-nested-secret')));
    expect(line, isNot(contains('654321')));
  });

  test('success emits no GET error diagnostics', () async {
    expect(
        await client({
          'code': 200,
          'data': {'value': 1}
        }).get(path: '/public/config'),
        {'value': 1});
    expect(output.messages.where((m) => m.contains('get url =')), isEmpty);
  });

  // 自定义响应解码器加入后，不能丢失公共 GET 的失败诊断或改变异常实例。
  test('custom decoder business error keeps diagnostics and original instance',
      () async {
    final body = {
      'code': 500,
      'token': 'fixture-decoder-secret',
    };
    late MSXJCBizError original;
    Object? caught;
    await expectLater(
        client({}).get(
            path: '/public/config',
            apiErrorHandler: (error) {
              caught = error;
              return true;
            },
            responseDecoder: (response) {
              original = MSXJCBizError.other(
                  requestOptions: response.requestOptions,
                  code: '500',
                  reason: 'ACCOUNT_BUSY',
                  responseBody: body);
              throw original;
            }),
        throwsA(predicate<Object>((error) => identical(error, original))));
    expect(caught, same(original));
    final line = output.messages.singleWhere((m) => m.contains('get url ='));
    expect(line, contains('reason = ACCOUNT_BUSY'));
    expect(line, contains('responseBody ='));
    expect(line, contains('token: {redacted: true'));
    expect(output.messages.join(), isNot(contains('fixture-decoder-secret')));
  });
}
