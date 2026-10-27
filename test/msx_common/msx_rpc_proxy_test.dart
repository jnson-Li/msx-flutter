import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';
import 'support/proxy_test_server.dart';
import 'package:msx/msx_web3_wallet/msx_onchain/msx_request/msx_base_rpc_request.dart';

void main() {
  // 通过真实 RPC Dio 验证调试采集器不会阻断成功或错误链，网络只限本机。
  test('RPC debug adapter completes requests and propagates connection errors',
      () async {
    final certificate = ProxyTestCertificate();
    final server = ProxyTestServer();
    await server.start(certificate);
    final proxy = await server.addProxy();
    final service = MSXDebugProxy(
        enabled: true,
        loader: () async => MSXProxySnapshot(
            proxy: proxy, context: certificate.trustedContext()));
    await service.refresh();
    final url = server.uri.toString();
    final request = MSXRpcRequest.internal();
    request.dio.httpClientAdapter = msxCreateNetworkAdapter(service: service);
    addTearDown(() async {
      request.dio.close(force: true);
      await server.close();
    });
    final response = await request.dio.post<Map<String, dynamic>>(url, data: {
      'jsonrpc': '2.0',
      'id': 1,
      'method': 'eth_chainId',
      'params': []
    });
    expect(response.data?['result'], '0x1');
    expect(response.extra[HttpClientAdapter.extraKeyHttpVersion], '2.0');
    expect(server.tunnels[proxy.port], 1);
    await server.close();
    request.resetProxy();
    await expectLater(
        request.dio.get<dynamic>(url), throwsA(isA<DioException>()));
  });
}
