import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio/io.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

/// 记录一次请求到达服务端时的方法和请求头，用来断言真实拦截器的最终输出。
class _Captured {
  _Captured(this.method, this.headers);

  final String method;
  final HttpHeaders headers;

  /// 请求头名称不区分大小写，直接按名称读取是否存在。
  bool has(String name) => headers[name] != null;
}

/// 本机明文 HTTP 服务：每个请求返回成功的业务响应，并把请求头暴露给测试。
class _HeaderServer {
  _HeaderServer._(this._server) {
    _subscription = _server.listen((request) async {
      captured.add(_Captured(request.method, request.headers));
      await utf8.decoder.bind(request).drain<void>();
      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.json
        ..write(jsonEncode({'code': 200, 'msg': 'SUCCESS', 'data': {}}));
      await request.response.close();
    });
  }

  final HttpServer _server;
  late final StreamSubscription<HttpRequest> _subscription;
  final captured = <_Captured>[];

  static Future<_HeaderServer> start() async =>
      _HeaderServer._(await HttpServer.bind(InternetAddress.loopbackIPv4, 0));

  String url(String path) => 'http://127.0.0.1:${_server.port}$path';

  Future<void> close() async {
    await _subscription.cancel();
    await _server.close(force: true);
  }
}

// 拦截器链依赖 WidgetsBinding，因此需要初始化测试 Binding；它会把全局 HttpClient
// 换成固定返回 400 的替身，所以在 setUpAll 里恢复真实 HttpClient，让请求头真正发到
// 本机服务。这里只验证最终发出的请求头，不访问任何外部网络。
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() => HttpOverrides.global = null);

  // 主 Dio 默认走 HTTP/2，无法连接本机明文测试服务；只替换传输层，
  // 拦截器链保持生产实现。服务端口随机，不访问任何外部网络。
  setUp(() {
    MSXRequest().dioForTesting.httpClientAdapter = IOHttpClientAdapter();
  });
  // 风控 SDK 下线后，请求头不应再出现设备指纹字段。
  const removedHeader = 'X-FINGER-TOKEN';

  tearDown(() {
    MSXRequest().userInfo = null;
  });

  Future<_HeaderServer> startServer() async {
    final server = await _HeaderServer.start();
    addTearDown(server.close);
    return server;
  }

  /// 登录态用公开的 userInfo 字段设置，走与生产相同的 Authorization 分支。
  MSXUserInfoModel loggedIn() => MSXUserInfoModel()
    ..token = 'fixture-access-token'
    ..userId = 1001;

  /// 独立 Dio 保留生产拦截器链，只把传输层换成明文 HTTP/1.1 客户端，
  /// 因为默认的 HTTP/2 适配器无法连接本机明文测试服务。
  Dio plainHttpDio() {
    final dio = MSXRequest().createStandaloneDio();
    dio.httpClientAdapter = IOHttpClientAdapter();
    addTearDown(() => dio.close(force: true));
    return dio;
  }

  group('MSXRequest 主 Dio', () {
    test('未登录 POST 不携带设备指纹请求头', () async {
      final server = await startServer();

      await MSXRequest().post(path: server.url('/fixture/post'));

      final request = server.captured.single;
      expect(request.method, 'POST');
      expect(request.has(removedHeader), isFalse);
      // 其余公共请求头不受影响：未登录时 Authorization 为空串。
      expect(request.has('lang'), isTrue);
      expect(request.has('reqid'), isTrue);
      expect(request.headers.value('authorization'), isEmpty);
    });

    test('已登录 POST 不携带设备指纹请求头，鉴权头保持不变', () async {
      final server = await startServer();
      MSXRequest().userInfo = loggedIn();

      await MSXRequest().post(path: server.url('/fixture/post'));

      final request = server.captured.single;
      expect(request.method, 'POST');
      expect(request.has(removedHeader), isFalse);
      expect(request.headers.value('authorization'),
          'Bearer fixture-access-token');
      expect(request.headers.value('userId'), '1001');
    });

    test('GET 请求同样不携带设备指纹请求头', () async {
      final server = await startServer();

      await MSXRequest().get(path: server.url('/fixture/get'));

      final request = server.captured.single;
      expect(request.method, 'GET');
      expect(request.has(removedHeader), isFalse);
    });
  });

  group('MSXRequest.createStandaloneDio', () {
    test('未登录 POST 不携带设备指纹请求头', () async {
      final server = await startServer();
      final dio = plainHttpDio();

      await dio.post<dynamic>(server.url('/fixture/post'), data: {'a': 1});

      final request = server.captured.single;
      expect(request.method, 'POST');
      expect(request.has(removedHeader), isFalse);
      expect(request.has('lang'), isTrue);
    });

    test('已登录 POST 不携带设备指纹请求头，鉴权头保持不变', () async {
      final server = await startServer();
      MSXRequest().userInfo = loggedIn();
      final dio = plainHttpDio();

      await dio.post<dynamic>(server.url('/fixture/post'), data: {'a': 1});

      final request = server.captured.single;
      expect(request.method, 'POST');
      expect(request.has(removedHeader), isFalse);
      expect(request.headers.value('authorization'),
          'Bearer fixture-access-token');
    });
  });
}
