import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_performance_path.dart';

void main() {
  test('按完整安全路径区分列表、详情和语言，不上传主机或参数', () {
    expect(
        msxSanitizedWebPerformancePath(
            'https://user:fixture-secret@h5.example:8443/zh-CN/preipo/detail?token=fixture#section'),
        '/zh-CN/preipo/detail');
    expect(
        msxSanitizedWebPerformancePath(
            'https://other.example/zh-CN/preipo/detail'),
        '/zh-CN/preipo/detail');
    expect(msxSanitizedWebPerformancePath('https://h5.example/en/preipo/list'),
        '/en/preipo/list');
    expect(msxSanitizedWebPerformancePath('https://h5.example/'), '/');
  });

  test('保留 hash 路由与主路径边界，删除 hash 参数及普通锚点', () {
    expect(
        msxSanitizedWebPerformancePath(
            'https://h5.example/app/#/activity/coupon?token=fixture'),
        '/app/_hash/activity/coupon');
    expect(
        msxSanitizedWebPerformancePath(
            'https://h5.example/app/#!/preipo/detail?uid=fixture'),
        '/app/_hash/preipo/detail');
    expect(
        msxSanitizedWebPerformancePath(
            'https://h5.example/preipo#fixture-private-anchor'),
        '/preipo');
    expect(
        msxSanitizedWebPerformancePath(
            'https://h5.example/app/#//external.example/secret'),
        '/unknown');
  });

  for (final value in [
    '123',
    '12345678901234567890',
    'alice',
    'alice-smith',
    'fixture-private-token',
    '550e8400-e29b-41d4-a716-446655440000',
    '0x0123456789abcdef0123456789abcdef01234567',
    'person%40example.com',
    'eyJhbGciOiJIUzI1NiJ9.fixture.signature',
    '%252Ffixture%253Ftoken%253Dsecret',
    '%E5%BC%A0%E4%B8%89',
  ]) {
    test('未知动态段不按长度猜测静态路径：$value', () {
      expect(
          msxSanitizedWebPerformancePath(
              'https://h5.example/preipo/detail/$value?uid=fixture'),
          '/preipo/detail/:id');
    });
  }

  test('凭证/身份值即使与静态词重名也脱敏，矩阵参数不上传', () {
    expect(
        msxSanitizedWebPerformancePath(
            'https://h5.example/users/about/orders/detail/123'),
        '/unknown');
    expect(
        msxSanitizedWebPerformancePath(
            'https://h5.example/token/home/preipo;session=fixture'),
        '/unknown');
    expect(msxSanitizedWebPerformancePath(
        'https://h5.example/preipo;session=fixture/detail/123'),
        '/preipo/detail/:id');
    expect(msxSanitizedWebPerformancePath('https://h5.example/fixture-name'),
        '/unknown');
  });

  test('空地址、非 HTTP、无主机与错误编码返回固定标识', () {
    for (final value in [
      null,
      '',
      'about:blank',
      'file:///preipo',
      'https:/preipo',
      '/preipo',
      'https://h5.example/%FF'
    ]) {
      expect(msxSanitizedWebPerformancePath(value), '/_invalid', reason: value);
    }
  });

  test('路径深度与属性长度有界；不 hash 被去掉的动态原文', () {
    final prefix =
        'https://h5.example/research/${List.filled(20, 'privacy-protection').join('/')}';
    final first = msxSanitizedWebPerformancePath('$prefix/secret-one');
    expect(first.length, lessThanOrEqualTo(100));
    expect(first, endsWith('/_more'));
    expect(first, msxSanitizedWebPerformancePath('$prefix/secret-two'));
    expect(msxSanitizedWebPerformancePath('https://h5.example/orders/111'),
        msxSanitizedWebPerformancePath('https://h5.example/orders/222'));
  });

  test('Web 使用简洁业务路径名，移除语言前缀，短名称不带后缀', () {
    for (final locale in [
      'zh-CN',
      'zh-TW',
      'en',
      'ja',
      'ko',
      'vi',
      'th',
      'es',
      'id',
      'ms',
      'tr'
    ]) {
      expect(MSXPageLoad.traceName('/$locale/help-center', 'web'),
          'page_web_help_center');
      expect(MSXPageLoad.traceName('/app/_hash/$locale/help-center', 'web'),
          'page_web_app_hash_help_center');
    }
    expect(
        MSXPageLoad.traceName('/help-center', 'web'), 'page_web_help_center');
    expect(MSXPageLoad.traceName('/preipo/detail/:id', 'web'),
        'page_web_preipo_detail_id');
    expect(MSXPageLoad.traceName('/en', 'web'), 'page_web_root');
    expect(
        MSXPageLoad.traceName('/help_center', 'web'), 'page_web_help_center');
  });

  test('超长名称才保留稳定后缀，Flutter 路由继续原规则', () {
    final page = '/${List.filled(100, 'long').join('/')}';
    final name = MSXPageLoad.traceName(page, 'web');
    expect(name.length, lessThanOrEqualTo(100));
    expect(name, matches(RegExp(r'_[0-9a-f]{8}$')));
    expect(name, MSXPageLoad.traceName(page, 'web'));
    expect(name, isNot(MSXPageLoad.traceName('$page/detail', 'web')));
    expect(MSXPageLoad.traceName('/', 'frame'), 'page_frame_root');
    expect(MSXPageLoad.traceName('/en/help-center', 'frame'),
        'page_frame_en_help_center');
  });
}
