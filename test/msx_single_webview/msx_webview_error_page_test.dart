import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';
// 与生产控制器使用相同的 WebView 插件错误类型。
// ignore: depend_on_referenced_packages
import 'package:webview_flutter/webview_flutter.dart';

void main() {
  for (final isIOS in [true, false]) {
    test('主页面超时显示错误页，子资源超时不遮挡页面 (iOS=$isIOS)', () {
      WebResourceError timeout(bool mainFrame) => WebResourceError(
            errorCode: isIOS ? -1001 : -8,
            errorType: WebResourceErrorType.timeout,
            description: 'timeout',
            isForMainFrame: mainFrame,
          );

      expect(shouldShowWebViewErrorPage(timeout(true), isIOS: isIOS), isTrue);
      expect(shouldShowWebViewErrorPage(timeout(false), isIOS: isIOS), isFalse);
      expect(shouldShowWebViewErrorPage(null, isIOS: isIOS), isFalse);
    });
  }

  test('iOS 导航被取消时不显示错误页', () {
    const cancelled = WebResourceError(
      errorCode: -999,
      description: 'cancelled',
      isForMainFrame: true,
    );

    expect(shouldShowWebViewErrorPage(cancelled, isIOS: true), isFalse);
  });

  for (final isIOS in [true, false]) {
    test('未列出的主文档错误仍显示失败页，子资源错误忽略 (iOS=$isIOS)', () {
      WebResourceError error(bool mainFrame) => WebResourceError(
            errorCode: -1011,
            description: 'fixture',
            isForMainFrame: mainFrame,
          );

      expect(shouldShowWebViewErrorPage(error(true), isIOS: isIOS), isTrue);
      expect(shouldShowWebViewErrorPage(error(false), isIOS: isIOS), isFalse);
    });
  }
}
