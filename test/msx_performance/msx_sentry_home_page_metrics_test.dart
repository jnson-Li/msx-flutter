import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_performance/msx_sentry_home_observer.dart';
import 'package:msx/msx_performance/msx_sentry_home_performance.dart';

import 'msx_sentry_home_performance_test.dart' show RecordingSpan;

class ControlledClock extends Stopwatch {
  int value = 0;
  @override
  int get elapsedMilliseconds => value;
}

class ResourceBundle extends CachingAssetBundle {
  int calls = 0;
  Object? error;
  @override
  Future<ByteData> load(String key) async {
    calls++;
    if (error != null) throw error!;
    return ByteData.sublistView(Uint8List.fromList([104, 105]));
  }
}

void main() {
  const path = '/ex/app/public/banner/list';
  late ControlledClock clock;
  late RecordingSpan span;
  late MSXSentryHomePerformance performance;
  late List<VoidCallback> frames;
  setUp(() {
    clock = ControlledClock();
    span = RecordingSpan();
    frames = [];
    performance = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () => span,
      userIdProvider: () => '10001',
      stopwatchFactory: () => clock,
    );
    performance.requestDisplayFrame = (load, revision) {
      frames.add(() => load.displayedFrame(revision));
    };
  });

  testWidgets('路径、UID、数据和绘制边界分离，不上传资源指标', (tester) async {
    final load = performance.begin()!;
    final request = performance.request(path, 'GET')!;
    final data = performance.beginData('home_banner')!;
    load.firstFrame();
    clock.value = 100;
    request.finish(status: 200);
    expect(frames, isEmpty);
    clock.value = 150;
    data.finish();
    expect(frames.length, 1);
    clock.value = 236;
    frames.last();
    expect(span.finishes, 0);
    final displayedBefore = DateTime.now();
    clock.value = 2236;
    await tester.pump(const Duration(seconds: 2));
    expect(span.tags['outcome'], 'settled');
    expect(span.data['business.first_screen'], 236);
    expect(span.data['business_data_ready'], 150);
    expect(span.data, isNot(contains('business.resource_load')));
    expect(span.data, isNot(contains('resource_count')));
    expect(span.data['business.render'], 86);
    expect(span.data['observation_ms'], 2236);
    expect(span.endedAt!.isAfter(displayedBefore), isFalse);
    for (final item in [span, ...span.children]) {
      expect(item.tags['page.path'], '/main/home');
      expect(item.tags['uid'], '10001');
    }
  });

  testWidgets('延迟数据使旧候选帧失效，不能提前结束新的模型任务', (tester) async {
    performance.begin()!.firstFrame();
    final oldFrame = frames.last;
    final data = performance.beginData('late_model')!;
    oldFrame();
    await tester.pump(const Duration(seconds: 3));
    expect(span.finishes, 0);
    clock.value = 300;
    data.finish();
    frames.last();
    await tester.pump(const Duration(seconds: 2));
    expect(span.data['business.first_screen'], 300);
    expect(span.children.single.finishes, 1);
  });

  testWidgets('数据任务预算到上限明确标记不完整采集', (tester) async {
    performance.begin()!.firstFrame();
    for (var i = 0; i < 160; i++) {
      performance.beginData('model')!.finish();
    }
    expect(performance.beginData('model'), isNull);
    frames.last();
    await tester.pump(const Duration(seconds: 2));
    expect(span.tags['capture_limited'], 'true');
    expect(span.data['data_task_count'], 160);
  });

  testWidgets('数据超时不冒充首屏完成，结束在途任务且忽略迟到回调', (tester) async {
    performance.begin()!.firstFrame();
    frames.last();
    final data = performance.beginData('model')!;
    await tester.pump(const Duration(seconds: 30));
    expect(span.tags['outcome'], 'timeout');
    expect(span.data.containsKey('business.first_screen'), isFalse);
    expect(span.children.single.finishes, 1);
    data.finish();
    expect(span.children.single.finishes, 1);
  });

  testWidgets('数据异常保留失败状态和后续绘制帧', (tester) async {
    performance.begin()!.firstFrame();
    performance.beginData('model')!.finish(outcome: 'error');
    frames.last();
    await tester.pump(const Duration(seconds: 2));
    expect(span.tags['outcome'], 'error');
    expect(span.children.single.tags['outcome'], 'error');
  });

  test('数据观察透传原结果、原异常，并等待模型应用完成', () async {
    final load = performance.begin()!;
    final pending = Completer<int>();
    var applied = false;
    final result = performance.observeData('home_banner', () async {
      final value = await pending.future;
      applied = true;
      return value;
    });
    load.firstFrame();
    expect(frames, isEmpty);
    pending.complete(7);
    expect(await result, 7);
    expect(applied, isTrue);
    expect(frames.length, 1);
    final error = StateError('fixture');
    await expectLater(
        performance.observeData('home_banner', () async => throw error),
        throwsA(same(error)));
    expect(span.children.last.tags['outcome'], 'error');
    load.finish('cancelled');
  });

  testWidgets('页面沿用原资源 bundle，资源读取不产生 span 或资源指标', (tester) async {
    final inner = ResourceBundle();
    Future<String>? asset;
    await tester.pumpWidget(DefaultAssetBundle(
        bundle: inner,
        child: MSXSentryHomeObserver(
            active: true,
            performance: performance,
            child: Builder(builder: (context) {
              expect(DefaultAssetBundle.of(context), same(inner));
              asset ??=
                  DefaultAssetBundle.of(context).loadString('assets/icon.svg');
              return const SizedBox();
            }))));
    expect(await asset, 'hi');
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(inner.calls, 1);
    expect(span.children, isEmpty);
    expect(span.data.keys, isNot(contains('business.resource_load')));
    expect(span.data.keys, isNot(contains('resource_count')));
    expect(span.tags['ready_scope'], 'observed_http_and_models');
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('真实页面先等待数据，再经过绘制帧；重建不重复，缓存返回重新计时', (tester) async {
    late MSXSentryHomeActivity data;
    var visits = 0;
    final roots = <RecordingSpan>[];
    final owner = MSXSentryHomePerformance(
      enabled: () => true,
      startTransaction: () {
        final root = RecordingSpan();
        roots.add(root);
        visits++;
        return root;
      },
    );
    Widget page(bool active) => MSXSentryHomeObserver(
          active: active,
          performance: owner,
          child: Builder(builder: (_) => const SizedBox()),
        );
    await tester.pumpWidget(page(true));
    data = owner.beginData('fixture')!;
    await tester.pump();
    await tester.pump(const Duration(seconds: 3));
    expect(roots.first.finishes, 0);
    data.finish();
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(roots.first.tags['outcome'], 'settled');
    expect(roots.first.data, contains('business.render'));
    await tester.pumpWidget(page(true));
    expect(visits, 1);
    owner.reload();
    await tester.pump();
    expect(visits, 2);
    expect(roots.last.tags['trigger'], 'pull_refresh');
    await tester.pumpWidget(page(false));
    await tester.pumpWidget(page(true));
    expect(visits, 3);
    await tester.pumpWidget(const SizedBox());
    expect(roots.last.tags['outcome'], 'cancelled');
  });
}
