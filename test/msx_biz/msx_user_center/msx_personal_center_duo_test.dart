import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_user_center/msx_personal_center_page.dart';
import 'package:msx/msx_biz/msx_user_center/msx_widget/msx_personal_center_header_cards.dart';
import 'package:msx/msx_biz/msx_user_center/msx_user_center_unlogin_widget.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_user_center/msx_ui/msx_user_account_info_page.dart';
import 'package:msx/msx_user_center/msx_user_center_routers.dart';
import 'package:msx/msx_widgets/msx_app_bar.dart';

import '../../msx_corporate_action/msx_corporate_action_fake_repository.dart';
import 'personal_center_security_fixture.dart';

// 挂载真实个人中心和账户页，只隔离账户/版本请求及各 Tab 的外部依赖。
class _OfflinePersonal extends MSXPersonalCenterPage {
  _OfflinePersonal({
    required super.accountTabContentBuilder,
    required super.securityState,
  }) : super(
          corporateActionRepository: MSXCorporateActionFakeSummaryRepository(),
        );
  @override
  MSXPersonalCenterPageState createState() => _OfflinePersonalState();
}

class _OfflinePersonalState extends MSXPersonalCenterPageState {
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
  void refresh() => setState(() {});
}

class _Draft extends StatefulWidget {
  const _Draft(
      {required this.index, required this.user, required this.onDispose});
  final int index;
  final MSXUserInfoModel? user;
  final VoidCallback onDispose;
  @override
  State<_Draft> createState() => _DraftState();
}

class _DraftState extends State<_Draft> with AutomaticKeepAliveClientMixin {
  final input = TextEditingController();
  @override
  bool get wantKeepAlive => true;
  @override
  void dispose() {
    input.dispose();
    widget.onDispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return Column(children: [
      Text('section:${widget.index}:${widget.user?.nickName}'),
      TextField(key: ValueKey('draft_${widget.index}'), controller: input),
    ]);
  }
}

MSXUserInfoModel fixture({int id = 1, String name = 'TEST_ACCOUNT'}) =>
    MSXUserInfoModel(
        token: 'fixture-not-a-real-token',
        userId: id,
        nickName: name,
        userAccountLevel: 1,
        realName: 'fixture',
        mobileAuth: 1,
        emailAuth: 1,
        googleAuth: 1);

Widget host(Widget page) => ProviderScope(
        child: MSXAppTheme(
      theme: MSXAppThemeData.light(),
      child: MaterialApp(
        locale: const Locale('zh', 'CN'),
        supportedLocales: Lt.supportedLocales,
        localizationsDelegates: Lt.localizationsDelegates,
        navigatorObservers: [defaultLifecycleObserver],
        home: page,
      ),
    ));

