import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_performance/msx_web_load_history.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';

import 'page_performance_fakes.dart';

void main() {
  test('本地看板可独立记录耗时，关闭调试工具后停止记录', () {
    final history = MSXWebLoadHistory.instance;
    history.clear();
    addTearDown(history.clear);
    addTearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(true));
    final fake = FakePagePerformance()..enabled = false;
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    addTearDown(tracker.dispose);
    const url = 'https://h5.example/en/preipo?id=fixture';

    tracker.started(url);
    tracker.finished(url);
    expect(history.newestFirst.single.path, '/preipo');
    expect(history.newestFirst.single.outcome, MSXLoadOutcome.success);
    expect(fake.traces, isEmpty);

    tracker.started(url);
    MSXDevToolConfig.setDevOpenForCurrentRun(false);
    tracker.finished(url);
    tracker.started(url);
    tracker.finished(url);
    expect(history.newestFirst, hasLength(1));
  });

  test('重定向只统计一次，旧 URL 的完成和子资源错误不提前结束', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    tracker.started('https://h5.example/preipo?token=fixture');
    tracker.started('https://h5.example/preipo/detail');
    tracker.finished('https://h5.example/preipo?token=fixture');
    tracker.failed(url: 'https://h5.example/preipo/detail', mainFrame: false);
    await flushPerformance();
    expect(fake.traces.single.events, isNot(contains('stop')));
    tracker.finished('https://h5.example/preipo/detail');
    tracker.finished('https://h5.example/preipo/detail');
    await flushPerformance();
    expect(fake.traces.single.name, MSXPageLoad.traceName('/preipo', 'web'));
    expect(fake.traces.single.attributes['page'], '/preipo');
    expect(fake.traces.single.attributes['outcome'], 'success');
    expect(fake.traces.single.events.where((e) => e == 'stop'), hasLength(1));
  });

  test('主文档失败后完成回调不覆盖错误，重试独立成功', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    const url = 'https://h5.example/benefit-center';
    tracker.started(url);
    tracker.failed(url: url, mainFrame: true);
    tracker.finished(url);
    tracker.restart();
    tracker.started(url);
    tracker.finished(url);
    await flushPerformance();
    expect(
        fake.traces.map((t) => t.attributes['outcome']), ['error', 'success']);
  });

  test('旧请求错误和 iOS 取消不污染新导航；关闭后释放且忽略回调', () async {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    tracker.started('https://h5.example/about');
    tracker.restart();
    tracker.started('https://h5.example/rate');
    tracker.failed(url: 'https://h5.example/about', mainFrame: true);
    tracker.failed(mainFrame: true, cancelled: true);
    tracker.dispose();
    tracker.started('https://h5.example/preipo');
    tracker.finished('https://h5.example/rate');
    await flushPerformance();
    expect(fake.traces.map((t) => t.attributes['outcome']),
        ['cancelled', 'cancelled']);
  });

  test('页面标识保留脱敏路径，WebGame 同样按路径而不是容器归类', () {
    expect(msxWebPerformancePage('https://h5.example/en/preipo?id=fixture'),
        '/en/preipo');
    expect(
        msxWebPerformancePage(
            'https://h5.example/#/activity/coupon?token=fixture'),
        '/_hash/activity/coupon');
    expect(msxWebPerformancePage('https://h5.example/users/fixture-private-id'),
        '/unknown');
    expect(
        msxWebPerformancePage('https://h5.example/game?token=fixture',
            webGame: true),
        '/game');
  });

  test('停采时不创建 Trace，重试继续按同一脱敏路径聚合', () async {
    final fake = FakePagePerformance()..enabled = false;
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    const url = 'https://h5.example/preipo/detail/fixture-private';
    tracker.started(url);
    tracker.finished(url);
    expect(fake.traces, isEmpty);
    fake.enabled = true;
    tracker.started(url);
    tracker.finished(url);
    tracker.started('https://h5.example/preipo/detail/another-private');
    tracker.finished('https://h5.example/preipo/detail/another-private');
    await flushPerformance();
    expect(fake.traces, hasLength(2));
    expect(fake.traces.first.name, fake.traces.last.name);
    expect(
        fake.traces.every((t) => t.attributes['page'] == '/preipo/detail/:id'),
        isTrue);
    tracker.dispose();
  });

  test('非网页 URL 不创建 Trace', () {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    for (final url in [
      null,
      '',
      'about:blank',
      'msxpro://app.com/home',
      'https:/preipo'
    ]) {
      tracker.started(url);
    }
    expect(fake.traces, isEmpty);
  });
}
