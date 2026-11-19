import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_performance_path.dart';

import 'page_performance_fakes.dart';

void main() {
  test('直接打开受信任站点的新页面，无模板入口也可产生独立点位', () async {
    final fake = FakePagePerformance();
    const url = 'https://fixture.example/zh-CN/new-page';
    final tracker = MSXWebLoadTracker(
        performance: fake.performance,
        entryUrl: url,
        trustedOrigins: () => ['https://fixture.example']);
    tracker.started(url);
    tracker.finished(url);
    await flushPerformance();
    expect(fake.traces.single.name, 'page_web_new_page');
    expect(fake.traces.single.attributes['page'], '/zh-CN/new-page');
    tracker.dispose();
  });

  test('信任配置读取失败时保留入口业务兜底，不影响主文档成功结束', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(
        performance: fake.performance,
        entryUrl: 'https://fixture.example/community',
        trustedOrigins: () => throw StateError('fixture'));
    tracker.started('https://fixture.example/new-page');
    tracker.finished('https://fixture.example/new-page');
    await flushPerformance();
    expect(fake.traces.single.name, 'page_web_community');
    expect(fake.traces.single.attributes['outcome'], 'success');
    tracker.dispose();
  });

  test('模板优先，默认不开放 URL 兜底，受限兜底仅保留候选首段', () {
    expect(msxSanitizedWebPerformancePath('https://fixture.example/new-page'),
        '/unknown');
    for (final locale in ['zh-CN', 'zh-HK', 'en']) {
      expect(
          msxSanitizedWebPerformancePath(
              'https://fixture.example/$locale/new-page/123?token=fixture#anchor',
              allowUrlFallback: true),
          '/$locale/new-page/unknown');
      expect(
          msxSanitizedWebPerformancePath(
              'https://fixture.example/$locale/community/post/new-page',
              allowUrlFallback: true),
          '/$locale/community/post/:id');
    }
    expect(
        msxSanitizedWebPerformancePath(
            'https://fixture.example/new-page/alice-smith',
            allowUrlFallback: true),
        '/new-page/unknown');
    expect(
        msxSanitizedWebPerformancePath(
            'https://fixture.example/app/#/zh-CN/new-page/42?ticket=fixture',
            allowUrlFallback: true),
        '/app/_hash/zh-CN/new-page/unknown');
  });

  test('unknown 表示未识别段，只有已知模板的动态位置使用 id', () {
    for (final tail in ['42', 'anything', 'alice-smith']) {
      final page = msxSanitizedWebPerformancePath(
          'https://fixture.example/zh-CN/new-page/$tail',
          allowUrlFallback: true);
      expect(page, '/zh-CN/new-page/unknown');
      expect(MSXPageLoad.traceName(page, 'web'), 'page_web_new_page_unknown');
    }
    final known = msxSanitizedWebPerformancePath(
        'https://fixture.example/community/post/42',
        allowUrlFallback: true);
    expect(known, '/community/post/:id');
    expect(MSXPageLoad.traceName(known, 'web'), 'page_web_community_post_id');
    expect(
        msxSanitizedWebPerformancePath('https://fixture.example/alice',
            allowUrlFallback: true),
        '/unknown');
    expect(
        msxSanitizedWebPerformancePath(
            'https://fixture.example/new-page/42/private-value',
            allowUrlFallback: true),
        '/new-page/unknown/unknown');
  });

  test('单词、凭证、数字、邮箱、地址、Unicode 和超长首段不放行', () {
    for (final value in [
      'alice',
      '123',
      'new-page-123',
      'my-token',
      'session',
      '550e8400-e29b-41d4-a716-446655440000',
      'person%40example.com',
      '0x0123456789abcdef0123456789abcdef01234567',
      '%252Fprivate',
      '%E5%BC%A0%E4%B8%89',
      'New-Page',
      'very-long-business-name-with-too-many-segments',
    ]) {
      expect(
          msxSanitizedWebPerformancePath('https://fixture.example/$value',
              allowUrlFallback: true),
          '/unknown',
          reason: value);
    }
  });

  test('受信任 HTTPS origin 才能从 URL 生成点位，模板和环境属性不变', () async {
    final fake = FakePagePerformance();
    var origins = <String>['https://fixture.example'];
    final tracker = MSXWebLoadTracker(
        performance: fake.performance,
        entryUrl: 'https://fixture.example/community',
        trustedOrigins: () => origins);
    for (final path in ['/zh-CN/new-page', '/community/post/42']) {
      final url = 'https://fixture.example$path';
      tracker.started(url);
      tracker.finished(url);
    }
    origins = []; // 不缓存旧授权；线路配置变化后恢复入口兜底。
    tracker.started('https://fixture.example/new-page');
    tracker.finished('https://fixture.example/new-page');
    tracker.started('https://fixture.example/users/alice');
    tracker.finished('https://fixture.example/users/alice');
    tracker.started('https://external.example/new-page');
    tracker.finished('https://external.example/new-page');
    await flushPerformance();
    expect(fake.traces.map((trace) => trace.name), [
      'page_web_new_page',
      'page_web_community_post_id',
      'page_web_community',
      'page_web_community',
      'page_web_external',
    ]);
    expect(fake.traces.every((trace) => trace.attributes.length == 5), isTrue);
    expect(
        fake.traces
            .every((trace) => trace.metrics.keys.single == 'load_time_ms'),
        isTrue);
    tracker.dispose();
  });

  for (final origin in [
    'https://fixture.example.evil.test',
    'https://fixture.example:8443',
    'http://fixture.example',
    'fixture.example',
    'https://fixture-user@fixture.example',
  ]) {
    test('不从相似域名、不同端口、HTTP 或错误配置获得信任：$origin', () async {
      final fake = FakePagePerformance();
      final tracker = MSXWebLoadTracker(
          performance: fake.performance, trustedOrigins: () => [origin]);
      tracker.started('https://fixture.example/new-page');
      tracker.finished('https://fixture.example/new-page');
      await flushPerformance();
      expect(fake.traces.single.name, 'page_web_unknown');
      tracker.dispose();
    });
  }
}
