import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http2/transport.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

import 'support/proxy_test_server.dart';

// 本文件不初始化 TestWidgetsFlutterBinding：它会把全局 HttpClient 替换为固定返回 400 的
// 模拟实现，HTTP/1.1 回退链路就不再是真实网络。只放真实协议链路的用例。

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

List<int> _gzipJson(Object value) =>
    gzip.encode(utf8.encode(jsonEncode(value)));

void main() {
  // 用本机真实 TLS 服务走生产适配器（调试代理开启时的同一套连接池），
  // 分别协商 h2 与 http/1.1，验证真实链路下的 gzip 协商和解压，而不是模拟字节。
  group('MSXRequest.getGzipJson 真实协议链路', () {
    late ProxyTestCertificate certificate;

    setUpAll(() => certificate = ProxyTestCertificate());

    Future<_RealClient> realRequest() async {
      final service = MSXDebugProxy(
        enabled: true,
        loader: () async =>
            MSXProxySnapshot(context: certificate.trustedContext()),
      );
      await service.refresh();
      final versions = <String?>[];
      final dio = Dio(BaseOptions(
        connectTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ))
        ..httpClientAdapter = msxCreateNetworkAdapter(service: service)
        ..interceptors.add(InterceptorsWrapper(
          onResponse: (response, handler) {
            versions.add(response.extra[HttpClientAdapter.extraKeyHttpVersion]
                as String?);
            handler.next(response);
          },
          onError: (error, handler) {
            versions.add(error.response
                ?.extra[HttpClientAdapter.extraKeyHttpVersion] as String?);
            handler.next(error);
          },
        ));
      addTearDown(() => dio.close(force: true));
      return _RealClient(
          MSXRequest.forTesting(dio, host: '127.0.0.1'), versions);
    }

    test('HTTP/2：服务端返回 gzip 原文，客户端自行解压', () async {
      final server =
          await _H2GzipServer.start(certificate, _gzipJson(_payload));
      addTearDown(server.close);
      final client = await realRequest();
      final request = client.request;
      final versions = client.versions;

      final result = await request.getGzipJson(
        path: 'https://127.0.0.1:${server.port}$_path',
        queryParameters: _query,
      );

      expect(result, _payload['data']);
      expect(versions, ['2.0']);
      expect(server.acceptEncodings, ['gzip']);
    });

    test('HTTP/1.1 回退：dart:io 自动解压后不会二次解压', () async {
      final server = await _H1GzipServer.start(certificate, 200, _payload);
      addTearDown(server.close);
      final client = await realRequest();
      final request = client.request;
      final versions = client.versions;

      final result = await request.getGzipJson(
        path: 'https://127.0.0.1:${server.port}$_path',
        queryParameters: _query,
      );

      expect(result, _payload['data']);
      expect(versions.single, isNot('2.0'));
      expect(server.acceptEncodings.single, contains('gzip'));
      // 服务端确实压缩发送，说明解压发生在客户端回退链路上。
      expect(server.sentGzip, isTrue);
    });

    test('HTTP/1.1 回退：gzip 压缩的 500 错误体可读', () async {
      final body = {'code': 500, 'msg': 'internal'};
      final server = await _H1GzipServer.start(certificate, 500, body);
      addTearDown(server.close);
      final client = await realRequest();
      final request = client.request;
      final versions = client.versions;

      await expectLater(
        request.getGzipJson(
          path: 'https://127.0.0.1:${server.port}$_path',
          queryParameters: _query,
        ),
        throwsA(isA<DioException>()
            .having((e) => e.response?.statusCode, 'statusCode', 500)
            .having((e) => e.response?.data, 'data', body)),
      );
      expect(versions.single, isNot('2.0'));
    });
  });
}

/// 真实链路测试用的请求对象，附带每次响应协商出的 HTTP 版本。
class _RealClient {
  _RealClient(this.request, this.versions);

  final MSXRequest request;
  final List<String?> versions;
}

/// 只协商 http/1.1 的本机 TLS 服务，手动 gzip 响应体，迫使客户端走回退适配器。
class _H1GzipServer {
  _H1GzipServer._(this._server);

  final HttpServer _server;
  final List<String> acceptEncodings = [];
  bool sentGzip = false;

  int get port => _server.port;

  static Future<_H1GzipServer> start(
    ProxyTestCertificate certificate,
    int status,
    Object body,
  ) async {
    certificate.serverContext.setAlpnProtocols(['http/1.1'], true);
    final server = await HttpServer.bindSecure(
      InternetAddress.loopbackIPv4,
      0,
      certificate.serverContext,
    );
    final result = _H1GzipServer._(server);
    server.listen((request) async {
      final encoding = request.headers.value(HttpHeaders.acceptEncodingHeader);
      result.acceptEncodings.add(encoding ?? '');
      request.response
        ..statusCode = status
        ..headers.contentType = ContentType.json
        ..headers.set(HttpHeaders.contentEncodingHeader, 'gzip');
      result.sentGzip = true;
      request.response.add(_gzipJson(body));
      await request.response.close();
    });
    return result;
  }

  Future<void> close() => _server.close(force: true);
}

/// 只协商 h2 的本机 TLS 服务，返回 gzip 字节并带 content-encoding: gzip。
class _H2GzipServer {
  _H2GzipServer._(this._server);

  final SecureServerSocket _server;
  final List<ServerTransportConnection> _connections = [];
  final List<String> acceptEncodings = [];

  int get port => _server.port;

  static Future<_H2GzipServer> start(
    ProxyTestCertificate certificate,
    List<int> body,
  ) async {
    certificate.serverContext.setAlpnProtocols(['h2'], true);
    final socketServer = await SecureServerSocket.bind(
      InternetAddress.loopbackIPv4,
      0,
      certificate.serverContext,
      supportedProtocols: ['h2'],
    );
    final result = _H2GzipServer._(socketServer);
    socketServer.listen((socket) {
      final connection = ServerTransportConnection.viaSocket(socket);
      result._connections.add(connection);
      connection.incomingStreams.listen((stream) {
        stream.incomingMessages.listen((message) {
          if (message is HeadersStreamMessage) {
            for (final header in message.headers) {
              if (ascii.decode(header.name) == 'accept-encoding') {
                result.acceptEncodings.add(utf8.decode(header.value));
              }
            }
          }
        }, onDone: () {
          stream.sendHeaders([
            Header.ascii(':status', '200'),
            Header.ascii('content-type', 'application/json'),
            Header.ascii('content-encoding', 'gzip'),
          ]);
          stream.sendData(body, endStream: true);
        });
      });
    });
    return result;
  }

  Future<void> close() async {
    for (final connection in _connections) {
      await connection.finish();
    }
    await _server.close();
  }
}
