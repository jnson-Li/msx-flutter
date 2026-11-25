import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
// 使用锁定 SDK 的官方测试入口，隔离原生初始化和外部上报。
// ignore: depend_on_referenced_packages
import 'package:firebase_core_platform_interface/test.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_performance_platform_interface/src/pigeon/messages.pigeon.dart';
// ignore: depend_on_referenced_packages, implementation_imports
import 'package:firebase_crashlytics_platform_interface/src/pigeon/messages.pigeon.dart'
    as crash;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_performance/msx_firebase_trace_context.dart';
import 'package:msx/msx_performance/msx_page_performance.dart';
import 'package:msx/msx_performance/msx_web_load_tracker.dart';

import 'page_performance_fakes.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setupFirebaseCoreMocks();
  const prefix =
      'dev.flutter.pigeon.firebase_performance_platform_interface.FirebasePerformanceHostApi';
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final starts = <String>[];
  final stops = <TraceAttributes>[];
  var failStart = false;

  // 走生产使用的 Firebase Trace 适配器和新版 Pigeon 编解码，
  // 仅在原生边界 mock；避免假 Trace 通过却丢失毫秒指标或环境属性。
  setUpAll(() async {
    TestFirebaseCoreHostApi.setUp(_FirebaseCoreHost());
    await Firebase.initializeApp();
  });
  setUp(() {
    starts.clear();
    stops.clear();
    failStart = false;
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
          '$prefix.startTrace', FirebasePerformanceHostApi.pigeonChannelCodec),
      (message) async {
        starts.add((message as List<Object?>).single! as String);
        if (failStart) return <Object?>['fixture', 'start rejected', null];
        return <Object?>[7];
      },
    );
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
          '$prefix.stopTrace', FirebasePerformanceHostApi.pigeonChannelCodec),
      (message) async {
        final args = message as List<Object?>;
        expect(args.first, 7);
        stops.add(args[1]! as TraceAttributes);
        return <Object?>[null];
      },
    );
  });
  tearDown(() {
    MSXPagePerformance.instance.dispose();
    for (final method in ['startTrace', 'stopTrace']) {
      messenger.setMockMessageHandler('$prefix.$method', null);
    }
  });

  for (final kind in ['frame', 'web']) {
    test('$kind 在新版 SDK 通道保留毫秒指标和五个属性，仅结束一次', () async {
      final load =
          MSXPagePerformance.instance.begin('/sdk-fixture', kind: kind)!;
      await load.finish(MSXLoadOutcome.success);
      await load.finish(MSXLoadOutcome.error);
      expect(starts, [MSXPageLoad.traceName('/sdk-fixture', kind)]);
      expect(stops, hasLength(1));
      expect(stops.single.metrics!.keys, ['load_time_ms']);
      expect(stops.single.metrics!['load_time_ms'], greaterThanOrEqualTo(0));
      expect(stops.single.attributes, {
        'page': '/sdk-fixture',
        'kind': kind,
        'outcome': 'success',
        'build_mode': 'debug',
        'app_env': jcEnv.name,
      });
    });
  }

  test('WebView 脱敏路径经真实 SDK 通道保留五个属性与毫秒指标', () async {
    final tracker = MSXWebLoadTracker();
    const url =
        'https://fixture-user:fixture-secret@h5.example/app/#/community/post/fixture-private-id?token=fixture-token';
    tracker.started(url);
    tracker.finished(url);
    await flushPerformance();
    expect(starts,
        [MSXPageLoad.traceName('/app/_hash/community/post/:id', 'web')]);
    expect(stops, hasLength(1));
    expect(stops.single.attributes, {
      'page': '/app/_hash/community/post/:id',
      'kind': 'web',
      'outcome': 'success',
      'build_mode': 'debug',
      'app_env': jcEnv.name,
    });
    expect(stops.single.metrics!.keys, ['load_time_ms']);
    expect(stops.single.metrics!['load_time_ms'], greaterThanOrEqualTo(0));
    tracker.dispose();
  });

  test('新版 SDK 拒绝启动时页面正常结束，且不停止无效句柄', () async {
    failStart = true;
    final load = MSXPagePerformance.instance.begin('/sdk-error', kind: 'web')!;
    await load.finish(MSXLoadOutcome.error);
    expect(starts, hasLength(1));
    expect(stops, isEmpty);
  });

  test('Debug 默认关闭设置经新版 Crashlytics 通道传递', () async {
    const name =
        'dev.flutter.pigeon.firebase_crashlytics_platform_interface.FirebaseCrashlyticsHostApi.setCrashlyticsCollectionEnabled';
    final values = <bool>[];
    messenger.setMockDecodedMessageHandler<Object?>(
      const BasicMessageChannel<Object?>(
          name, crash.FirebaseCrashlyticsHostApi.pigeonChannelCodec),
      (message) async {
        values.add((message as List<Object?>).single! as bool);
        return <Object?>[false];
      },
    );
    addTearDown(() => messenger.setMockMessageHandler(name, null));
    await MSXFirebaseTraceContext.current().configureCrashlytics(
        FirebaseCrashlytics.instance.setCrashlyticsCollectionEnabled);
    expect(values, [false]);
    expect(
        FirebaseCrashlytics.instance.isCrashlyticsCollectionEnabled, isFalse);
  });
}

/// 官方 Core mock 不提供 Crashlytics 初始常量，补齐插件实际启动契约。
class _FirebaseCoreHost extends MockFirebaseApp {
  @override
  Future<List<CoreInitializeResponse>> initializeCore() async {
    final apps = await super.initializeCore();
    for (final app in apps) {
      app.pluginConstants['plugins.flutter.io/firebase_crashlytics'] = {
        'isCrashlyticsCollectionEnabled': true,
      };
    }
    return apps;
  }
}
