import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_rwa/msx_rwa_page_refresh_policy.dart';

void main() {
  test(
      'first visibility uses initialization and repeated visibility is ignored',
      () {
    final policy = MSXRwaPageRefreshPolicy();
    expect(policy.onVisible(), isFalse);
    expect(policy.onVisible(), isFalse);
  });

  test('every return refreshes even when the previous load failed', () {
    final policy = MSXRwaPageRefreshPolicy();
    policy.onVisible();
    // 加载失败不会阻止页面返回刷新；策略不依赖币对数据或上次成功状态。
    for (var attempt = 0; attempt < 3; attempt++) {
      policy.onInvisible();
      expect(policy.onVisible(), isTrue);
      expect(policy.onVisible(), isFalse);
    }
  });

  test('hidden before first visibility still uses the initialization request',
      () {
    final policy = MSXRwaPageRefreshPolicy();
    policy.onInvisible();
    expect(policy.onVisible(), isFalse);
  });

  test('selecting the RWA trade tab refreshes its kept-alive page', () {
    final trade =
        File('lib/msx_spot_trade/msx_main_trade_page.dart').readAsStringSync();
    final page = File('lib/msx_home_futures/msx_home_futures_page.dart')
        .readAsStringSync();
    final source = File('lib/msx_home_futures/msx_futures_page_list.dart')
        .readAsStringSync();
    expect(
      trade,
      contains('_rwaFuturesPageKey.currentState?.refreshRwaPageConfig()'),
    );
    expect(page, contains('key: widget.pageListKey'));
    expect(source, contains('void refreshRwaPageConfig()'));
    expect(source, contains('if (_configRequestPending || !mounted) return;'));
    // 重新选中保活页仍执行配置初始化，但有效目录应复用；只有显式重试强制刷新。
    final refreshStart = source.indexOf('void refreshRwaPageConfig()');
    final refreshEnd = source.indexOf(
        'void validateAccountOnTradeTabSelected()', refreshStart);
    expect(source.substring(refreshStart, refreshEnd), contains('_initPageData();'));
    final initStart = source.indexOf('Future<void> _initPageData(');
    // 暖缓存和强刷的实际行为由 msx_rwa_trade_warm_directory_test.dart 验证。
    expect(
      source.substring(initStart, refreshStart),
      matches(RegExp(
        r'noCache:\s*shouldRefreshFuturesDirectory\(\s*widget\.coinType,\s*'
        r'forceRefresh:\s*forceConfigRefresh,?\s*\)',
      )),
    );
    expect(source, contains('onRetry: () => _initPageData(forceConfigRefresh: true)'));
  });
}
