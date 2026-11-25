import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_config.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_link_policy.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_routers.dart';
import 'package:msx/msx_biz/msx_web_game/msx_web_game_url.dart';

void main() {
  group('H5 地址与主题解析', () {
    test('H5 地址优先级为 webUrl > uri > homeUrl > h5Url，空串视为未配置', () {
      expect(
        resolveH5Uri({'webUrl': '', 'uri': 'https://a.com', 'homeUrl': 'b'}),
        'https://a.com',
      );
      expect(resolveH5Uri({'homeUrl': 'https://h.com', 'h5Url': 'x'}),
          'https://h.com');
      expect(resolveH5Uri({'h5Url': 'https://z.com'}), 'https://z.com');
      expect(resolveH5Uri({'webUrl': 'https://w.com', 'uri': 'u'}),
          'https://w.com');
      expect(resolveH5Uri({}), isNull);
      expect(resolveH5Uri(null), isNull);
    });

    test('主题归一化：非法值回退 dark，light 忽略大小写和空白', () {
      expect(normalizeWebGameTheme(' LIGHT '), 'light');
      expect(normalizeWebGameTheme('blue'), 'dark');
      expect(normalizeWebGameTheme(null), 'dark');
      expect(normalizeWebGameTheme(1), 'dark');
    });

    test('应用主题：未配置或空白返回 null', () {
      expect(resolveAppTheme({'theme': 'light'}), 'light');
      expect(resolveAppTheme({'theme': '  '}), isNull);
      expect(resolveAppTheme({}), isNull);
      expect(resolvePreferAppTheme({'preferAppTheme': false}), isFalse);
      expect(resolvePreferAppTheme({}), kWebGamePreferAppTheme);
    });

    test('优先 App 主题但取不到时：回退应用配置主题，再回退路由参数', () {
      expect(
        resolveDisplayTheme(
          preferAppTheme: true,
          appUserTheme: null,
          appTheme: 'light',
          paramTheme: 'dark',
        ),
        'light',
      );
      expect(
        resolveDisplayTheme(
          preferAppTheme: true,
          appUserTheme: '  ',
          appTheme: null,
          paramTheme: 'light',
        ),
        'light',
      );
      expect(
        resolveDisplayTheme(
          preferAppTheme: true,
          appUserTheme: null,
          appTheme: null,
          paramTheme: null,
        ),
        'dark',
      );
    });

    test('展示主题：优先 App 主题，否则应用配置，再回退路由参数', () {
      expect(
        resolveDisplayTheme(
          preferAppTheme: true,
          appUserTheme: 'light',
          appTheme: 'dark',
          paramTheme: 'dark',
        ),
        'light',
      );
      expect(
        resolveDisplayTheme(
          preferAppTheme: false,
          appUserTheme: 'light',
          appTheme: 'dark',
          paramTheme: 'light',
        ),
        'dark',
      );
      expect(
        resolveDisplayTheme(
          preferAppTheme: false,
          appUserTheme: 'light',
          appTheme: null,
          paramTheme: 'light',
        ),
        'light',
      );
    });

    test('追加 language、theme、t 参数，已有查询串时用 & 拼接', () {
      expect(
        appendH5QueryParams('https://a.com/',
            language: 'zh_TW', theme: 'light', nowMillis: 7),
        'https://a.com/?language=zh_TW&theme=light&t=7',
      );
      expect(
        appendH5QueryParams('https://a.com/?x=1',
            language: '', theme: 'bad', nowMillis: 7),
        'https://a.com/?x=1&language=en&theme=dark&t=7',
      );
      expect(appendH5QueryParams('', nowMillis: 1), '');
    });

    test('带 # 片段的地址：参数插在片段之前，片段原样保留', () {
      expect(
        appendH5QueryParams('https://a.com/#/game',
            language: 'en', theme: 'light', nowMillis: 7),
        'https://a.com/?language=en&theme=light&t=7#/game',
      );
      expect(
        appendH5QueryParams('https://a.com/p?x=1#/game?y=2',
            language: 'en', theme: 'dark', nowMillis: 7),
        'https://a.com/p?x=1&language=en&theme=dark&t=7#/game?y=2',
      );
      final uri = Uri.parse(appendH5QueryParams('https://a.com/#/g',
          language: 'ja', theme: 'dark', nowMillis: 9));
      expect(
          uri.queryParameters, {'language': 'ja', 'theme': 'dark', 't': '9'});
      expect(uri.fragment, '/g');
    });
  });

  group('授权域名与链接分流', () {
    test('域名白名单支持子域，为空表示不限制', () {
      expect(validateUrlAgainstWebAuthDomain('https://a.b.com/x', 'b.com').ok,
          isTrue);
      expect(validateUrlAgainstWebAuthDomain('https://evilb.com', 'b.com').ok,
          isFalse);
      expect(
          validateUrlAgainstWebAuthDomain('https://any.com', null).ok, isTrue);
    });

    test('白名单外返回 domainUnauthorized 并带主机名，非法地址返回 invalidUrl', () {
      final denied =
          validateUrlAgainstWebAuthDomain('https://Other.com/p', 'b.com');
      expect(denied.error, MSXWebAuthDomainError.domainUnauthorized);
      expect(denied.hostname, 'other.com');
      final invalid = validateUrlAgainstWebAuthDomain('not a url', 'b.com');
      expect(invalid.error, MSXWebAuthDomainError.invalidUrl);
    });

    test('链接分流：域内放行，域外与非 http 协议走系统，空和非法地址拦截', () {
      MSXLinkNavigationAction action(String? url) =>
          resolveLinkNavigationAction(url, 'b.com').action;

      expect(action('https://b.com/a'), MSXLinkNavigationAction.allow);
      expect(action('https://x.com/a'), MSXLinkNavigationAction.external);
      expect(action('tel:10086'), MSXLinkNavigationAction.external);
      expect(action('mailto:a@b.com'), MSXLinkNavigationAction.external);
      expect(action('about:blank'), MSXLinkNavigationAction.allow);
      expect(action('blob:https://b.com/1'), MSXLinkNavigationAction.allow);
      expect(action(''), MSXLinkNavigationAction.block);
      expect(action(null), MSXLinkNavigationAction.block);
      expect(action('/relative'), MSXLinkNavigationAction.block);
    });

    test('从 extraInfo 读取 webAuthDomain，非字符串或空白返回 null', () {
      expect(
          getWebAuthDomain({'webAuthDomain': ' a.com,b.com '}), 'a.com,b.com');
      expect(getWebAuthDomain({'webAuthDomain': 1}), isNull);
      expect(getWebAuthDomain({'webAuthDomain': '  '}), isNull);
      expect(getWebAuthDomain(null), isNull);
    });
  });

  group('入口配置与路由', () {
    test('各环境使用对应的 AI 量化应用', () {
      expect(resolveAiQuantEntry(isProduction: true).appId, 'app_agent_dgw3l3');
      expect(resolveAiQuantEntry(isProduction: false).appId, 'app_dgw3l3');
    });

    test('开放平台地址：按环境返回固定地址，不随线路变化', () {
      expect(
        resolveWebGameOpenPlatformBaseUrl(isProduction: false),
        'https://test.test9529.xyz/open-api-dev',
      );
      expect(
        resolveWebGameOpenPlatformBaseUrl(isProduction: true),
        'https://agent.quantpic.com/open-api',
      );
      // 接口配置直接使用传入的 base，路径前缀已包含在内。
      expect(
        buildOpenPlatformConfig('https://test.test9529.xyz/open-api-dev')
            .baseUrl,
        'https://test.test9529.xyz/open-api-dev',
      );
    });

    test('路由地址编码参数并省略空参数', () {
      final location = MSXWebGameRouters.buildLocation(
        appId: 'a b',
        uri: 'https://h.com/?q=1&r=2',
        title: '',
        theme: 'dark',
      );
      final parsed = Uri.parse(location);
      expect(parsed.path, MSXWebGameRouters.path);
      expect(parsed.queryParameters, {
        'appId': 'a b',
        'uri': 'https://h.com/?q=1&r=2',
        'theme': 'dark',
      });
    });
  });
}
