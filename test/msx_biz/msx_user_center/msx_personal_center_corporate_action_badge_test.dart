import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_common/msx_context_extension.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_corporate_action/msx_model/msx_corporate_action_summary.dart';
import 'package:msx/msx_corporate_action/msx_repository/msx_corporate_action_repository.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_channel_config_model.dart';

import 'personal_center_security_fixture.dart';

/// C-3 假仓库：记录调用次数，按需返回结果、失败或挂起，不访问网络。
class _FakeSummaryRepository extends MSXCorporateActionRepository {
  _FakeSummaryRepository({this.summary = MSXCorporateActionSummary.none});

  MSXCorporateActionSummary summary;
  bool failing = false;

  /// 非空时请求会等待它完成，用来模拟慢请求
  Completer<void>? gate;
  int calls = 0;

  @override
  Future<MSXCorporateActionSummary> getSummary() async {
    calls++;
    final result = summary;
    if (gate != null) await gate!.future;
    if (failing) throw StateError('模拟 C-3 失败');
    return result;
  }
}

/// 保留真实个人中心页面，只隔离版本检查等与本测试无关的网络请求。
class _PersonalCenterWithoutNetwork extends MSXPersonalCenterPage {
  const _PersonalCenterWithoutNetwork({
    super.securityState,
    super.corporateActionRepository,
  });

  @override
  MSXPersonalCenterPageState createState() => _PersonalCenterState();
}

class _PersonalCenterState extends MSXPersonalCenterPageState {
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
}

