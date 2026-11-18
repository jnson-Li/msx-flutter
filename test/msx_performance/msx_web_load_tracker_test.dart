import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';

import 'page_performance_fakes.dart';

void main() {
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
    expect(fake.traces.single.name, 'page_web_preipo');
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

  test('白名单页面命名覆盖语言前缀、hash 路由，任意地址不上传', () {
    expect(msxWebPerformancePage('https://h5.example/en/preipo?id=fixture'),
        'preipo');
    expect(
        msxWebPerformancePage(
            'https://h5.example/#/activity/coupon?token=fixture'),
        'coupon');
    expect(msxWebPerformancePage('https://h5.example/users/fixture-private-id'),
        'other');
    expect(
        msxWebPerformancePage('https://h5.example/?token=fixture',
            webGame: true),
        'web_game');
  });

  test('非网页 URL 不创建 Trace', () {
    final fake = FakePagePerformance();
    final tracker = MSXWebLoadTracker(performance: fake.performance);
    for (final url in [null, '', 'about:blank', 'msxpro://app.com/home']) {
      tracker.started(url);
    }
    expect(fake.traces, isEmpty);
  });
}
