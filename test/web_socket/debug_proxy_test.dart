import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_apis/web_socket/owned_web_socket_client.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';

import '../msx_common/support/proxy_test_server.dart';

class _NativeHttp extends HttpOverrides {}

void main() {
  late HttpServer server;
  late ProxyTestServer tunnels;
  late ProxyTestCertificate certificate;
  late Uri firstProxy;
  late Uri secondProxy;
  final peers = <WebSocket>[];

  // 真实本机 TLS、CONNECT 和 WebSocket 消息收发，不连接业务域名或输出行情/身份数据。
  setUp(() async {
    certificate = ProxyTestCertificate();
    tunnels = ProxyTestServer();
    await tunnels.start(certificate);
    firstProxy = await tunnels.addProxy();
    secondProxy = await tunnels.addProxy();
    server = await HttpServer.bindSecure(
        InternetAddress.loopbackIPv4, 0, certificate.serverContext);
    server.listen((request) async {
      final peer = await WebSocketTransformer.upgrade(request);
      peers.add(peer);
      peer.listen((message) => peer.add('echo:$message'));
    });
  });
  tearDown(() async {
    for (final peer in peers) {
      await peer.close();
    }
    peers.clear();
    await server.close(force: true);
    await tunnels.close();
  });

  Future<void> exchange(HttpClient client) async {
    final socket = await WebSocket.connect(
        'wss://127.0.0.1:${server.port}/market/market',
        customClient: client);
    try {
      final reply = socket.first;
      socket.add('fixture');
      expect(await reply.timeout(const Duration(seconds: 3)), 'echo:fixture');
    } finally {
      await socket.close();
    }
  }

  test('WSS reconnect reads system and manual proxy changes on the same client',
      () async {
    Uri? systemProxy;
    Uri? manualProxy;
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async => MSXProxySnapshot(
            proxy: systemProxy, context: certificate.trustedContext()));
    await service.refresh();
    final client = HttpOverrides.runWithHttpOverrides(
        () => createWebSocketHttpClient(
            service: service, manualProxy: () => manualProxy),
        _NativeHttp());
    addTearDown(() => client.close(force: true));
    await exchange(client);
    expect(tunnels.tunnels.values.every((count) => count == 0), isTrue);
    systemProxy = firstProxy;
    await service.refresh();
    await exchange(client);
    expect(tunnels.tunnels[firstProxy.port], 1);
    manualProxy = secondProxy;
    await exchange(client);
    expect(tunnels.tunnels[secondProxy.port], 1);
    manualProxy = null;
    await exchange(client);
    expect(tunnels.tunnels[firstProxy.port], 2);
  });

  test(
      'single WSS handshake uses proxy and remains usable after client cleanup',
      () async {
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async => MSXProxySnapshot(
            proxy: firstProxy, context: certificate.trustedContext()));
    await service.refresh();
    final socket = await connectWithOwnedHttpClient(
        'wss://127.0.0.1:${server.port}/market/market',
        clientFactory: () => HttpOverrides.runWithHttpOverrides(
            () => createWebSocketHttpClient(service: service), _NativeHttp()));
    try {
      final reply = socket.first;
      socket.add('fixture');
      expect(await reply.timeout(const Duration(seconds: 3)), 'echo:fixture');
      expect(tunnels.tunnels[firstProxy.port], 1);
    } finally {
      await socket.close();
    }
  });

  test('disabled proxy ignores manual address and rejects untrusted WSS',
      () async {
    final service = MSXDebugProxy(enabled: false);
    final client = HttpOverrides.runWithHttpOverrides(
        () => createWebSocketHttpClient(
            service: service, manualProxy: () => firstProxy),
        _NativeHttp());
    addTearDown(() => client.close(force: true));
    await expectLater(exchange(client), throwsA(isA<HandshakeException>()));
    expect(tunnels.tunnels[firstProxy.port], 0);
  });

  test('enabled proxy rejects untrusted WSS instead of bypassing TLS',
      () async {
    final service = MSXDebugProxy(
        enabled: true, loader: () async => MSXProxySnapshot(proxy: firstProxy));
    await service.refresh();
    final client = HttpOverrides.runWithHttpOverrides(
        () => createWebSocketHttpClient(service: service), _NativeHttp());
    addTearDown(() => client.close(force: true));
    await expectLater(exchange(client), throwsA(isA<HandshakeException>()));
    expect(tunnels.tunnels[firstProxy.port], 1);
  });
}
