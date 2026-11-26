import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_text_widget.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_tick_ring_painter.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_biz/msx_security_center/msx_state/msx_security_level_state.dart';
import 'package:msx/msx_biz/msx_security_center/msx_widget/msx_security_level_builder.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_info_update_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';

void main() {
  late MSXUserInfoModel? current;
  late MSXUserInfoModel profile;
  late int session;
  late bool supported;
  late int bound;
  late bool fail;
  late int calls;
  late MSXSecurityLevelState state;

  List<MSXFaUserConfig> configs() => [
        MSXFaUserConfig(type: MSXSecurityFaType.ga, bind: 1),
        // 特意不提供邮箱项，子账号邮箱状态从资料读取。
        MSXFaUserConfig(type: MSXSecurityFaType.passkey, bind: bound),
      ];

  setUp(() async {
    await Lokalise.initMock();
    profile = MSXUserInfoModel(
        emailAuth: 1,
        loginPwd: '1',
        authLevel: 2,
        userAccountLevel: 2,
        antiFishingCode: 'MSX387');
    current = MSXUserInfoModel(token: 'test-session');
    session = 1;
    supported = true;
    bound = 1;
    fail = false;
    calls = 0;
    state = MSXSecurityLevelState(
      currentUser: () => current,
      sessionGeneration: () => session,
      fetchUser: () async => profile,
      fetchConfigs: () async {
        calls++;
        if (fail) throw StateError('offline');
        return configs();
      },
      deviceSupported: () async => supported,
    );
  });

  tearDown(() => state.dispose());

  test('未登录不请求私有数据；登录后子账号六项全开为6分', () async {
    current = null;
    await state.refresh();
    expect(calls, 0);
    expect(state.snapshot, isNull);
    current = MSXUserInfoModel(token: 'test-session');
    await state.refresh();
    expect(state.snapshot?.score, 6);
    expect(state.snapshot?.configs.email.bind, 1);
  });

  test('不支持设备即使绑定也不得分；删除最后一把后减分', () async {
    supported = false;
    await state.refresh();
    expect(state.snapshot?.score, 5);
    supported = true;
    await state.refresh();
    expect(state.snapshot?.score, 6);
    bound = 0;
    await state.refresh();
    expect(state.snapshot?.score, 5);
  });

  test('首次请求失败保持未知；刷新失败保留同账号已确认结果', () async {
    fail = true;
    await state.refresh();
    expect(state.snapshot, isNull);
    fail = false;
    await state.refresh();
    fail = true;
    bound = 0;
    await state.refresh();
    expect(state.snapshot?.score, 6);
  });

  test('检测异常保持未知，不把检测异常当作不支持', () async {
    final broken = MSXSecurityLevelState(
      currentUser: () => current,
      sessionGeneration: () => session,
      fetchUser: () async => profile,
      fetchConfigs: () async => configs(),
      deviceSupported: () async => throw StateError('plugin unavailable'),
    );
    addTearDown(broken.dispose);
    await broken.refresh();
    expect(broken.snapshot, isNull);
  });

  test('退出和切换账号后立即隔离快照，登录刷新得到新结果', () async {
    await state.refresh();
    current = null;
    session++;
    expect(state.snapshot, isNull);
    await state.refresh();
    current = MSXUserInfoModel(token: 'next-session');
    session++;
    profile = MSXUserInfoModel(emailAuth: 0, authLevel: 0);
    bound = 0;
    await state.refresh();
    expect(state.snapshot?.score, 1);
  });

  test('旧请求不得覆盖新请求，也不得跨账号写回', () async {
    final pending = <Completer<List<MSXFaUserConfig>?>>[];
    final racing = MSXSecurityLevelState(
      currentUser: () => current,
      sessionGeneration: () => session,
      fetchUser: () async => profile,
      fetchConfigs: () {
        final result = Completer<List<MSXFaUserConfig>?>();
        pending.add(result);
        return result.future;
      },
      deviceSupported: () async => true,
    );
    addTearDown(racing.dispose);
    final old = racing.refresh();
    final latest = racing.refresh(force: true);
    bound = 0;
    pending[1].complete(configs());
    await latest;
    expect(racing.snapshot?.score, 5);
    bound = 1;
    pending[0].complete(configs());
    await old;
    expect(racing.snapshot?.score, 5);
    final previousAccount = racing.refresh();
    session++;
    pending[2].complete(configs());
    await previousAccount;
    expect(racing.snapshot, isNull);
  });

  test('并发展示请求合并；最后一个观察者释放后不再响应事件', () async {
    state.attach();
    state.attach();
    await Future.wait([state.refresh(), state.refresh()]);
    expect(calls, 1);
    state.detach();
    bound = 0;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await Future<void>.delayed(Duration.zero);
    expect(state.snapshot?.score, 5);
    state.detach();
    final before = calls;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await Future<void>.delayed(Duration.zero);
    expect(calls, before);
    expect(state.snapshot?.score, 5);
  });

  testWidgets('两个展示入口同步刷新，退出隐藏旧分数，重新登录后更新', (tester) async {
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    await tester.pumpWidget(MaterialApp(
      navigatorObservers: [observer],
      home: Scaffold(
          body: Column(children: [
        for (final name in ['personal', 'security'])
          MSXSecurityLevelBuilder(
              state: state,
              builder: (context, snapshot) =>
                  Text('$name:${snapshot?.score ?? "--"}')),
      ])),
    ));
    await tester.pumpAndSettle();
    expect(find.text('personal:6'), findsOneWidget);
    expect(find.text('security:6'), findsOneWidget);
    bound = 0;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await tester.pumpAndSettle();
    expect(find.text('personal:5'), findsOneWidget);
    expect(find.text('security:5'), findsOneWidget);
    current = null;
    session++;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(find.text('personal:--'), findsOneWidget);
    expect(find.text('security:--'), findsOneWidget);
    current = MSXUserInfoModel(token: 'new-session');
    session++;
    bound = 1;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(find.text('personal:6'), findsOneWidget);
    expect(find.text('security:6'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    final before = calls;
    eventBus.fire(MSXUserInfoUpdateEvent());
    await tester.pump();
    expect(calls, before);
  });
  testWidgets('实际等级文本与安全卡片使用同一结果，6降为5时同步变中档', (tester) async {
    final observer = LifecycleObserver();
    addTearDown(observer.dispose);
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        navigatorObservers: [observer],
        locale: const Locale('zh', 'CN'),
        localizationsDelegates: Lt.localizationsDelegates,
        supportedLocales: Lt.supportedLocales,
        home: Scaffold(
            body: Column(children: [
          MSXSecurityLevelBuilder(
              state: state,
              builder: (context, snapshot) =>
                  buildSecurityLevelText(context, state: state)),
          MSXAccountSecurityLevelWidget(state: state),
        ])),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('高'), findsNWidgets(2));
    bound = 0;
    await state.refresh(force: true);
    await tester.pumpAndSettle();
    expect(find.text('中'), findsNWidgets(2));
    expect(find.text('高'), findsNothing);
    final paint = tester.widget<CustomPaint>(find.byWidgetPredicate((widget) =>
        widget is CustomPaint && widget.painter is TickRingPainter));
    expect((paint.painter! as TickRingPainter).progress, 5 / 6);
    await tester.pumpWidget(const SizedBox());
  });
}
