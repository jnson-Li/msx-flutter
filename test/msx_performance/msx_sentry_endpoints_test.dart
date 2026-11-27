import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_network_metrics.dart';

void main() {
  test('固定业务路径自动提供标签并移除查询参数和锚点', () {
    for (final path in [
      '/serverStatus',
      '/ex/app/new-api',
      '/ex/spot/market/public/ticker/24h',
      '/ex/fapp-mock/future-c/user/welfare/coupon',
    ]) {
      final route = MSXSentryNetworkMetrics.routeFor('$path?token=fixture#private');
      expect(route, path);
    }
  });

  test('动态和外部接口采用调用方声明的模板', () {
    const template = '/news/:articleId';
    final uri = Uri.parse(
        'https://user:fixture@example.invalid/news/private?token=fixture');
    expect(MSXSentryNetworkMetrics.routeFor(uri.toString(),
        routeTemplate: template), template);
    expect(MSXSentryNetworkMetrics.httpsEndpoint(uri, route: template)
        .toString(), 'https://example.invalid$template');
    expect(MSXSentryNetworkMetrics.httpsEndpoint(uri, route: 'other')
        .toString(), 'https://example.invalid/:path-hidden');
  });

  test('异常路径或不安全模板不输出原始值', () {
    expect(MSXSentryNetworkMetrics.routeFor('https://example.invalid/secret'),
        'other');
    expect(MSXSentryNetworkMetrics.routeFor('/detail/123456789'),
        '/detail/:path-hidden');
    expect(MSXSentryNetworkMetrics.routeFor('/detail/private%2Fvalue'),
        '/detail/:path-hidden');
    expect(MSXSentryNetworkMetrics.routeFor('/detail/a',
        routeTemplate: '/detail/:id?token=fixture'), 'other');
    expect(
        MSXSentryNetworkMetrics.httpsEndpoint(
            Uri.parse('http://example.invalid/news'), route: '/news'),
        isNull);
  });
}
