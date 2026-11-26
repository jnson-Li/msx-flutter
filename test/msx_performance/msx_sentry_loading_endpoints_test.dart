import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';
import 'package:msx/msx_performance/msx_sentry_pages.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;

void main() {
  const loading = {
    '/main/home': '/ex/app/public/banner/list',
    '/main/market': '/ex/spot/market/public/klines',
    '/main/trade': '/ex/spot/market/public/symbol/fee-rate',
    '/main/assets': '/ex/spot/balance/balance/total',
    '/k-line-main': '/ex/spot/market/public/depth',
    '/stock-k-line': '/ex/spot/market/public/ticker/24h',
    '/k-line-fullscreen': '/ex/future-u/market/public/q/kline',
  };

  MSXSentryHomePerformance monitor(String page, RecordingSpan root,
      {void Function(String, int?, String, String?)? failure}) {
    final config = MSXSentryPages.create(page, '测试');
    return MSXSentryHomePerformance(
      enabled: () => true,
      pagePath: page,
      requestPaths: config.requestPaths,
      postPaths: config.postPaths,
      startTransaction: () => root,
      onHttpFailure: failure,
    );
  }

  for (final page in MSXSentryHomePerformance.pagePaths) {
    testWidgets('$page 排除下单、撤单、转账、绑卡和详情交互接口', (tester) async {
      final root = RecordingSpan();
      var failures = 0;
      final performance =
          monitor(page, root, failure: (_, __, ___, ____) => failures++);
      final load = performance.begin()!;
      // 读写方法必须同时核对；GET 查询也不能仅因“只读”就加入首屏。
      for (final method in ['GET', 'POST', 'PUT', 'DELETE']) {
        for (final path in [
          '/ex/spot/order/order',
          '/ex/spot/order/rwa/order',
          '/ex/future-u/trade/order',
          '/ex/future-u/trade/rwa/order',
          '/ex/spot/order/order/cancel',
          '/api/xcard/card/v2/created',
          '/api/xcard/card/v2/change-email',
          '/api/xcard/card/privacy',
          '/ex/spot/market/public/rwa/content/detail',
          '/ex/spot/market/public/rwa/content/page',
          '/ex/spot/market/public/rwa/financial/latest',
          '/ex/future-u/trade/order/trade-list',
          '/ex/future-u/trade/rwa/order/trade-list',
          '/ex/user/private/userVip/info',
          '/ex/spot/account/trade-deduction/fee',
          '/ex/report/asset/trend',
        ]) {
          expect(performance.request(path, method), isNull,
              reason: '$page: $method $path');
        }
      }
      load.firstFrame();
      await tester.pump(const Duration(seconds: 2));
      expect(root.children, isEmpty);
      expect(root.data['request_count'], 0);
      expect(root.tags['outcome'], 'settled');
      expect(failures, 0);
    });
  }

  for (final item in loading.entries) {
    testWidgets('${item.key} 保留加载查询及其失败上报', (tester) async {
      final root = RecordingSpan();
      final failures = <String>[];
      final performance = monitor(item.key, root,
          failure: (path, _, __, ___) => failures.add(path));
      final load = performance.begin()!;
      load.firstFrame();
      performance.request(item.value, 'GET')!.finish(status: 503);
      await tester.pump(const Duration(seconds: 2));
      expect(root.data['request_count'], 1);
      expect(root.tags['outcome'], 'error');
      expect(failures, [item.value]);
    });
  }

  testWidgets('页面白名单互相隔离，XCard 只保留页面列表和状态 POST 查询', (tester) async {
    for (final item in {
      '/main/market': '/ex/spot/balance/balances',
      '/main/trade': '/api/v1/ipo/asset/valuation',
      '/main/assets': '/ex/spot/market/public/depth',
      '/main/wallet': '/ex/spot/market/public/ticker/24h',
      '/k-line-main': '/ex/spot/asset/asset/analysis',
      '/unknown': '/ex/spot/market/public/depth',
    }.entries) {
      final root = RecordingSpan();
      final performance = monitor(item.key, root);
      final load = performance.begin()!;
      expect(performance.request(item.value, 'GET'), isNull);
      load.finish('cancelled');
    }
    for (final page in MSXSentryHomePerformance.pagePaths) {
      final root = RecordingSpan();
      final performance = monitor(page, root);
      final load = performance.begin()!;
      for (final path in MSXSentryPages.cardQueryPaths) {
        final request = performance.request(path, 'POST');
        if (page == '/main/wallet') {
          expect(request, isNotNull);
          request!.finish(status: 200);
        } else {
          expect(request, isNull);
        }
      }
      load.finish('cancelled');
    }
  });
}
