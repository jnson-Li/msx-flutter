import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_network_metrics.dart';

void main() {
  test('共享目录保留各模块及模拟合约接口分类，移除查询参数和凭证', () {
    for (final path in [
      '/ex/app/public/banner/list',
      '/ex/spot/market/public/ticker/24h',
      '/ex/spot/order/open-order',
      '/ex/spot/balance/fundAccount/balances',
      '/api/v1/ipo/asset/valuation',
      '/api/xcard/card/v2/list',
      '/ex/future-u/market/public/q/kline',
      '/ex/future-c/trade/position/list',
      '/ex/fapp-mock/future-u/user/compat/balance/list',
      '/ex/fapp-mock/future-c/user/welfare/coupon',
    ]) {
      final endpoint = MSXSentryNetworkMetrics.httpsEndpoint(
          Uri.parse('https://user:fixture@example.invalid$path?token=fixture'));
      expect(endpoint.toString(), 'https://example.invalid$path');
    }
  });

  test('目录合并后未知接口仍归一化，且不采集非 HTTPS 地址', () {
    final endpoint = MSXSentryNetworkMetrics.httpsEndpoint(Uri.parse(
        'https://example.invalid/user/fixture-private?token=fixture'));
    expect(endpoint.toString(), 'https://example.invalid/:redacted');
    expect(
        MSXSentryNetworkMetrics.httpsEndpoint(
            Uri.parse('http://example.invalid/ex/app/public/banner/list')),
        isNull);
  });
}
