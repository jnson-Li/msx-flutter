import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_single_webview/msx_controller/msx_webview_controller.dart';

void main() {
  group('resolveWebViewReloadUrlOnLogin', () {
    test('登录成功时优先重载当前页面', () {
      expect(
        resolveWebViewReloadUrlOnLogin(
          isLogin: true,
          currentUrl: 'https://h5.x.com/batch?hidNav=true',
          sourceUrl: 'https://h5.x.com/market/chance-list',
        ),
        'https://h5.x.com/batch?hidNav=true',
      );
    });

    test('当前地址为空时回退入口地址', () {
      expect(
        resolveWebViewReloadUrlOnLogin(
          isLogin: true,
          currentUrl: '',
          sourceUrl: 'https://h5.x.com/market/chance-list',
        ),
        'https://h5.x.com/market/chance-list',
      );
    });

    test('退出登录不重载', () {
      expect(
        resolveWebViewReloadUrlOnLogin(
          isLogin: false,
          currentUrl: 'https://h5.x.com/batch',
          sourceUrl: 'https://h5.x.com/market/chance-list',
        ),
        isNull,
      );
    });

    test('没有任何可用地址时不重载', () {
      expect(
        resolveWebViewReloadUrlOnLogin(isLogin: true),
        isNull,
      );
    });
  });
}
