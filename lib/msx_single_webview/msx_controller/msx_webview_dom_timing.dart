import 'dart:convert';

import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'msx_webview_itrace.dart';

class MSXWebViewDomTiming {
  const MSXWebViewDomTiming._(
    this.url,
    this.startedAt,
    this.readyAt,
    this.navigationUrl,
  );

  final String url;
  final int startedAt;
  final int readyAt;
  final String? navigationUrl;

  static const channelName = 'MSXDomTiming';
  static const _script = '''
(() => {
  if (window !== window.top ||
      (location.protocol !== 'http:' && location.protocol !== 'https:')) return;
  document.addEventListener('DOMContentLoaded', () => {
    const startedAt = performance.timeOrigin ?? performance.timing?.navigationStart;
    if (!Number.isFinite(startedAt)) return;
    window.$channelName?.postMessage(JSON.stringify({
      url: location.href,
      startedAt: Math.floor(startedAt),
      readyAt: Date.now(),
    }));
  }, {once: true});
})();
''';

  static const _readScript = '''
(() => {
  const navigation = performance.getEntriesByType('navigation')[0];
  const startedAt = performance.timeOrigin ?? performance.timing?.navigationStart;
  const domStart = navigation?.domContentLoadedEventStart;
  const readyAt = domStart > 0
    ? startedAt + domStart
    : performance.timing?.domContentLoadedEventStart;
  if (!Number.isFinite(startedAt) || !Number.isFinite(readyAt) || readyAt <= 0) return '';
  return JSON.stringify({
    url: location.href,
    navigationUrl: navigation?.name,
    startedAt: Math.floor(startedAt),
    readyAt: Math.floor(readyAt),
  });
})();
''';

  static Future<void> install(
    WebViewController controller,
    void Function(JavaScriptMessage) onReady,
  ) async {
    final platform = controller.platform;
    final int identifier;
    if (platform is AndroidWebViewController) {
      identifier = platform.webViewIdentifier;
    } else if (platform is WebKitWebViewController) {
      identifier = platform.webViewIdentifier;
    } else {
      return;
    }
    await controller.addJavaScriptChannel(channelName,
        onMessageReceived: onReady);
    // 通用容器可加载任意 HTTP(S) 页面。脚本仅在顶层文档采集本地时间，不发网络请求。
    await installWebViewDocumentStartScript(
      webViewIdentifier: identifier,
      origins: const ['*'],
      script: _script,
    );
  }

  static Future<MSXWebViewDomTiming?> read(WebViewController controller) async {
    final result = await controller.runJavaScriptReturningResult(_readScript);
    if (result is! String) return null;
    // Android 保留 evaluateJavascript 的 JSON 字符串外层引号，iOS 直接返回字符串。
    final payload = result.startsWith('"') ? jsonDecode(result) : result;
    return payload is String ? parse(payload) : null;
  }

  static MSXWebViewDomTiming? parse(String message) {
    if (message.length > 8192) return null;
    try {
      final decoded = jsonDecode(message);
      if (decoded is! Map<String, dynamic>) return null;
      final url = decoded['url'];
      final startedAt = decoded['startedAt'];
      final readyAt = decoded['readyAt'];
      final navigationUrl = decoded['navigationUrl'];
      if (url is! String || startedAt is! int || readyAt is! int) return null;
      final uri = Uri.tryParse(url);
      if (uri != null &&
          (uri.scheme == 'http' || uri.scheme == 'https') &&
          uri.host.isNotEmpty &&
          startedAt > 0 &&
          readyAt >= startedAt) {
        return MSXWebViewDomTiming._(
          url,
          startedAt,
          readyAt,
          navigationUrl is String ? navigationUrl : null,
        );
      }
    } on FormatException {
      // 来自页面的无效诊断消息不参与计时。
      return null;
    }
    return null;
  }

  int? elapsedAtReady({
    required int elapsedMs,
    required int measuredAt,
    required int? requestedAt,
  }) {
    if (requestedAt != null && startedAt < requestedAt) return null;
    final delayMs = measuredAt - readyAt;
    return delayMs < 0 || delayMs > elapsedMs ? null : elapsedMs - delayMs;
  }
}
