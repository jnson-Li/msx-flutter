// ignore_for_file: depend_on_referenced_packages
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_dom_timing.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart'
    show JavaScriptChannelParams;
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

class _Platform extends Fake implements WebKitWebViewController {
  JavaScriptChannelParams? channel;
  String timingResult = '';

  @override
  Future<Object> runJavaScriptReturningResult(String javaScript) async {
    expect(javaScript, contains('domContentLoadedEventStart'));
    return timingResult;
  }

  @override
  int get webViewIdentifier => 17;

  @override
  Future<void> addJavaScriptChannel(JavaScriptChannelParams params) async {
    channel = params;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('先注册消息接收，再安装顶层文档的 DOMContentLoaded 监听', () async {
    final platform = _Platform();
    final controller = WebViewController.fromPlatform(platform);
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const channel = MethodChannel('msx/webview_itrace');
    MethodCall? install;
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(platform.channel?.name, MSXWebViewDomTiming.channelName);
      install = call;
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    String? message;
    await MSXWebViewDomTiming.install(controller, (event) {
      message = event.message;
    });
    expect(install?.method, 'install');
    final args = install?.arguments as Map;
    expect(args['webViewIdentifier'], 17);
    expect(args['script'], contains('window !== window.top'));
    expect(args['script'], contains("addEventListener('DOMContentLoaded'"));
    expect(args['script'], contains('window.MSXDomTiming?.postMessage'));
    platform.channel!.onMessageReceived(
      const JavaScriptMessage(message: 'fixture'),
    );
    expect(message, 'fixture');
  });

  test('读取浏览器计时，兼容平台返回 JSON 字符串的两种形式', () async {
    final platform = _Platform();
    final controller = WebViewController.fromPlatform(platform);
    final payload = jsonEncode({
      'url': 'https://example.com/benefit-center',
      'startedAt': 100,
      'readyAt': 300,
    });
    for (final result in [payload, jsonEncode(payload)]) {
      platform.timingResult = result;
      final timing = await MSXWebViewDomTiming.read(controller);
      expect(timing?.readyAt, 300);
    }
  });
}
