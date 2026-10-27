import 'dart:async';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:dio_http2_adapter/dio_http2_adapter.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'support/proxy_test_server.dart';

void main() {
  test('validates proxy host and port without accepting PAC injection', () {
    expect(msxParseProxy('127.0.0.1', '8888')?.port, 8888);
    expect(msxParseProxy('::1', '8888')?.host, '::1');
    for (final port in ['', 'zero', '0', '-1', '65536']) {
      expect(msxParseProxy('localhost', port), isNull);
    }
    for (final host in [
      '',
      'a;DIRECT',
      'http://a',
      'user@host',
      'a b',
      '[bad',
      'host:8888'
    ]) {
      expect(msxParseProxy(host, '8888'), isNull);
    }
  });

  test('disabled DevTool never reads native settings and retains HTTP/2',
      () async {
    var calls = 0;
    final service = MSXDebugProxy(
        enabled: false,
        loader: () async {
          calls++;
          return MSXProxySnapshot(proxy: Uri.parse('http://localhost:8888'));
        });
    await service.initialize();
    await service.refresh();
    final adapter = msxCreateNetworkAdapter(
        service: service,
        manualProxy: () => Uri.parse('http://localhost:9999'));
    expect(adapter, isA<Http2Adapter>());
    expect(service.proxy, isNull);
    expect(calls, 0);
    adapter.close();
  });

  test('late refresh cannot overwrite newer network configuration', () async {
    final first = Completer<MSXProxySnapshot>();
    var calls = 0;
    final service = MSXDebugProxy(
        enabled: true,
        loader: () {
          if (calls++ == 0) return first.future;
          return Future.value(
              MSXProxySnapshot(proxy: Uri.parse('http://new:8888')));
        });
    final pending = service.refresh();
    await service.refresh();
    first.complete(MSXProxySnapshot(proxy: Uri.parse('http://old:8888')));
    await pending;
    expect(service.proxy?.host, 'new');
  });

  test('native failure removes stale proxy and retains safe direct fallback',
      () async {
    var fail = false;
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async {
          if (fail) throw StateError('synthetic native failure');
          return MSXProxySnapshot(proxy: Uri.parse('http://localhost:8888'));
        });
    await service.refresh();
    fail = true;
    await service.refresh();
    expect(service.proxy, isNull);
    expect(MSXDebugProxy.proxyDirective(service.proxy), 'DIRECT');
  });

  // 用真实 TLS、CONNECT 与 HTTP/2 服务验证代理路由，不能仅断言适配器类型。
  test(
      'HTTP/2 survives direct/system/manual proxy changes for existing clients',
      () async {
    final certificate = ProxyTestCertificate();
    final server = ProxyTestServer();
    await server.start(certificate);
    final system = await server.addProxy();
    final manual = await server.addProxy();
    Uri? systemProxy;
    Uri? manualProxy;
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async => MSXProxySnapshot(
            proxy: systemProxy, context: certificate.trustedContext()));
    final clients = List.generate(
        2,
        (_) => Dio(BaseOptions(
              connectTimeout: const Duration(seconds: 3),
              receiveTimeout: const Duration(seconds: 3),
            ))
              ..httpClientAdapter = msxCreateNetworkAdapter(
                  service: service, manualProxy: () => manualProxy));
    addTearDown(() async {
      for (final client in clients) {
        client.close(force: true);
      }
      await server.close();
    });
    Future<void> request() async {
      for (final client in clients) {
        final response =
            await client.get<Map<String, dynamic>>(server.uri.toString());
        expect(response.data?['result'], '0x1');
        expect(response.extra[HttpClientAdapter.extraKeyHttpVersion], '2.0');
      }
    }

    await service.refresh();
    await request();
    expect(server.tunnels.values, everyElement(0));
    systemProxy = system;
    await service.refresh();
    await request();
    expect(server.tunnels[system.port], 2);
    manualProxy = manual;
    await request();
    expect(server.tunnels[manual.port], 2);
    manualProxy = null;
    await request();
    expect(server.tunnels[system.port], 4);
    systemProxy = null;
    await service.refresh();
    await request();
    expect(server.tunnels[system.port], 4);
    expect(server.selectedProtocols, everyElement('h2'));
  });

  test('proxy rotation does not interrupt an in-flight HTTP/2 response',
      () async {
    final certificate = ProxyTestCertificate();
    final server = ProxyTestServer()..holdResponse = Completer<void>();
    await server.start(certificate);
    final proxy = await server.addProxy();
    Uri? selectedProxy;
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async => MSXProxySnapshot(
            proxy: selectedProxy, context: certificate.trustedContext()));
    await service.refresh();
    final client = Dio()
      ..httpClientAdapter = msxCreateNetworkAdapter(service: service);
    addTearDown(() async {
      client.close(force: true);
      await server.close();
    });
    final pending = client.get<dynamic>(server.uri.resolve('/hold').toString());
    await server.heldRequest.future.timeout(const Duration(seconds: 3));
    selectedProxy = proxy;
    await service.refresh();
    final next = await client.get<dynamic>(server.uri.toString());
    expect(next.extra[HttpClientAdapter.extraKeyHttpVersion], '2.0');
    expect(server.tunnels[proxy.port], 1);
    server.holdResponse!.complete();
    expect((await pending).extra[HttpClientAdapter.extraKeyHttpVersion], '2.0');
  });

  test('HTTP/2 rejects untrusted certificates through the proxy', () async {
    final server = ProxyTestServer();
    await server.start(ProxyTestCertificate());
    final proxy = await server.addProxy();
    final service = MSXDebugProxy(
        enabled: true, loader: () async => MSXProxySnapshot(proxy: proxy));
    await service.refresh();
    final client = Dio()
      ..httpClientAdapter = msxCreateNetworkAdapter(service: service);
    addTearDown(() async {
      client.close(force: true);
      await server.close();
    });
    await expectLater(
        client.get<dynamic>(server.uri.toString()),
        throwsA(isA<DioException>().having(
            (error) => error.error, 'TLS failure', isA<HandshakeException>())));
    expect(server.tunnels[proxy.port], 1);
  });

  test('HTTP/1.1 fallback keeps proxy and trusted certificate settings',
      () async {
    final certificate = ProxyTestCertificate();
    certificate.serverContext.setAlpnProtocols(['http/1.1'], true);
    final origin = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4, 0, certificate.serverContext);
    origin.listen((request) async {
      request.response.write('fallback');
      await request.response.close();
    });
    final proxyServer = ProxyTestServer();
    await proxyServer.start(ProxyTestCertificate());
    final proxy = await proxyServer.addProxy();
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async => MSXProxySnapshot(
            proxy: proxy, context: certificate.trustedContext()));
    await service.refresh();
    final client = Dio()
      ..httpClientAdapter = msxCreateNetworkAdapter(service: service);
    addTearDown(() async {
      client.close(force: true);
      await origin.close(force: true);
      await proxyServer.close();
    });
    final response =
        await client.get<String>('https://127.0.0.1:${origin.port}/');
    expect(response.data, 'fallback');
    expect(response.extra[HttpClientAdapter.extraKeyHttpVersion], isNot('2.0'));
    // 首次连接探测 ALPN，随后回退的连接仍经过同一代理。
    expect(proxyServer.tunnels[proxy.port], 2);
  });

  test('client honors zone overrides without disabling certificate validation',
      () async {
    final context = SecurityContext(withTrustedRoots: true);
    final client = _RecordingClient();
    SecurityContext? receivedContext;
    final service = MSXDebugProxy(
        enabled: true, loader: () async => MSXProxySnapshot(context: context));
    await service.refresh();
    HttpOverrides.runZoned(() {
      expect(service.createClient(null), same(client));
    }, createHttpClient: (value) {
      receivedContext = value;
      return client;
    });
    expect(receivedContext, same(context));
    expect(client.certificateValidationOverridden, isFalse);
  });

  test('disposed refresh cannot apply late native result', () async {
    final pending = Completer<MSXProxySnapshot>();
    final service = MSXDebugProxy(enabled: true, loader: () => pending.future);
    final refresh = service.refresh();
    await service.dispose();
    pending.complete(MSXProxySnapshot(proxy: Uri.parse('http://old:8888')));
    await refresh;
    expect(service.proxy, isNull);
  });
}

// 捕获敏感 TLS 配置的写入，保证代理接入没有再次引入全量放行证书。
class _RecordingClient implements HttpClient {
  bool certificateValidationOverridden = false;

  @override
  set badCertificateCallback(
      bool Function(X509Certificate, String, int)? value) {
    certificateValidationOverridden = true;
  }

  @override
  set findProxy(String Function(Uri)? value) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}
