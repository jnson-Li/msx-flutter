import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_state/msx_security_level_state.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_builder.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_home/msx_new/msx_service/msx_home_security_preload_service.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  late MSXUserInfoModel? current;
  late int session;
  late int userCalls;
  late int configCalls;
  late int deviceCalls;
  late bool failDevice;
  late bool failConfigs;
  late int bound;
  late DateTime now;
  late MSXSecurityLevelState state;
  late MSXHomeSecurityPreloadService service;
  Completer<List<MSXFaUserConfig>?>? pending;

  List<MSXFaUserConfig> configs() => [
        MSXFaUserConfig(type: MSXSecurityFaType.ga, bind: 1),
        MSXFaUserConfig(type: MSXSecurityFaType.passkey, bind: bound),
      ];

  setUp(() {
    current = MSXUserInfoModel(token: 'fixture-a');
    session = 1;
    userCalls = configCalls = deviceCalls = 0;
    failDevice = failConfigs = false;
    bound = 1;
    pending = null;
    now = DateTime(2026, 11, 19);
    state = MSXSecurityLevelState(
      currentUser: () => current,
      sessionGeneration: () => session,
      now: () => now,
      fetchUser: () async {
        userCalls++;
        return MSXUserInfoModel(
            emailAuth: 1,
            loginPwd: '1',
            authLevel: 2,
            antiFishingCode: 'MSX387');
      },
      fetchConfigs: () async {
        configCalls++;
        if (failConfigs) throw StateError('offline');
        if (pending != null) return await pending!.future;
        return configs();
      },
      deviceSupported: () async {
        deviceCalls++;
        if (failDevice) throw StateError('plugin unavailable');
        return true;
      },
    );
    service = MSXHomeSecurityPreloadService(state: state);
    service.onInit();
  });

  tearDown(() {
    service.onClose();
    state.dispose();
  });

  test('首页预加载成功，30秒内复用；过期刷新仍保留已确认等级', () async {
    await state.refreshIfNeeded();
    expect(state.snapshot?.score, 6);
    expect(userCalls, 1);
    await state.refreshIfNeeded();
    expect(userCalls, 1);
    now = now.add(const Duration(seconds: 30));
    pending = Completer();
    final refresh = state.refreshIfNeeded();
    expect(state.snapshot?.score, 6);
    expect(userCalls, 2);
    pending!.complete(configs());
    await refresh;
    expect(deviceCalls, 1);
  });

  test('离开页面后首页继续持有缓存，设置变更使旧等级失效；失败不复活旧等级', () async {
    state.attach();
    await state.refreshIfNeeded();
    state.detach();
    expect(state.snapshot?.score, 6);
    failConfigs = true;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await Future<void>.delayed(Duration.zero);
    expect(state.snapshot, isNull);
    failConfigs = false;
    bound = 0;
    await state.refreshIfNeeded();
    expect(state.snapshot?.score, 5);
  });

  test('未登录不预加载；登录事件合并，刷新和退出后重新登录均隔离账号', () async {
    await state.refreshIfNeeded();
    current = null;
    session++;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await Future<void>.delayed(Duration.zero);
    final before = userCalls;
    await state.refreshIfNeeded();
    expect(userCalls, before);
    expect(state.snapshot, isNull);
    current = MSXUserInfoModel(token: 'fixture-b');
    session++;
    eventBus.fire(MSXUserInfoUpdateEvent(accessToken: 'fixture-b'));
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await Future<void>.delayed(Duration.zero);
    expect(state.snapshot?.score, 6);
    expect(userCalls, before + 1);
    bound = 0;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await Future<void>.delayed(Duration.zero);
    expect(state.snapshot?.score, 5);
  });

  test('退出或切换账号时，在途旧响应不能写回', () async {
    await state.refreshIfNeeded();
    pending = Completer();
    final old = state.refresh();
    current = null;
    session++;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await Future<void>.delayed(Duration.zero);
    current = MSXUserInfoModel(token: 'fixture-b');
    session++;
    pending!.complete(configs());
    await old;
    expect(state.snapshot, isNull);
    pending = null;
    bound = 0;
    await state.refreshIfNeeded();
    expect(state.snapshot?.score, 5);
  });

  test('设备检测失败可重试，成功结果在后续刷新中复用', () async {
    await state.refreshIfNeeded();
    // 用新状态测试首次原生检测失败，避免使用已成功的设备缓存。
    var checks = 0;
    final retryState = MSXSecurityLevelState(
      currentUser: () => current,
      fetchUser: () async => current,
      fetchConfigs: () async => configs(),
      deviceSupported: () async {
        if (++checks == 1) throw StateError('plugin unavailable');
        return true;
      },
    );
    addTearDown(retryState.dispose);
    await retryState.refresh();
    expect(retryState.snapshot, isNull);
    await retryState.refresh();
    expect(retryState.snapshot, isNotNull);
    await retryState.refresh();
    expect(checks, 2);
  });

  testWidgets('首页预加载后首次挂载等级立即可见，页面返回复用缓存并后台刷新', (tester) async {
    await state.refreshIfNeeded();
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    final navigatorKey = GlobalKey<NavigatorState>();
    await tester.pumpWidget(MaterialApp(
      navigatorKey: navigatorKey,
      navigatorObservers: [observer],
      home: const Scaffold(body: Text('home')),
    ));
    void open() => navigatorKey.currentState!.push(MaterialPageRoute<void>(
          builder: (_) => Scaffold(
            body: MSXSecurityLevelBuilder(
              state: state,
              builder: (_, snapshot) =>
                  Text('level:${snapshot?.score ?? "--"}'),
            ),
          ),
        ));
    open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('level:6'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(userCalls, 1);
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(state.snapshot?.score, 6);
    open();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('level:6'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(userCalls, 1);
    // 从子页面返回必须重新确认设置变化，即使仍在30秒内。
    navigatorKey.currentState!.push(MaterialPageRoute<void>(
        builder: (_) => const Scaffold(body: Text('settings'))));
    await tester.pumpAndSettle();
    bound = 0;
    navigatorKey.currentState!.pop();
    await tester.pumpAndSettle();
    expect(find.text('level:5'), findsOneWidget);
    expect(userCalls, 2);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('预加载尚未返回就进入页面，复用同一请求且卸载后不重复订阅', (tester) async {
    await state.refreshIfNeeded();
    state.clear();
    pending = Completer();
    final preload = state.refreshIfNeeded();
    final before = userCalls;
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [observer],
      home: MSXSecurityLevelBuilder(
        state: state,
        builder: (_, snapshot) => Text('level:${snapshot?.score ?? "--"}'),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('level:--'), findsOneWidget);
    expect(userCalls, before);
    pending!.complete(configs());
    await preload;
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    expect(find.text('level:6'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    pending = null;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await tester.pumpAndSettle();
    expect(userCalls, before + 1);
    expect(configCalls, userCalls);
  });
}
