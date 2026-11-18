import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_firebase_trace_context.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';

import 'page_performance_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final mode in MSXFirebaseBuildMode.values) {
    for (final env in MSXEnv.values) {
      test('$mode/$env 的页面与 WebView Trace 均附带两个环境标识', () async {
        final traces = <FakeLoadTrace>[];
        final performance = MSXPagePerformance(
          traceFactory: (name) {
            final trace = FakeLoadTrace(name);
            traces.add(trace);
            return trace;
          },
          enabled: () => true,
          contextProvider: () =>
              MSXFirebaseTraceContext(buildMode: mode, appEnv: env),
        );
        for (final kind in ['frame', 'web']) {
          await performance
              .begin('/home', kind: kind)!
              .finish(MSXLoadOutcome.success);
        }
        for (final trace in traces) {
          expect(trace.attributes['build_mode'], mode.name);
          expect(trace.attributes['app_env'], env.name);
          expect(trace.attributes['page'], '/home');
          expect(trace.attributes['outcome'], 'success');
          // 当前 SDK 每个 Trace 最多五个属性，两个环境标识不能挤掉页面和结果。
          expect(trace.attributes.length, 5);
        }
      });
    }
    test('$mode 启动时正确设置 Crashlytics 默认开关', () async {
      final settings = <bool>[];
      final context =
          MSXFirebaseTraceContext(buildMode: mode, appEnv: MSXEnv.test);
      await context
          .configureCrashlytics((enabled) async => settings.add(enabled));
      expect(settings, [mode != MSXFirebaseBuildMode.debug]);
    });
  }

  test('运行时切环境：旧 Trace 保留开始时的环境，新 Trace 使用新环境', () async {
    final original = jcEnv;
    addTearDown(() => jcEnv = original);
    final fake = FakePagePerformance();
    jcEnv = MSXEnv.test;
    final previous = fake.performance.begin('/home', kind: 'frame')!;
    jcEnv = MSXEnv.prd;
    await previous.finish(MSXLoadOutcome.error);
    await fake.performance
        .begin('/help', kind: 'web')!
        .finish(MSXLoadOutcome.cancelled);
    expect(fake.traces.map((trace) => trace.attributes['app_env']),
        ['test', 'prd']);
    expect(
        fake.traces.every((trace) => trace.attributes['build_mode'] == 'debug'),
        isTrue);
  });

  test('当前 Debug 构建保留性能采集，并默认关闭 Crashlytics', () {
    final context = MSXFirebaseTraceContext.current();
    expect(context.buildMode, MSXFirebaseBuildMode.debug);
    expect(context.crashlyticsCollectionEnabled, isFalse);
    expect(MSXPagePerformance.isCollectionAllowed(firebaseInitialized: true),
        isTrue);
  });
}
