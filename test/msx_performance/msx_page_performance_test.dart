import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_env_config.dart';

import 'page_performance_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Debug 已初始化 Firebase 时允许页面加载 Trace，未初始化时不采集', () {
    expect(MSXPagePerformance.isCollectionAllowed(firebaseInitialized: true),
        isTrue);
    expect(MSXPagePerformance.isCollectionAllowed(firebaseInitialized: false),
        isFalse);
  });

  test('同步起止与异步 SDK start 并发时，等待 start 后仅停止一次', () async {
    // 模拟原生平台通道尚未返回时页面已经退出。
    final trace = FakeLoadTrace('fixture')..startGate = Completer<void>();
    final performance = MSXPagePerformance(
      traceFactory: (_) => trace,
      enabled: () => true,
    );
    final load = performance.begin('/orders/:id', kind: 'frame')!;
    final done = load.finish(MSXLoadOutcome.cancelled);
    expect(identical(done, load.finish(MSXLoadOutcome.success)), isTrue);
    expect(trace.events, ['start']);
    trace.startGate!.complete();
    await done;
    expect(trace.events, ['start', 'started', 'stop']);
    expect(trace.attributes, {
      'page': '/orders/:id',
      'kind': 'frame',
      'outcome': 'cancelled',
      'build_mode': 'debug',
      'app_env': jcEnv.name,
    });
    expect(trace.metrics['load_time_ms'], greaterThanOrEqualTo(0));
  });

  for (final microseconds in [0, 999, 1000, 1234567]) {
    test('耗时 $microseconds 微秒以整数毫秒上报，旧指标不再发送', () async {
      final trace = FakeLoadTrace('fixture');
      final performance = MSXPagePerformance(
        traceFactory: (_) => trace,
        enabled: () => true,
        stopwatchFactory: () => _FixedStopwatch(microseconds),
      );
      await performance
          .begin('/home', kind: 'frame')!
          .finish(MSXLoadOutcome.success);
      expect(trace.metrics, {'load_time_ms': microseconds ~/ 1000});
    });
  }

  test('停用采集时不创建任何原生 Trace', () {
    final fake = FakePagePerformance()..enabled = false;
    expect(fake.performance.begin('/home', kind: 'frame'), isNull);
    expect(fake.traces, isEmpty);
  });

  testWidgets('超时后释放，晚到的成功回调不能改写结果', (tester) async {
    final fake = FakePagePerformance(timeout: const Duration(seconds: 2));
    final load = fake.performance.begin('/help', kind: 'web')!;
    await tester.pump(const Duration(seconds: 2));
    await load.finish(MSXLoadOutcome.success);
    expect(fake.traces.single.attributes['outcome'], 'timeout');
    expect(fake.traces.single.events.where((e) => e == 'stop'), hasLength(1));
  });

  test('进入后台终止所有在途加载，恢复后允许新加载', () async {
    final fake = FakePagePerformance();
    fake.performance.begin('/one', kind: 'frame');
    fake.performance.begin('/two', kind: 'web');
    fake.performance.didChangeAppLifecycleState(AppLifecycleState.paused);
    expect(fake.performance.begin('/hidden', kind: 'frame'), isNull);
    await flushPerformance();
    expect(fake.traces.map((t) => t.attributes['outcome']),
        ['background', 'background']);
    fake.performance.didChangeAppLifecycleState(AppLifecycleState.resumed);
    await fake.performance
        .begin('/three', kind: 'frame')!
        .finish(MSXLoadOutcome.success);
    expect(fake.traces.last.attributes['outcome'], 'success');
  });

  for (final stage in ['start', 'attribute', 'stop', 'factory']) {
    test('SDK $stage 失败不影响页面，已启动的 Trace 仍尝试释放', () async {
      final trace = FakeLoadTrace('fixture')
        ..failStart = stage == 'start'
        ..failAttributes = stage == 'attribute'
        ..failStop = stage == 'stop';
      final performance = MSXPagePerformance(
          enabled: () => true,
          traceFactory: (_) {
            if (stage == 'factory') throw StateError('fixture');
            return trace;
          });
      final load = performance.begin('/home', kind: 'frame');
      await load?.finish(MSXLoadOutcome.success);
      expect(trace.events.where((e) => e == 'stop').length,
          stage == 'start' || stage == 'factory' ? 0 : 1);
    });
  }

  test('长页面标识稳定、不同尾部不碰撞且满足 100 字符限制', () {
    final prefix = '/${List.filled(120, 'a').join()}';
    final one = MSXPageLoad.traceName('$prefix/one', 'frame');
    expect(one.length, lessThanOrEqualTo(100));
    expect(one, MSXPageLoad.traceName('$prefix/one', 'frame'));
    expect(one, isNot(MSXPageLoad.traceName('$prefix/two', 'frame')));
  });
}

/// 保留实际开始/结束时序，仅固定单调时钟读数，避免墙钟等待导致换算断言不稳定。
class _FixedStopwatch extends Stopwatch {
  _FixedStopwatch(this.microseconds);
  final int microseconds;
  @override
  int get elapsedMicroseconds => microseconds;
  @override
  int get elapsedMilliseconds => microseconds ~/ 1000;
}
