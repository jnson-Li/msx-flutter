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

  group('resolveWebViewLoginReload', () {
    const current = 'https://h5.x.com/market/chance-details/1?hidNav=true';

    test('页面已可见时立即重载（Android：登录页先退栈、登录事件后到）', () {
      final plan = resolveWebViewLoginReload(
        isLogin: true,
        pageVisible: true,
        currentUrl: current,
      );
      expect(plan, isNotNull);
      expect(plan!.url, current);
      expect(plan.immediate, isTrue);
    });

    test('页面仍被登录页覆盖时等待 visible 再重载（iOS：事件先到）', () {
      final plan = resolveWebViewLoginReload(
        isLogin: true,
        pageVisible: false,
        currentUrl: current,
      );
      expect(plan, isNotNull);
      expect(plan!.url, current);
      expect(plan.immediate, isFalse);
    });

    test('当前地址为空时回退入口地址', () {
      final plan = resolveWebViewLoginReload(
        isLogin: true,
        pageVisible: true,
        sourceUrl: 'https://h5.x.com/market/chance-list',
      );
      expect(plan!.url, 'https://h5.x.com/market/chance-list');
    });

    test('退出登录或无地址时无重载计划', () {
      expect(
        resolveWebViewLoginReload(
            isLogin: false, pageVisible: true, currentUrl: current),
        isNull,
      );
      expect(
        resolveWebViewLoginReload(isLogin: true, pageVisible: true),
        isNull,
      );
    });
  });
}
