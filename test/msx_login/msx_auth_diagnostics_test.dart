import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_auth_diagnostics.dart';

class DiagnosticAdapter implements HttpClientAdapter {
  int status = 200;
  final body = {
    'code': 913,
    'msg': 'fixture-secret',
    'msgInfo': {
      'code': 'RATE_LIMIT',
      'args': {'email': 'fixture-secret'}
    },
    'data': {
      'faCheckId': 'fixture-secret',
      'receiveAddress': 'fixture-secret',
      'code': '654321'
    }
  };
  @override
  Future<ResponseBody> fetch(RequestOptions options,
          Stream<Uint8List>? requestStream, Future<void>? cancelFuture) async =>
      ResponseBody.fromString(jsonEncode(body), status, headers: {
        Headers.contentTypeHeader: ['application/json']
      });
  @override
  void close({bool force = false}) {}
}

void main() {
  // 注册接口也应进入诊断链，但请求 ID、认证选项与完整凭证只能展示类型和长度。
  test('passkey HTTP stages redact registration payloads', () async {
    final logs = <String>[];
    final adapter = DiagnosticAdapter();
    adapter.body['data'] = {
      'requestId': 'secret-request', 'authOptions': 'secret-options',
      'credential': 'secret-credential'
    };
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    dio.interceptors.add(MSXAuthDiagnostics(write: logs.add));
    for (final step in ['registration-begin', 'registration-finish']) {
      await dio.post('/ex/user/user/passkey/$step',
          data: {'requestId': 'secret-request', 'credential': 'secret-credential'},
          options: Options(headers: {'app-os': 'ios', 'tenant-id': '1'}));
    }
    expect(logs.length, 4);
    expect(logs.every((line) => line.startsWith('[Auth passkey HTTP]')), isTrue);
    expect(logs.join(), contains('"app-os":true'));
    expect(logs.join(), contains('"stage":"response"'));
    expect(logs.join(), isNot(contains('secret-')));
  });

  // 使用内存 Adapter 验证真实 Dio 拦截链，默认测试不发网络请求。
  test('请求和业务返回可关联，保留诊断枚举且不修改原始数据', () async {
    final logs = <String>[];
    final adapter = DiagnosticAdapter();
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    dio.interceptors.add(MSXAuthDiagnostics(write: logs.add));
    final body = {
      'codeType': '102',
      'msgType': 2,
      'faCheckId': 'fixture-secret',
      'newLoginPwd': 'fixture-secret',
      'code': '654321'
    };
    final response = await dio.post('/ex/user/msg/doSendCode?codeType=102',
        data: body,
        options: Options(
            headers: {'Authorization': 'fixture-secret', 'device': 'app',
              'reqid': '1234567890abcdef1234567890abcdef'}));
    expect(logs.length, 2);
    expect(logs.join(), contains('"codeType":"102"'));
    expect(logs.join(), contains('"msgType":2'));
    expect(logs.join(), contains('"code":913'));
    expect(logs.join(), contains('"code":"RATE_LIMIT"'));
    expect(logs.join(), isNot(contains('fixture-secret')));
    expect(logs.join(), isNot(contains('654321')));
    expect(logs.join(), contains('"tenant-id":false'));
    expect(logs.every((line) => line.contains('"requestId":1')), isTrue);
    for (final line in logs) {
      final entry = jsonDecode(line.substring('[Auth recovery] '.length));
      expect(entry['gatewayRequestId'], '1234567890abcdef1234567890abcdef');
      expect(DateTime.tryParse(entry['timeUtc']), isNotNull);
      expect(entry['elapsedMs'], greaterThanOrEqualTo(0));
    }
    expect(response.data['data']['faCheckId'], 'fixture-secret');
    expect(body['code'], '654321');
  });

  test('HTTP 失败记录状态与安全错误码，异常继续抛给原调用方', () async {
    final logs = <String>[];
    final adapter = DiagnosticAdapter()..status = 500;
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
      ..httpClientAdapter = adapter;
    addTearDown(() => dio.close());
    dio.interceptors.add(MSXAuthDiagnostics(write: logs.add));
    await expectLater(
        dio.get('/v1/user/user/fa/getFaCheckItem',
            queryParameters: {'faBizType': 13, 'userName': 'fixture-secret'}),
        throwsA(isA<DioException>()));
    expect(logs.last, contains('"stage":"error"'));
    expect(logs.last, contains('"httpStatus":500'));
    expect(logs.join(), isNot(contains('fixture-secret')));
  });

  test('非认证接口不额外记录日志，空数据可安全处理', () async {
    final logs = <String>[];
    final dio = Dio(BaseOptions(baseUrl: 'https://fixture.invalid'))
      ..httpClientAdapter = DiagnosticAdapter();
    addTearDown(() => dio.close());
    dio.interceptors.add(MSXAuthDiagnostics(write: logs.add));
    await dio.get('/public/market');
    expect(logs, isEmpty);
    expect(msxAuthLogValue(null), isNull);
    expect(
        msxAuthLogValue({
          'faItems': [
            {'msgType': 102, 'validateItemType': 0}
          ]
        }),
        {
          'faItems': [
            {'msgType': 102, 'validateItemType': 0}
          ]
        });
  });

  test('邮箱地址只展示掩码，其他身份与凭证不输出原值', () {
    final input = {'userName': 'fixture@example.com', 'receiveAddress': 'x@example.com',
      'email': 'fi***@example.com', 'faCheckId': 'fixture-secret'};
    final logged = msxAuthLogValue(input) as Map;
    expect(logged['userName'], 'f***@example.com');
    expect(logged['receiveAddress'], '***@example.com');
    expect(logged['email'], 'f***@example.com');
    expect(jsonEncode(logged), isNot(contains('fixture-secret')));
    expect(input['userName'], 'fixture@example.com');
    for (final key in ['userName', 'receiveAddress', 'email']) {
      expect(msxAuthLogValue(logged[key], key: key), logged[key]);
    }
    expect(msxAuthLogValue('***@example.com', key: 'email'), '***@example.com');
    expect(msxAuthLogValue('not-an-email', key: 'userName'), isA<Map>());
  });
}
