import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

/// 仅暗黑主题 H5（福利中心）的识别与状态栏覆盖决策单测。
void main() {
  group('isDarkOnlyWebViewUrl', () {
    test('福利中心入口 URL 识别为仅暗黑主题页面', () {
      expect(
        isDarkOnlyWebViewUrl(
            'https://h5.x.com/zh-CN/benefit-center?hidNav=true'),
        isTrue,
      );
      expect(isDarkOnlyWebViewUrl('https://h5.x.com/en/benefit-center/detail'),
          isTrue);
    });

    test('支持忽略路径大小写识别', () {
      expect(
        isDarkOnlyWebViewUrl(
            'https://h5.x.com/zh-CN/Benefit-Center?hidNav=true'),
        isTrue,
      );
      expect(
        isDarkOnlyWebViewUrl('https://h5.x.com/en/BENEFIT-CENTER/detail'),
        isTrue,
      );
      expect(
        isDarkOnlyWebViewUrl('https://h5.x.com/benefit-Center'),
        isTrue,
      );
    });

    test('其他 H5 页面保持跟随 App 主题', () {
      expect(isDarkOnlyWebViewUrl('https://h5.x.com/zh-CN/preipo?hidNav=true'),
          isFalse);
      expect(
        isDarkOnlyWebViewUrl(
            'https://h5.x.com/zh-CN/activity/coupon?hidNav=true&page=weal'),
        isFalse,
      );
    });

    test('仅匹配完整路径段，不误判相似路径或参数', () {
      expect(isDarkOnlyWebViewUrl('https://h5.x.com/zh-CN/benefit-center-v2'),
          isFalse);
      expect(
        isDarkOnlyWebViewUrl('https://h5.x.com/zh-CN/home?from=benefit-center'),
        isFalse,
      );
    });

    test('空值与非法 URL 返回 false', () {
      expect(isDarkOnlyWebViewUrl(null), isFalse);
      expect(isDarkOnlyWebViewUrl(''), isFalse);
      expect(isDarkOnlyWebViewUrl('http://[::1'), isFalse);
    });
  });

  group('shouldForceLightStatusBar', () {
    test('日间模式下仅暗黑页面隐藏原生导航栏时强制浅色状态栏', () {
      expect(
        shouldForceLightStatusBar(
            darkOnlyPage: true, hideNav: true, appDarkMode: false),
        isTrue,
      );
    });

    test('显示原生导航栏时由 AppBar 按 App 主题控制，不覆盖', () {
      expect(
        shouldForceLightStatusBar(
            darkOnlyPage: true, hideNav: false, appDarkMode: false),
        isFalse,
      );
    });

    test('暗黑模式本身为浅色状态栏，无需覆盖', () {
      expect(
        shouldForceLightStatusBar(
            darkOnlyPage: true, hideNav: true, appDarkMode: true),
        isFalse,
      );
    });

    test('普通 H5 页面不覆盖状态栏', () {
      expect(
        shouldForceLightStatusBar(
            darkOnlyPage: false, hideNav: true, appDarkMode: false),
        isFalse,
      );
    });
  });
}
