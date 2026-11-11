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

    test('malformed percent-encoding in symbol falls back to web link', () {
      // 不完整的百分号编码会让 Uri.decodeComponent 抛 FormatException，
      // 点击链接时不能崩溃，应退回应用内网页打开。
      const spotUrl = 'https://msx.com/trade/rwa/spot/NV%E0%A4%A';
      final spot = MSXNewsPointUrlInterceptor.resolve(spotUrl);
      expect(spot.type, MSXNewsPointLinkType.web);
      expect(spot.rawUrl, spotUrl);

      // 单独的 UTF-8 起始字节同样无法解码
      const contractUrl = 'https://msx.com/contract-trading/%C3';
      final contract = MSXNewsPointUrlInterceptor.resolve(contractUrl);
      expect(contract.type, MSXNewsPointLinkType.web);
      expect(contract.rawUrl, contractUrl);
    });

    test('percent-encoded symbol is still decoded', () {
      final res = MSXNewsPointUrlInterceptor.resolve(
          'https://msx.com/trade/rwa/spot/BRK%2EB');
      expect(res.type, MSXNewsPointLinkType.spot);
      expect(res.symbol, 'BRK.B');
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
