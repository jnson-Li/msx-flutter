import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_manager.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_model.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_h5_lang_util.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    // 固定线路：h5 域名 h5.example.com，接口域名 api.example.com
    MSXLineSwitchManager().currentLine = MSXNetworkLine(
      name: 'line-test',
      mainHost: 'https://api.example.com',
      h5BaseUrl: 'https://h5.example.com',
    );
    MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_CN');
  });

  tearDown(() {
    MSXAppInfoManager().appInfo = null;
  });

  group('ensureH5Lang 补充语言路径段', () {
    test('h5Host 链接未带语言时插入 getWebLang 路径段', () {
      expect(ensureH5Lang('https://h5.example.com/market/chance-list'),
          'https://h5.example.com/zh-CN/market/chance-list');
    });

    test('appHost 链接未带语言时同样补充', () {
      expect(ensureH5Lang('https://api.example.com/activity/a'),
          'https://api.example.com/zh-CN/activity/a');
    });

    test('语言值使用 getWebLang 映射，繁体中文为 zh-HK', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(ensureH5Lang('https://h5.example.com/a'),
          'https://h5.example.com/zh-HK/a');
    });

    test('切换 App 语言后补充新的语言', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'ja');
      expect(ensureH5Lang('https://h5.example.com/a'),
          'https://h5.example.com/ja/a');
    });

    test('保留 query 与 hash', () {
      expect(ensureH5Lang('https://h5.example.com/a/b?x=1&y=2#top'),
          'https://h5.example.com/zh-CN/a/b?x=1&y=2#top');
    });

    test('无路径或仅根路径时补充语言', () {
      expect(ensureH5Lang('https://h5.example.com'),
          'https://h5.example.com/zh-CN');
      expect(ensureH5Lang('https://h5.example.com/'),
          'https://h5.example.com/zh-CN/');
      expect(ensureH5Lang('https://h5.example.com?x=1'),
          'https://h5.example.com/zh-CN?x=1');
    });

    test('host 与 scheme 大小写不敏感', () {
      expect(ensureH5Lang('HTTPS://H5.Example.com/a'),
          'HTTPS://H5.Example.com/zh-CN/a');
    });

    test('首尾空白被忽略后处理', () {
      expect(ensureH5Lang('  https://h5.example.com/a  '),
          'https://h5.example.com/zh-CN/a');
    });
  });

  group('ensureH5Lang 已带语言对齐 App 与不处理的链接', () {
    test('路径语言与 App 一致时保持不变', () {
      expect(ensureH5Lang('https://h5.example.com/zh-CN/a?x=1#t'),
          'https://h5.example.com/zh-CN/a?x=1#t');
    });

    test('query 语言与 App 一致时保持不变', () {
      expect(ensureH5Lang('https://h5.example.com/a?lang=zh-CN'),
          'https://h5.example.com/a?lang=zh-CN');
    });

    test('路径语言与 App 不一致时改为 App 语言', () {
      expect(ensureH5Lang('https://h5.example.com/en/market/a?x=1#t'),
          'https://h5.example.com/zh-CN/market/a?x=1#t');
      expect(ensureH5Lang('https://h5.example.com/ja'),
          'https://h5.example.com/zh-CN');
      expect(ensureH5Lang('https://h5.example.com/ko/'),
          'https://h5.example.com/zh-CN/');
    });

    test('路径语言仅大小写不同时统一为 App 语言', () {
      expect(ensureH5Lang('https://h5.example.com/zh-cn/a'),
          'https://h5.example.com/zh-CN/a');
    });

    test('query 语言与 App 不一致时改取值并保留参数名与其他参数', () {
      expect(ensureH5Lang('https://h5.example.com/a?x=1&lang=en&y=2#t'),
          'https://h5.example.com/a?x=1&lang=zh-CN&y=2#t');
      expect(ensureH5Lang('https://h5.example.com/a?Language=ja'),
          'https://h5.example.com/a?Language=zh-CN');
    });

    test('路径与 query 同时带语言时都改为 App 语言，且不再额外插入路径段', () {
      expect(ensureH5Lang('https://h5.example.com/en/a?lang=ja'),
          'https://h5.example.com/zh-CN/a?lang=zh-CN');
    });

    test('只有 query 带语言时不插入路径段', () {
      expect(ensureH5Lang('https://h5.example.com/a?lang=en'),
          'https://h5.example.com/a?lang=zh-CN');
    });

    test('切换 App 语言后已带语言的链接跟随改变', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'zh_TW');
      expect(ensureH5Lang('https://h5.example.com/zh-CN/a'),
          'https://h5.example.com/zh-HK/a');
    });

    test('hash 中的 lang 不被当作 query 语言参数', () {
      expect(ensureH5Lang('https://h5.example.com/a#/x?lang=en'),
          'https://h5.example.com/zh-CN/a#/x?lang=en');
    });

    test('路径中间出现语言串不视为已带语言', () {
      expect(ensureH5Lang('https://h5.example.com/market/en/a'),
          'https://h5.example.com/zh-CN/market/en/a');
    });

    test('第三方域名原样返回', () {
      const url = 'https://other.com/market/a';
      expect(ensureH5Lang(url), url);
    });

    test('域名仅后缀相似时不处理', () {
      const url = 'https://evil-h5.example.com.cn/a';
      expect(ensureH5Lang(url), url);
    });

    test('原生路由与伪链接原样返回', () {
      expect(ensureH5Lang('msxpro://app.com/finance/overview'),
          'msxpro://app.com/finance/overview');
      expect(ensureH5Lang('vajra/more'), 'vajra/more');
      expect(ensureH5Lang('/market/a'), '/market/a');
    });

    test('null 与空串原样返回', () {
      expect(ensureH5Lang(null), isNull);
      expect(ensureH5Lang(''), '');
      expect(ensureH5Lang('   '), '   ');
    });

    test('非法链接不抛异常并原样返回', () {
      expect(ensureH5Lang('https://[bad/a'), 'https://[bad/a');
    });

    test('切线后按新线路 host 判断', () {
      MSXLineSwitchManager().currentLine = MSXNetworkLine(
        name: 'line-2',
        mainHost: 'https://api2.example.com',
        h5BaseUrl: 'https://h5-2.example.com',
      );
      const oldHost = 'https://h5.example.com/a';
      expect(ensureH5Lang(oldHost), oldHost);
      expect(ensureH5Lang('https://h5-2.example.com/a'),
          'https://h5-2.example.com/zh-CN/a');
    });
  });

  group('ensureH5Lang 稳定性与线路配置', () {
    test('重复处理结果不变', () {
      const url = 'https://h5.example.com/a?lang=en#t';
      final once = ensureH5Lang(url);
      expect(ensureH5Lang(once), once);
    });

    test('App 语言不在已知集合时也不会重复插入', () {
      MSXAppInfoManager().appInfo = MSXAppInfo(lang: 'pt');
      final once = ensureH5Lang('https://h5.example.com/a');
      expect(once, 'https://h5.example.com/pt/a');
      expect(ensureH5Lang(once), once);
    });

    test('线路 h5 域名带尾部斜杠时仍识别为本站', () {
      MSXLineSwitchManager().currentLine = MSXNetworkLine(
        name: 'line-slash',
        mainHost: 'https://api.example.com/',
        h5BaseUrl: 'https://h5.example.com/',
      );
      expect(ensureH5Lang('https://h5.example.com/a'),
          'https://h5.example.com/zh-CN/a');
      expect(ensureH5Lang('https://api.example.com/a'),
          'https://api.example.com/zh-CN/a');
    });
  });

  group('名人持仓入口链接', () {
    test('getBaseH5 生成的名人持仓链接已带语言，再次处理保持不变', () {
      final url =
          MSXAppInfoManager().getBaseH5('market/chance-list?hidNav=true');
      expect(
          url, 'https://h5.example.com/zh-CN/market/chance-list?hidNav=true');
      expect(ensureH5Lang(url), url);
    });
  });
}