void main() {
  late PersonalCenterSecurityFixture security;

  setUp(() async {
    await Lokalise.initMock();
    security = PersonalCenterSecurityFixture();
    MSXLoginRouters.hasInLoginPage = false;
    const analytics = MethodChannel('sensors_analytics_flutter_plugin');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(analytics, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(analytics, null));
    final previous = MSXUserInfoCase().getUserInfoCase;
    final previousConfig = Global.channelConfigModel;
    final previousAppInfo = MSXAppInfoManager().appInfo;
    MSXUserInfoCase().setUserInfoCase = null;
    Global.channelConfigModel = MSXChannelConfigModel(
      appConfig: MSXAppConfig(hideFutures: false),
    );
    addTearDown(() {
      MSXUserInfoCase().setUserInfoCase = previous;
      Global.channelConfigModel = previousConfig;
      MSXAppInfoManager().appInfo = previousAppInfo;
    });
  });

  void login({int userId = 1}) {
    MSXUserInfoCase().setUserInfoCase =
        MSXUserInfoModel(token: 'fixture', userId: userId);
  }

  void logout() {
    MSXUserInfoCase().setUserInfoCase = null;
  }

  Future<void> pumpPage(
    WidgetTester tester,
    MSXCorporateActionRepository repository, {
    bool dark = false,
  }) async {
    final observer = LifecycleObserver();
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      initialLocation: '/personal-center',
      observers: [observer],
      routes: [
        GoRoute(
            path: '/', builder: (_, __) => const Scaffold(body: Text('home'))),
        GoRoute(
            path: '/personal-center',
            builder: (_, __) => _PersonalCenterWithoutNetwork(
                  securityState: security.state,
                  corporateActionRepository: repository,
                )),
        GoRoute(
            path: MSXLoginRouters.loginPage,
            builder: (_, __) => const Scaffold(body: Text('login'))),
      ],
    );
    addTearDown(router.dispose);
    addTearDown(observer.dispose);
    await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
      theme: dark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
      child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales),
    )));
    await tester.pumpAndSettle();
  }

  final badge =
      find.byKey(const ValueKey('personal_center_company_action_badge'));
  final entry = find.byKey(
      ValueKey('personal_center_${MSXUserCenterRowType.company_action.name}'));

  /// 触发页面刷新角标：和页面重新可见时走同一个方法
  Future<void> refresh(WidgetTester tester) async {
    final state = tester.state<MSXPersonalCenterPageState>(
        find.byType(_PersonalCenterWithoutNetwork));
    await state.refreshCorporateActionBadgeForTest();
    await tester.pumpAndSettle();
  }

  testWidgets('未登录：不请求 C-3，不展示角标，入口仍在', (tester) async {
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true));
    await pumpPage(tester, repository);
    await refresh(tester);

    expect(repository.calls, 0);
    expect(badge, findsNothing);
    expect(entry, findsOneWidget);
  });

  testWidgets('已登录且 hasOngoing 为 true：公司行动入口图标右上角展示橙色小圆点', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary:
            const MSXCorporateActionSummary(hasOngoing: true, ongoingCount: 2));
    await pumpPage(tester, repository);
    await refresh(tester);

    expect(repository.calls, greaterThanOrEqualTo(1));
    expect(badge, findsOneWidget);
    // 角标在公司行动入口内，而不是别的入口
    expect(find.descendant(of: entry, matching: badge), findsOneWidget);
    // 是橙色小圆点：圆形、8x8、颜色取项目的橙色警示色
    final box = tester.widget<Container>(badge);
    final decoration = box.decoration as BoxDecoration;
    expect(decoration.shape, BoxShape.circle);
    expect(tester.getSize(badge), const Size(8, 8));
    final colors = tester.element(entry).cvColors();
    expect(decoration.color, colors.textWarning);
    // 圆点在图标右上角：位于入口图标的右侧、上方
    final icon = find.descendant(of: entry, matching: find.byType(Stack)).first;
    final iconRect = tester.getRect(icon);
    final dotRect = tester.getRect(badge);
    expect(dotRect.center.dx, greaterThan(iconRect.center.dx));
    expect(dotRect.center.dy, lessThan(iconRect.center.dy));
  });

  for (final dark in [false, true]) {
    testWidgets('${dark ? '暗色' : '亮色'}模式：角标描边取页面背景色，暗色下没有白边', (tester) async {
      login();
      final repository = _FakeSummaryRepository(
          summary: const MSXCorporateActionSummary(hasOngoing: true));
      await pumpPage(tester, repository, dark: dark);
      await refresh(tester);
      expect(badge, findsOneWidget);

      final decoration =
          tester.widget<Container>(badge).decoration as BoxDecoration;
      final border = decoration.border! as Border;
      final colors = tester.element(entry).cvColors();
      // 描边和页面背景同色，圆点才能和背景「抠开」
      expect(border.top.color, colors.bgFirst);
      expect(border.top.width, 1.5);
      // 圆点本身仍是橙色
      expect(decoration.color, colors.textWarning);
      if (dark) {
        // 暗色背景下描边不能是白色，否则圆点外会露出一圈白边
        expect(border.top.color, isNot(const Color(0xFFFFFFFF)));
      }
    });
  }

  testWidgets('已登录但 hasOngoing 为 false：不展示角标', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: false));
    await pumpPage(tester, repository);
    await refresh(tester);

    expect(repository.calls, greaterThanOrEqualTo(1));
    expect(badge, findsNothing);
  });

  testWidgets('只有公司行动入口有这个角标，其他入口没有', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true));
    await pumpPage(tester, repository);
    await refresh(tester);

    // 整页只有一个角标，并且在公司行动入口内
    expect(badge, findsOneWidget);
    for (final type in MSXUserCenterRowType.values) {
      if (type == MSXUserCenterRowType.company_action) continue;
      final other = find.byKey(ValueKey('personal_center_${type.name}'));
      if (other.evaluate().isEmpty) continue;
      expect(find.descendant(of: other, matching: badge), findsNothing,
          reason: type.name);
    }
  });

  testWidgets('退出登录：立即清掉角标；重新登录后再次请求并展示', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true));
    await pumpPage(tester, repository);
    await refresh(tester);
    expect(badge, findsOneWidget);

    // 退出事件可以先于全局账号清理，角标应在事件到达时消失。
    final callsBeforeLogout = repository.calls;
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
    expect(repository.calls, callsBeforeLogout);
    await refresh(tester);
    expect(repository.calls, callsBeforeLogout);
    logout();

    // 重新登录：登录事件触发重新请求，角标恢复
    login();
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(repository.calls, greaterThan(callsBeforeLogout));
    expect(badge, findsOneWidget);
  });

  testWidgets('直接换号时立即清掉旧角标，等待新账号结果', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true));
    await pumpPage(tester, repository);
    await refresh(tester);
    expect(badge, findsOneWidget);

    final gate = Completer<void>();
    repository.gate = gate;
    final callsBeforeSwitch = repository.calls;
    login(userId: 2);
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(repository.calls, callsBeforeSwitch + 1);
    expect(badge, findsNothing);

    gate.complete();
    await tester.pumpAndSettle();
    expect(badge, findsOneWidget);
  });

  testWidgets('登录后刷新：后端状态变为没有进行中后，角标消失', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true));
    await pumpPage(tester, repository);
    await refresh(tester);
    expect(badge, findsOneWidget);

    repository.summary = const MSXCorporateActionSummary(hasOngoing: false);
    await refresh(tester);
    expect(badge, findsNothing);
  });

  testWidgets('C-3 失败：保留上一次的角标，不误清也不误展示，页面不抛异常', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true));
    await pumpPage(tester, repository);
    await refresh(tester);
    expect(badge, findsOneWidget);

    // 失败时保留已展示的角标
    repository.failing = true;
    await refresh(tester);
    expect(badge, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('C-3 一开始就失败：不展示角标，入口仍可用', (tester) async {
    login();
    final repository = _FakeSummaryRepository()..failing = true;
    await pumpPage(tester, repository);
    await refresh(tester);

    expect(badge, findsNothing);
    expect(entry, findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('请求期间退出登录：晚到的结果不能再展示上一个账号的角标', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true))
      ..gate = Completer<void>();
    await pumpPage(tester, repository);
    final pending = tester
        .state<MSXPersonalCenterPageState>(
            find.byType(_PersonalCenterWithoutNetwork))
        .refreshCorporateActionBadgeForTest();
    await tester.pump();

    // 请求还没返回时用户退出登录
    logout();
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pump();

    repository.gate!.complete();
    await pending;
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
  });

  testWidgets('旧请求晚于新请求返回：不覆盖新结果', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true))
      ..gate = Completer<void>();
    await pumpPage(tester, repository);
    final state = tester.state<MSXPersonalCenterPageState>(
        find.byType(_PersonalCenterWithoutNetwork));

    // 第一次请求挂起，返回「有进行中」
    final slow = state.refreshCorporateActionBadgeForTest();
    await tester.pump();
    final slowGate = repository.gate!;

    // 第二次请求立刻返回「没有进行中」
    repository
      ..gate = null
      ..summary = const MSXCorporateActionSummary(hasOngoing: false);
    await state.refreshCorporateActionBadgeForTest();
    await tester.pumpAndSettle();
    expect(badge, findsNothing);

    // 旧请求晚到：不能把角标改回展示
    slowGate.complete();
    await slow;
    await tester.pumpAndSettle();
    expect(badge, findsNothing);
  });

  testWidgets('页面销毁后在途请求返回：不再更新界面，也不抛异常', (tester) async {
    login();
    final repository = _FakeSummaryRepository(
        summary: const MSXCorporateActionSummary(hasOngoing: true))
      ..gate = Completer<void>();
    await pumpPage(tester, repository);
    final pending = tester
        .state<MSXPersonalCenterPageState>(
            find.byType(_PersonalCenterWithoutNetwork))
        .refreshCorporateActionBadgeForTest();
    await tester.pump();

    await tester.pumpWidget(const SizedBox());
    repository.gate!.complete();
    await pending;
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });
}
