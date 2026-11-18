import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_web_performance_path.dart';

import 'page_performance_fakes.dart';

void main() {
  test('完整模板的动态位即便是其他业务词也不能原样上传', () {
    for (final value in ['community', 'help-center', 'console', '42']) {
      expect(
          msxSanitizedWebPerformancePath(
              'https://fixture.example/zh-CN/community/post/$value'),
          '/zh-CN/community/post/:id');
      expect(
          msxSanitizedWebPerformancePath(
              'https://fixture.example/research/$value/market'),
          '/research/:id/:id');
    }
    expect(
        msxSanitizedWebPerformancePath(
            'https://fixture.example/console/community'),
        '/unknown');
  });

  test('同源未知导航回退入口业务名，已知导航优先自己的模板', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(
        performance: fake.performance,
        entryUrl: 'https://fixture.example/zh-CN/community?token=fixture');
    for (final path in [
      '/zh-CN/community',
      '/new-private-route?token=fixture',
      '/zh-CN/help-center',
    ]) {
      final url = 'https://fixture.example$path';
      tracker.started(url);
      tracker.finished(url);
    }
    await flushPerformance();
    expect(fake.traces.map((trace) => trace.name), [
      'page_web_community',
      'page_web_community',
      'page_web_help_center',
    ]);
    expect(fake.traces[1].attributes['page'], '/zh-CN/community');
    tracker.dispose();
  });

  test('跨域或不同端口归外链，不借入口业务名或相同路径冒充站内页', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(
        performance: fake.performance,
        entryUrl: 'https://fixture.example/community');
    for (final url in [
      'https://external.example/community',
      'https://fixture.example:8443/private',
      'http://fixture.example/community',
    ]) {
      tracker.started(url);
      tracker.finished(url);
    }
    await flushPerformance();
    expect(fake.traces.map((trace) => trace.name),
        everyElement('page_web_external'));
    expect(fake.traces.map((trace) => trace.attributes['page']),
        everyElement('/external'));
    tracker.dispose();
  });

  test('未知入口和 WebGame 使用固定兜底；重试保留入口，上下文不跨容器', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(
        performance: fake.performance,
        entryUrl: 'https://fixture.example/community');
    tracker.started('https://fixture.example/private');
    tracker.restart();
    tracker.started('https://fixture.example/private');
    tracker.finished('https://fixture.example/private');
    tracker.dispose();
    for (final webGame in [false, true]) {
      final other = MSXWebLoadTracker(
          performance: fake.performance,
          webGame: webGame,
          entryUrl: 'https://fixture.example/private');
      other.started('https://fixture.example/private');
      other.finished('https://fixture.example/private');
      other.dispose();
    }
    await flushPerformance();
    expect(fake.traces.map((trace) => trace.name), [
      'page_web_community',
      'page_web_community',
      'page_web_unknown',
      'page_web_web_game',
    ]);
    expect(fake.traces.first.attributes['outcome'], 'cancelled');
  });
}
