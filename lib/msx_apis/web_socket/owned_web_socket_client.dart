import 'dart:io';

import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_common/msx_request/msx_debug_proxy.dart';

/// WSS 显式使用调试代理和信任上下文，不依赖 Dart WebSocket 的共享 HttpClient。
/// 自动重连复用客户端时重新读取代理地址；商店包不使用系统或手动调试代理。
HttpClient createWebSocketHttpClient({
  MSXDebugProxy? service,
  Uri? Function()? manualProxy,
}) {
  final proxy = service ?? MSXDebugProxy.instance;
  Uri? readManualProxy() => manualProxy != null
      ? manualProxy()
      : msxParseProxy(MSXDevToolConfig.proxyIp, MSXDevToolConfig.proxyPort);
  final client = proxy.createClient(readManualProxy());
  if (proxy.enabled) {
    client.findProxy = (_) =>
        MSXDebugProxy.proxyDirective(readManualProxy() ?? proxy.proxy);
  }
  return client;
}

/// 单次握手专用客户端：成功时底层 Socket 已交给 WebSocket，失败时强制释放
/// HTTP 连接资源。旧实现每次重连只创建不关闭，资源释放依赖底层隐式清理。
/// connector/clientFactory 用于隔离网络测试；调用者不得传入其他请求共享的客户端。
Future<WebSocket> connectWithOwnedHttpClient(
  String host, {
  HttpClient Function()? clientFactory,
  Future<WebSocket> Function(String, HttpClient)? connector,
}) async {
  final client = (clientFactory ?? createWebSocketHttpClient)();
  try {
    configureWebSocketHttpClient(client, const Duration(seconds: 8));
    return await (connector != null
        ? connector(host, client)
        : WebSocket.connect(host,
            customClient: client,
            headers: {'Sec-WebSocket-Extensions': 'permessage-deflate'}));
  } finally {
    // 只能用于单次握手；自动重连组件还会再次使用客户端，不能调用后立即关闭。
    client.close(force: true);
  }
}

/// 仅配置握手超时；代理与证书由专用客户端统一处理，保留正常 TLS 校验。
void configureWebSocketHttpClient(HttpClient client, Duration timeout) {
  client.connectionTimeout = timeout;
}
