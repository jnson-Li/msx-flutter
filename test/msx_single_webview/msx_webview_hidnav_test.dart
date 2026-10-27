import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

/// WebView 导航栏显隐（hidNav）解析与三态决策的单测。
///
/// 覆盖场景：
/// - 常规 query / hash 路由（SPA）两种 URL 形态的 hidNav 解析；
/// - 未声明参数时返回 null，由决策层继承当前态（sticky）；
/// - 显式声明覆盖当前态，用于"入口显示 → H5 自绘头部二级页隐藏"的恢复能力。
void main() {
  group('isSupportedInternalWebViewUri', () {
    test('accepts canonical internal links for the app host', () {
      expect(
        isSupportedInternalWebViewUri(
            'msxpro://app.com/notifications?source=h5'),
        isTrue,
      );
    });

    test('rejects another host and regular web links', () {
      expect(isSupportedInternalWebViewUri('msxpro://other.com/notifications'),
          isFalse);
      expect(
          isSupportedInternalWebViewUri('https://app.com/notifications'),
          isFalse);
    });
  });

  group('parseHidNavFromUrl', () {
    test('常规 query 显式 true/false 正确解析', () {
      expect(parseHidNavFromUrl('https://h5.x.com/preipo/detail?hidNav=true'),
          isTrue);
      expect(parseHidNavFromUrl('https://h5.x.com/preipo/detail?hidNav=false'),
          isFalse);
    });

    test('preipo 入口 URL（hidNav=false）解析为显式 false', () {
      expect(
          parseHidNavFromUrl('https://h5.x.com/preipo?hidNav=false'), isFalse);
    });

    test('未携带 hidNav 参数返回 null（sticky 继承当前态）', () {
      expect(parseHidNavFromUrl('https://h5.x.com/preipo/detail'), isNull);
      expect(parseHidNavFromUrl('https://h5.x.com/preipo'), isNull);
    });

    test('参数大小写与 1/0 兼容 toBool 语义', () {
      expect(parseHidNavFromUrl('https://h5.x.com/a?hidNav=TRUE'), isTrue);
      expect(parseHidNavFromUrl('https://h5.x.com/a?hidNav=True'), isTrue);
      expect(parseHidNavFromUrl('https://h5.x.com/a?hidNav=1'), isTrue);
      expect(parseHidNavFromUrl('https://h5.x.com/a?hidNav=0'), isFalse);
    });

    test('hash 路由：参数位于 fragment 内可解析', () {
      expect(parseHidNavFromUrl('https://h5.x.com/preipo#/detail?hidNav=true'),
          isTrue);
      expect(parseHidNavFromUrl('https://h5.x.com/preipo#/detail?hidNav=false'),
          isFalse);
      expect(parseHidNavFromUrl('https://h5.x.com/preipo#/detail'), isNull);
    });

    test('hash 路由 fragment 内带路径与多参数', () {
      expect(
        parseHidNavFromUrl(
            'https://h5.x.com/preipo#/detail/1?amount=10&hidNav=true'),
        isTrue,
      );
    });

    test('主 query 优先于 fragment 内参数', () {
      expect(
        parseHidNavFromUrl('https://h5.x.com/a?hidNav=false#/b?hidNav=true'),
        isFalse,
      );
    });

    test('非法与空输入返回 null', () {
      expect(parseHidNavFromUrl(null), isNull);
      expect(parseHidNavFromUrl(''), isNull);
      expect(parseHidNavFromUrl('about:blank'), isNull);
    });
  });

  group('resolveHidNavDecision 三态决策', () {
    test('显式声明生效：true/false 均覆盖当前态', () {
      expect(resolveHidNavDecision(declared: true, current: false), isTrue);
      expect(resolveHidNavDecision(declared: false, current: true), isFalse);
    });

    test('未声明继承当前态（sticky），避免重定向丢参导致导航栏闪现', () {
      expect(resolveHidNavDecision(declared: null, current: false), isFalse);
      expect(resolveHidNavDecision(declared: null, current: true), isTrue);
    });
  });
}
