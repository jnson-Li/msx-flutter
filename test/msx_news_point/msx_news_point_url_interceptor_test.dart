import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_url_interceptor.dart';

void main() {
  group('MSXNewsPointUrlInterceptor Tests', () {
    test('resolve spot links accurately', () {
      const url1 = 'https://msx.com/trade/rwa/spot/NVDA';
      final res1 = MSXNewsPointUrlInterceptor.resolve(url1);
      expect(res1.type, MSXNewsPointLinkType.spot);
      expect(res1.symbol, 'NVDA');

      const url2 = 'https://www.msx.com/stock-details/AAPL?from=news';
      final res2 = MSXNewsPointUrlInterceptor.resolve(url2);
      expect(res2.type, MSXNewsPointLinkType.spot);
      expect(res2.symbol, 'AAPL');
    });

    test('resolve contract links accurately', () {
      const url1 = 'https://x.msx.com/trade/rwa/contract/TSLA';
      final res1 = MSXNewsPointUrlInterceptor.resolve(url1);
      expect(res1.type, MSXNewsPointLinkType.contract);
      expect(res1.symbol, 'TSLA');

      const url2 = 'https://msx.com/contract-trading/BTC_USDT#kline';
      final res2 = MSXNewsPointUrlInterceptor.resolve(url2);
      expect(res2.type, MSXNewsPointLinkType.contract);
      expect(res2.symbol, 'BTC_USDT');
    });

    test('resolve general web links', () {
      const externalUrl = 'https://google.com/finance';
      final res = MSXNewsPointUrlInterceptor.resolve(externalUrl);
      expect(res.type, MSXNewsPointLinkType.web);
      expect(res.rawUrl, externalUrl);

      const msxNonTradeUrl = 'https://msx.com/about-us';
      final res2 = MSXNewsPointUrlInterceptor.resolve(msxNonTradeUrl);
      expect(res2.type, MSXNewsPointLinkType.web);
    });

    test('reject invalid or dangerous schemes', () {
      expect(
        MSXNewsPointUrlInterceptor.resolve('javascript:alert(1)').type,
        MSXNewsPointLinkType.invalid,
      );
      expect(
        MSXNewsPointUrlInterceptor.resolve('file:///etc/passwd').type,
        MSXNewsPointLinkType.invalid,
      );
      expect(
        MSXNewsPointUrlInterceptor.resolve(null).type,
        MSXNewsPointLinkType.invalid,
      );
      expect(
        MSXNewsPointUrlInterceptor.resolve('').type,
        MSXNewsPointLinkType.invalid,
      );
    });
  });
}
