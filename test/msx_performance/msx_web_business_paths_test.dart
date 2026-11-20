import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_performance_path.dart';
import 'package:msx/msx_untils/msx_common_url.dart';
import 'package:msx/msx_common/msx_constants/msx_web_url_const.dart';

void main() {
  // 来源：社区控制器、邀请工具、个人中心、股票开户、名人持仓及帮助中心。
  // URL 只使用测试域名与假参数，断言最终 page 和 Trace，避免只验证单个词。
  const routes = {
    'community': 'community',
    'community/post/12345': 'community/post/12345',
    'community/post/513184266828935552': 'community/post/513184266828935552',
    'preipo/detail/30': 'preipo/detail/30',
    'affiliate/application': 'affiliate/application',
    'affiliate/console': 'affiliate/console',
    MSXWebUrlConst.bdWeb: 'bd/backend',
    'msx-privileges-page': 'msx-privileges-page',
    'accounts/equity/open-account': 'accounts/equity/open-account',
    'market/chance-list': 'market/chance-list',
    'market/chance-details/42': 'market/chance-details/42',
    'market/chance-details/fixture-private-id': 'market/chance-details/:id',
    'help-center/announcement/category-slug/article-slug/12345':
        'help-center/announcement/:id/:id/:id',
    'help/forgot-password': 'help/forgot-password',
    'search/click': 'search/click',
    'launchpad': 'launchpad',
    'research/category-slug/12345-title': 'research/:id/12345',
    'research/category-slug/12345': 'research/:id/12345',
    'research/category-slug/title-only': 'research/:id/:id',
  };
  for (final route in routes.entries) {
    test('固定业务入口 ${route.key} 保留结构并隐藏参数和动态段', () {
      final page = msxSanitizedWebPerformancePath(
          'https://fixture.example/zh-CN/${route.key}?token=fixture-secret#anchor');
      expect(page, '/zh-CN/${route.value}');
      expect(MSXPageLoad.traceName(page, 'web'),
          'page_web_${route.value.replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_').replaceAll(RegExp(r'^_|_$'), '')}');
    });
  }

  test('已有公共 H5 常量仍能区分业务且不上传导航参数', () {
    for (final route in [
      MSXCommonlH5Url.wealCenterUrl,
      MSXCommonlH5Url.preIPOUrl,
      MSXCommonlH5Url.wealCenterUseUrl,
      MSXCommonlH5Url.powerSubsidyUrl,
      MSXCommonlH5Url.rateDiscount,
      MSXCommonlH5Url.DEPOSIT_GUIDE,
      MSXCommonlH5Url.about,
      MSXCommonlH5Url.guide3DS,
      'jupay-bindcard?hidNav=false&backToFinish=true',
      'jupay-order?hidNav=false&backToFinish=true',
    ]) {
      final path = Uri.parse(route).path.replaceFirst(RegExp(r'^/'), '');
      expect(
          msxSanitizedWebPerformancePath('https://fixture.example/en/$route'),
          '/en/$path');
    }
  });

  for (final locale in [
    'zh-HK',
    'hi',
    'pt',
    'en-us',
    'en-001',
    'id-id',
    'ko-kr',
    'ja-jp',
    'es-us',
    'vi-vn',
    'ms-my',
  ]) {
    test('项目语言映射 $locale 不再变成 id，Trace 聚合语言', () {
      final page = msxSanitizedWebPerformancePath(
          'https://fixture.example/$locale/community');
      expect(page, '/$locale/community');
      expect(MSXPageLoad.traceName(page, 'web'), 'page_web_community');
      expect(MSXPageLoad.traceName('/app/_hash/$locale/community', 'web'),
          'page_web_app_hash_community');
      expect(
          msxSanitizedWebPerformancePath(
              'https://fixture.example/hc/$locale/articles/12345-title'),
          '/hc/$locale/articles/12345');
    });
  }

  test('新增词不能暴露身份值，未知外链与第三方短链仍脱敏', () {
    expect(
        msxSanitizedWebPerformancePath(
            'https://fixture.example/users/community/token/console'),
        '/unknown');
    for (final route in ['fixture-private-name', 'fixture-short-link']) {
      expect(msxSanitizedWebPerformancePath('https://fixture.example/$route'),
          '/unknown');
    }
    expect(
        msxSanitizedWebPerformancePath(
            'https://fixture.example/app/#/zh-HK/community/post/42?token=fixture'),
        '/app/_hash/zh-HK/community/post/42');
  });
}