void main() {
  late PersonalCenterSecurityFixture security;

  setUp(() async {
    await Lokalise.initMock();
    security = PersonalCenterSecurityFixture();
    final old = MSXUserInfoCase().getUserInfoCase;
    addTearDown(() => MSXUserInfoCase().setUserInfoCase = old);
    MSXUserInfoCase().setUserInfoCase = fixture();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
            const MethodChannel('sensors_analytics_flutter_plugin'),
            (_) async => null);
  });

  void viewport(WidgetTester tester, double width, {double height = 900}) {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = Size(width, height);
  }

  testWidgets('个人中心按安全区分配更宽侧栏，功能卡片文字有足够宽度', (tester) async {
    addTearDown(tester.view.reset);
    for (final width in [840.0, 1000.0, 1400.0]) {
      viewport(tester, width);
      tester.view.padding = const FakeViewPadding();
      await tester.pumpWidget(
        host(
          _OfflinePersonal(
            securityState: security.state,
            accountTabContentBuilder: (index, user) =>
                _Draft(index: index, user: user, onDispose: () {}),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final nav = tester.getRect(
        find.byKey(const ValueKey('personal_duo_nav_0')),
      );
      final account = tester.getRect(find.byType(MSXUserAccountInfoPage));
      expect(nav.width, closeTo((width * .42).clamp(380.0, 460.0), .001));
      expect(account.width, greaterThanOrEqualTo(420));
      expect(account.left, nav.right + 1);
      final cards = find.byType(MSXPersonalCenterHeaderCards);
      expect(cards, findsOneWidget);
      final title = tester.getSize(
        find.descendant(
          of: cards,
          matching: find.text(
            Lt.of(tester.element(cards)).welfare_center_title,
          ),
        ),
      );
      expect(title.width, greaterThanOrEqualTo(60));
      expect(tester.takeException(), isNull);
    }
    // 非对称侧边区域参与分栏计算，不能只扩大左栏后侵占资料区。
    viewport(tester, 1000);
    tester.view.padding = const FakeViewPadding(left: 64, right: 84);
    await tester.pumpAndSettle();
    final nav = tester.getRect(
      find.byKey(const ValueKey('personal_duo_nav_0')),
    );
    final account = tester.getRect(find.byType(MSXUserAccountInfoPage));
    expect(nav.left, 64);
    expect(nav.width, 380);
    expect(account.width, 471);
    expect(account.right, 916);
    viewport(tester, 900);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('personal_duo_nav_0')), findsNothing);
    expect(find.byType(MSXUserAccountInfoPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Duo 双栏功能区沿用主干的三组入口', (tester) async {
    addTearDown(tester.view.reset);
    viewport(tester, 1000, height: 1600);
    await tester.pumpWidget(host(_OfflinePersonal(
      securityState: security.state,
      accountTabContentBuilder: (index, user) =>
          _Draft(index: index, user: user, onDispose: () {}),
    )));
    await tester.pumpAndSettle();

    final l10n = Lt.of(tester.element(find.byType(_OfflinePersonal)));
    final common = find.text(l10n.personal_center_common_features);
    final trading = find.text(l10n.personal_center_trading_tools);
    final features = find.text(l10n.personal_center_main_features);
    final preIpo = find.byKey(const ValueKey('personal_center_pre_ipo'));
    final companyAction =
        find.byKey(const ValueKey('personal_center_company_action'));
    expect(
        tester.getTopLeft(common).dy, lessThan(tester.getTopLeft(trading).dy));
    expect(
        tester.getTopLeft(trading).dy, lessThan(tester.getTopLeft(preIpo).dy));
    expect(
        tester.getTopLeft(preIpo).dy, lessThan(tester.getTopLeft(features).dy));
    expect(tester.getTopLeft(features).dy,
        lessThan(tester.getTopLeft(companyAction).dy));
  });

  testWidgets('真实个人中心双栏切换账户Tab，折叠/键盘/再展开保留输入和State', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    viewport(tester, 1000);
    addTearDown(tester.view.resetViewInsets);
    var disposed = 0;
    await tester.pumpWidget(host(_OfflinePersonal(
        securityState: security.state,
        accountTabContentBuilder: (index, user) =>
            _Draft(index: index, user: user, onDispose: () => disposed++))));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('personal_duo_nav_0')), findsOneWidget);
    expect(
        tester
            .widget<MSXUserAccountInfoPage>(find.byType(MSXUserAccountInfoPage))
            .embedded,
        isTrue);
    final accountState = tester.state(find.byType(MSXUserAccountInfoPage));
    await tester.enterText(find.byKey(const ValueKey('draft_0')), 'preserved');
    final profileState = tester.state(find.byType(_Draft).first);
    await tester.tap(find.byKey(const ValueKey('personal_duo_nav_1')));
    await tester.pumpAndSettle();
    expect(find.text('section:1:TEST_ACCOUNT'), findsOneWidget);
    expect(
        tester
            .widget<ListTile>(find.byKey(const ValueKey('personal_duo_nav_1')))
            .selected,
        isTrue);
    viewport(tester, 390);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('personal_duo_nav_1')), findsNothing);
    expect(find.text('section:1:TEST_ACCOUNT'), findsOneWidget);
    expect(
        tester.state(find.byType(MSXUserAccountInfoPage)), same(accountState));
    viewport(tester, 1000);
    tester.view.viewInsets = const FakeViewPadding(bottom: 380);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('personal_duo_nav_1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('personal_duo_nav_0')));
    await tester.pumpAndSettle();
    expect(find.text('preserved'), findsOneWidget);
    expect(tester.state(find.byType(_Draft).first), same(profileState));
    expect(disposed, 0);
    tester.view.resetViewInsets();
    await tester.pumpWidget(const SizedBox());
    expect(disposed, greaterThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('登录、资料刷新、退出及换号不泄露上一个账户面板', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    viewport(tester, 1000);
    MSXUserInfoCase().setUserInfoCase = null;
    var created = 0;
    await tester.pumpWidget(host(_OfflinePersonal(
      securityState: security.state,
      accountTabContentBuilder: (index, user) {
        created++;
        return _Draft(index: index, user: user, onDispose: () {});
      },
    )));
    await tester.pumpAndSettle();
    expect(find.byType(MSXUserCenterUnloginWidget), findsOneWidget);
    expect(find.byType(MSXUserAccountInfoPage), findsNothing);
    expect(created, 0);
    MSXUserInfoCase().setUserInfoCase = fixture();
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.byKey(const ValueKey('draft_0')), 'old private input');
    final accountState = tester.state(find.byType(MSXUserAccountInfoPage));
    MSXUserInfoCase().setUserInfoCase = fixture(name: 'REFRESHED');
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(
        tester.state(find.byType(MSXUserAccountInfoPage)), same(accountState));
    expect(find.text('section:0:REFRESHED'), findsOneWidget);
    expect(find.text('old private input'), findsOneWidget);
    // 真实退出链路先发事件，再异步清除全局资料；不得短暂重新创建私有面板。
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(find.byType(MSXUserAccountInfoPage), findsNothing);
    expect(find.text('old private input'), findsNothing);
    expect(find.byType(MSXUserCenterUnloginWidget), findsOneWidget);
    expect(find.textContaining('REFRESHED'), findsNothing);
    MSXUserInfoCase().setUserInfoCase = fixture(id: 2, name: 'NEXT_ACCOUNT');
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();
    expect(find.text('section:0:NEXT_ACCOUNT'), findsOneWidget);
    expect(tester.state(find.byType(MSXUserAccountInfoPage)),
        isNot(same(accountState)));
    expect(find.text('old private input'), findsNothing);
    await tester.pumpWidget(const SizedBox());
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: false));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('折叠后的详情返回菜单，普通手机入口继续走原账户路由', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    viewport(tester, 1000);
    await tester.pumpWidget(host(_OfflinePersonal(
        securityState: security.state,
        accountTabContentBuilder: (index, user) =>
            _Draft(index: index, user: user, onDispose: () {}))));
    await tester.pumpAndSettle();
    viewport(tester, 390);
    await tester.pumpAndSettle();
    final state =
        tester.state<MSXPersonalCenterPageState>(find.byType(_OfflinePersonal));
    final appBar = tester.widget<MSXJCAppBar>(find.byType(MSXJCAppBar).first);
    expect(appBar.onWillPop!(), isFalse);
    await tester.pumpAndSettle();
    expect(find.byType(MSXUserAccountInfoPage), findsNothing);
    expect(state.mounted, isTrue);
    final router = GoRouter(observers: [
      defaultLifecycleObserver
    ], routes: [
      GoRoute(
          path: '/',
          builder: (context, routerState) => _OfflinePersonal(
                securityState: security.state,
                accountTabContentBuilder: null,
              )),
      GoRoute(
          path: MSXUserCenterRouters.accountInfo,
          builder: (context, routerState) => Scaffold(
              body: Text(
                  'account-route:${routerState.queryParams['pageIndex']}'))),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
        child: MSXAppTheme(
            theme: MSXAppThemeData.light(),
            child: MaterialApp.router(
                routerConfig: router,
                locale: const Locale('zh', 'CN'),
                localizationsDelegates: Lt.localizationsDelegates,
                supportedLocales: Lt.supportedLocales))));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('TEST_ACCOUNT').first);
    await tester.pumpAndSettle();
    expect(find.text('account-route:0'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
  testWidgets('手机首次展开默认资料，系统返回先关闭折叠后的账户详情', (tester) async {
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    viewport(tester, 390);
    await tester.pumpWidget(host(_OfflinePersonal(
        securityState: security.state,
        accountTabContentBuilder: (index, user) =>
            _Draft(index: index, user: user, onDispose: () {}))));
    await tester.pumpAndSettle();
    expect(find.byType(MSXUserAccountInfoPage), findsNothing);
    viewport(tester, 1000);
    await tester.pumpAndSettle();
    expect(find.text('section:0:TEST_ACCOUNT'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('personal_duo_nav_2')));
    await tester.pumpAndSettle();
    viewport(tester, 390);
    await tester.pumpAndSettle();
    expect(find.text('section:2:TEST_ACCOUNT'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byType(_OfflinePersonal), findsOneWidget);
    expect(find.byType(MSXUserAccountInfoPage), findsNothing);
    expect(find.textContaining('TEST_ACCOUNT'), findsWidgets);
    expect(tester.takeException(), isNull);
  });
}
