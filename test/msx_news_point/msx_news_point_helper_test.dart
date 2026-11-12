import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

void main() {
  group('MSXNewsPointHelper Tests', () {
    test('decodeHtml should restore unicode escape sequences', () {
      const escaped = r'\u003cp\u003eHello \u0026 Welcome\u003c/p\u003e';
      final decoded = MSXNewsPointHelper.decodeHtml(escaped);
      expect(decoded, '<p>Hello & Welcome</p>');
    });

    test('decodeHtml with empty string should return empty string', () {
      expect(MSXNewsPointHelper.decodeHtml(''), '');
    });

    test('normalizeImageUrl should replace outdated domain with CDN domain',
        () {
      const url1 = 'https://mystonks.org/assets/cover.png';
      expect(
        MSXNewsPointHelper.normalizeImageUrl(url1),
        'https://app1.fdahuiugga2da9cc.com/assets/cover.png',
      );

      const url2 = 'https://testv2.test9529.xyz/images/pic.jpg';
      expect(
        MSXNewsPointHelper.normalizeImageUrl(url2),
        'https://app1.fdahuiugga2da9cc.com/images/pic.jpg',
      );
    });

    test('normalizeImageUrl should keep valid url unchanged', () {
      const normalUrl = 'https://app1.fdahuiugga2da9cc.com/banner.png';
      expect(MSXNewsPointHelper.normalizeImageUrl(normalUrl), normalUrl);

      const otherUrl = 'https://cdn.example.com/logo.png';
      expect(MSXNewsPointHelper.normalizeImageUrl(otherUrl), otherUrl);
      expect(MSXNewsPointHelper.normalizeImageUrl(null), isNull);
    });

    test(
        'normalizeContentHtml should decode tags and replace image domains together',
        () {
      const rawHtml =
          r'\u003cdiv\u003e\u003cimg src="https://mystonks.org/img1.png" /\u003e\u003c/div\u003e';
      final result = MSXNewsPointHelper.normalizeContentHtml(rawHtml);
      expect(
        result,
        '<div><img src="https://app1.fdahuiugga2da9cc.com/img1.png" /></div>',
      );
    });
  });

  group('MSXNewsPointHelper.klineSymbol', () {
    test('lowercases, cuts symbol suffix and appends _usdt', () {
      final cases = {
        'NVDA': 'nvda_usdt',
        'AAPL.M-USDT': 'aapl_usdt',
        'googl.m': 'googl_usdt',
        'sol_usdt': 'sol_usdt',
        'BTC/USDT': 'btc_usdt',
        ' TSLA-USD ': 'tsla_usdt',
        'BRK B': 'brk_usdt',
        // 无分隔符的合约代码去掉末尾 usdt，避免重复拼接
        'ETHUSDT': 'eth_usdt',
        'SOLUSDT': 'sol_usdt',
        'GD001': 'gd001_usdt',
      };
      cases.forEach((raw, expected) {
        expect(MSXNewsPointHelper.klineSymbol(raw), expected, reason: raw);
      });
    });

    test('empty or symbol-only input returns empty string', () {
      expect(MSXNewsPointHelper.klineSymbol(''), '');
      expect(MSXNewsPointHelper.klineSymbol('  '), '');
      expect(MSXNewsPointHelper.klineSymbol('.M-USDT'), '');
    });
  });
}
