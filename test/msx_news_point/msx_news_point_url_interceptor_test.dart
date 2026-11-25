import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_link_handler.dart';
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

    test('resolve site-internal article detail links', () {
      // Banner 下发的相对路径，没有域名和 scheme
      final relative = MSXNewsPointUrlInterceptor.resolve('/news-details/23');
      expect(relative.type, MSXNewsPointLinkType.article);
      expect(relative.articleId, 23);

      // 带查询参数的相对路径同样按文章详情处理
      final withQuery =
          MSXNewsPointUrlInterceptor.resolve('/news-details/23?from=banner');
      expect(withQuery.type, MSXNewsPointLinkType.article);
      expect(withQuery.articleId, 23);

      // 站内域名下的绝对地址保持一致的原生跳转行为
      final absolute =
          MSXNewsPointUrlInterceptor.resolve('https://msx.com/news-details/23');
      expect(absolute.type, MSXNewsPointLinkType.article);
      expect(absolute.articleId, 23);
    });

    test('invalid article ids stay unrecognized', () {
      expect(
        MSXNewsPointUrlInterceptor.resolve('/news-details/abc').type,
        MSXNewsPointLinkType.invalid,
      );
      expect(
        MSXNewsPointUrlInterceptor.resolve('/news-details/0').type,
        MSXNewsPointLinkType.invalid,
      );
      // 其他相对路径不做猜测，交给调用方兜底
      expect(
        MSXNewsPointUrlInterceptor.resolve('/about-us').type,
        MSXNewsPointLinkType.invalid,
      );
    });

    test('reject invalid or dangerous schemes', () {
      // 危险协议直接拦截，不再交给富文本组件的系统打开兜底
      expect(
        MSXNewsPointUrlInterceptor.resolve('javascript:alert(1)').type,
        MSXNewsPointLinkType.blocked,
      );
      expect(
        MSXNewsPointUrlInterceptor.resolve('file:///etc/passwd').type,
        MSXNewsPointLinkType.blocked,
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

  group('MSXNewsPointUrlInterceptor line hosts', () {
    const lineHosts = ['https://www.msx-backup.com', 'api.msx-backup.com:8443'];

    test('backup line host is recognized as internal market link', () {
      final spot = MSXNewsPointUrlInterceptor.resolve(
        'https://WWW.msx-backup.com/stock-details/AAPL',
        extraInternalHosts: lineHosts,
      );
      expect(spot.type, MSXNewsPointLinkType.spot);
      expect(spot.symbol, 'AAPL');

      final contract = MSXNewsPointUrlInterceptor.resolve(
        'https://api.msx-backup.com/contract-trading/TSLA',
        extraInternalHosts: lineHosts,
      );
      expect(contract.type, MSXNewsPointLinkType.contract);
      expect(contract.symbol, 'TSLA');
    });

    test('backup line host without line config stays a web link', () {
      // 未传入线路域名时保持原有行为，只认固定白名单
      final res = MSXNewsPointUrlInterceptor.resolve(
          'https://www.msx-backup.com/stock-details/AAPL');
      expect(res.type, MSXNewsPointLinkType.web);
    });

    test('lookalike subdomain of a line host is not internal', () {
      final res = MSXNewsPointUrlInterceptor.resolve(
        'https://www.msx-backup.com.evil.com/stock-details/AAPL',
        extraInternalHosts: lineHosts,
      );
      expect(res.type, MSXNewsPointLinkType.web);
    });

    test('host placeholders are not resolved as internal market links', () {
      for (final placeholder in [
        '__msxHost__',
        '__h5Host__',
        '__financeHost__'
      ]) {
        final res = MSXNewsPointUrlInterceptor.resolve(
            'https://$placeholder/stock-details/NVDA');
        expect(res.type, MSXNewsPointLinkType.web, reason: placeholder);
      }
      for (final placeholder in [
        '__jchost__',
        '__h5host__',
        '__financehost__',
        '__msxhost__',
        '__MSXHOST__'
      ]) {
        final res = MSXNewsPointUrlInterceptor.resolve(
            'https://$placeholder/stock-details/NVDA');
        expect(res.type, MSXNewsPointLinkType.web, reason: placeholder);
      }
    });

    test('normalizeHost strips scheme, port and path', () {
      expect(MSXNewsPointUrlInterceptor.normalizeHost('https://A.com:8080/x'),
          'a.com');
      expect(MSXNewsPointUrlInterceptor.normalizeHost('b.com/path'), 'b.com');
      expect(MSXNewsPointUrlInterceptor.normalizeHost(''), isNull);
      expect(MSXNewsPointUrlInterceptor.normalizeHost(null), isNull);
    });

    test('msxNewsPointLineHosts collects api and h5 hosts and skips empty', () {
      final hosts = msxNewsPointLineHosts(
        MSXNetworkLine(
          name: 'current',
          mainHost: 'https://api.line1.com',
          h5BaseUrl: 'https://www.line1.com',
        ),
        [
          MSXNetworkLine(name: 'backup', mainHost: 'api.line2.com'),
          MSXNetworkLine(name: 'empty'),
        ],
      );
      expect(hosts, ['api.line1.com', 'www.line1.com', 'api.line2.com']);
    });
  });

  group('MSXNewsPointUrlInterceptor sensitive placeholders', () {
    test('external link carrying token or user id is blocked', () {
      for (final url in [
        'https://evil.com/collect?t=__token__',
        'https://evil.com/u/__userId__',
        // 编码写法经 Uri 规范化后同样是占位符
        'https://evil.com/collect?t=%5F%5Ftoken%5F%5F',
        'https://evil.com/collect?uid=%5F%5FuserId%5F%5F',
        // 域名占位符拼接外站后缀，替换后仍是站外域名
        'https://__h5Host__.evil.com/?t=__token__',
        // userinfo 写法的实际域名是 evil.com
        'https://__h5Host__@evil.com/?t=__token__',
      ]) {
        expect(
          MSXNewsPointUrlInterceptor.resolve(url).type,
          MSXNewsPointLinkType.blocked,
          reason: url,
        );
      }
    });

    test('app custom scheme carrying token is blocked', () {
      expect(
        MSXNewsPointUrlInterceptor.resolve(
                'msxpro://app.com/web?url=https://evil.com/?t=__token__')
            .type,
        MSXNewsPointLinkType.blocked,
      );
      // 不带敏感占位符的 App 内链交给 App 路由
      expect(
        MSXNewsPointUrlInterceptor.resolve('msxpro://app.com/home').type,
        MSXNewsPointLinkType.appRoute,
      );
    });

    test('internal links keep token placeholder behavior', () {
      final fixed = MSXNewsPointUrlInterceptor.resolve(
          'https://www.msx.com/activity?t=__token__');
      expect(fixed.type, MSXNewsPointLinkType.web);

      final line = MSXNewsPointUrlInterceptor.resolve(
        'https://www.msx-backup.com/activity?t=__token__',
        extraInternalHosts: const ['https://www.msx-backup.com'],
      );
      expect(line.type, MSXNewsPointLinkType.web);

      final placeholderHost = MSXNewsPointUrlInterceptor.resolve(
          'https://__h5Host__/activity?uid=__userId__');
      expect(placeholderHost.type, MSXNewsPointLinkType.blocked);
    });

    test('external link with harmless placeholders still opens', () {
      final res =
          MSXNewsPointUrlInterceptor.resolve('https://help.com/?lang=__lang__');
      expect(res.type, MSXNewsPointLinkType.web);
    });
  });

  group('MSXNewsPointUrlInterceptor shared rules', () {
    test('relative market paths use the same route table as absolute links',
        () {
      final spot = MSXNewsPointUrlInterceptor.resolve('/stock-details/AAPL');
      expect(spot.type, MSXNewsPointLinkType.spot);
      expect(spot.symbol, 'AAPL');

      final rwaSpot =
          MSXNewsPointUrlInterceptor.resolve('/trade/rwa/spot/NVDA?from=x');
      expect(rwaSpot.type, MSXNewsPointLinkType.spot);
      expect(rwaSpot.symbol, 'NVDA');

      final contract =
          MSXNewsPointUrlInterceptor.resolve('/contract-trading/TSLA');
      expect(contract.type, MSXNewsPointLinkType.contract);
      expect(contract.symbol, 'TSLA');
    });

    test('protocol-relative link is not treated as an internal path', () {
      // `//evil.com/...` 指向其他域名，不能按站内路径进入原生页面
      expect(
        MSXNewsPointUrlInterceptor.resolve('//evil.com/stock-details/AAPL')
            .type,
        MSXNewsPointLinkType.invalid,
      );
    });

    test('app route links are recognized including legacy prefix', () {
      const current = 'msxpro://app.com/finance/overview';
      final res = MSXNewsPointUrlInterceptor.resolve(current);
      expect(res.type, MSXNewsPointLinkType.appRoute);
      expect(res.rawUrl, current);

      // 旧版前缀保留原文，交给全局 pushTo 统一转换
      const legacy = 'jcappinternal://jcapp.com/withdraw';
      final legacyRes = MSXNewsPointUrlInterceptor.resolve(legacy);
      expect(legacyRes.type, MSXNewsPointLinkType.appRoute);
      expect(legacyRes.rawUrl, legacy);
    });

    test('custom scheme with unexpected host is blocked', () {
      for (final url in [
        'msxpro://evil.com/home',
        'jcappinternal://jcapp.com.evil.com/home',
        'mailto:support@msx.com',
        'intent://scan#Intent;scheme=zxing;end',
      ]) {
        expect(
          MSXNewsPointUrlInterceptor.resolve(url).type,
          MSXNewsPointLinkType.blocked,
          reason: url,
        );
      }
    });

    test('in-page anchor stays invalid', () {
      expect(
        MSXNewsPointUrlInterceptor.resolve('#section-2').type,
        MSXNewsPointLinkType.invalid,
      );
    });
  });
}
