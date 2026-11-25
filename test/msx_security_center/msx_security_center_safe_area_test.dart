import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_code_main_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_new_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_widget/msx_security_authentication_item_view.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_download_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_router/msx_security_center_routers.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:msx/msx_manager/msx_model/msx_user_model.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_user_center/msx_ui/msx_user_account_info_page.dart';
import 'package:msx/msx_user_center/msx_widget/msx_security_center_tab_page.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';

// 保留真实账户 Tab 和安全中心的点击入口，隔离原生设备查询及本地存储。
class _OfflineSecurityTab extends MSXSecurityCenterTabPage {
  const _OfflineSecurityTab();

  @override
  State<MSXSecurityCenterTabPage> createState() => _OfflineSecurityTabState();
}

class _OfflineSecurityTabState extends MSX_SecurityCenterTabPageState {
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
}

Widget _accountTab(int index, MSXUserInfoModel? _) =>
    index == 1 ? const _OfflineSecurityTab() : const SizedBox();

void main() {
  setUpAll(() async {
    await Lokalise.initMock();
    final font = FontLoader('Switzer')
      ..addFont(rootBundle.load('fonts/Switzer-Regular.otf'));
    await font.load();
  });

  setUp(() {
    final userCase = MSXUserInfoCase();
    final previousUser = userCase.getUserInfoCase;
    userCase.setUserInfoCase =
        MSXUserInfoModel(userId: 1000, token: 'fixture-session');
    final request = MSXRequest();
    final previousRequestUser = request.userInfo;
    final previousHost = request.host;
    request.host = 'fixture.invalid';
    final unexpected = <String>[];
    final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
      final path = options.uri.path;
      Object? data;
      if (path.endsWith('/user/fa')) {
        data = [
          {'type': 'GA', 'bind': 0, 'enable': 0}
        ];
      } else if (path.endsWith('/getFaCheckItem')) {
        data = {
          'faCheckId': 'fixture-check',
          'faType': 2,
          'faItems': [
            {'validateItemType': 2, 'priority': 1}
          ],
        };
      } else if (!path.endsWith('/getUserInfo')) {
        unexpected.add(path);
      }

      // 用户资料保持空响应，避免触发推送、统计及原生缓存同步。
      handler.resolve(Response<Object>(
        requestOptions: options,
        statusCode: 200,
        data: {'code': 0, 'data': data},
      ));
    });
    request.dioForTesting.interceptors.insert(0, interceptor);
    addTearDown(() {
      request.dioForTesting.interceptors.remove(interceptor);
      request.host = previousHost;
      request.userInfo = previousRequestUser;
      userCase.setUserInfoCase = previousUser;
      expect(unexpected, isEmpty);
    });
  });

  Future<GoRouter> mount(WidgetTester tester, {bool embedded = false}) async {
    final router = GoRouter(
      observers: [defaultLifecycleObserver],
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => MSXUserAccountInfoPage(
            pageIndex: 1,
            embedded: embedded,
            tabContentBuilder: _accountTab,
          ),
        ),
        ...MSXSecurityCenterRouters.routersList,
        ...MSXSecurityAuthenticationRouters.routersList,
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          builder: EasyLoading.init(),
          routerConfig: router,
          theme: MSXJCThemeData.light,
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    ));
    await tester.pumpAndSettle();
    return router;
  }

  testWidgets('安全中心入口、谷歌验证器和二次验证共用当前侧边安全区', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(466, 900);
    tester.view.padding = const FakeViewPadding(top: 24, right: 84, bottom: 34);
    addTearDown(tester.view.reset);
    final router = await mount(tester);
    final tabs = find.byType(TabBarView);
    final tabState = tester.state(tabs);
    final l10n = Lt.of(tester.element(tabs));
    expect(tester.getRect(tabs).right, 382);
    expect(MediaQuery.of(tester.element(tabs)).padding.right, 0);
    final google = find.text(l10n.tfa_google_auth).hitTestable();
    await tester.tap(google);
    await tester.pumpAndSettle();

    final download = find.byType(MSXGoogleAuthenticatorDownloadPage);
    expect(download, findsOneWidget);
    final bind =
        find.descendant(of: download, matching: find.byType(MSXCommonButton));
    expect(tester.getRect(bind).right, 382 - 16);
    await tester.tap(bind);
    await tester.pumpAndSettle();

    expect(find.byType(MSXSecurityAuthenticationNewPage), findsOneWidget);
    final factor = find.byType(MSXSecurityAuthenticationItemView);
    expect(tester.getRect(factor).right, lessThanOrEqualTo(382));
    expect(factor.hitTestable(), findsOneWidget);
    tester.view.padding = const FakeViewPadding(left: 64, right: 20);
    await tester.pumpAndSettle();
    expect(tester.getRect(factor).left, greaterThanOrEqualTo(64));
    expect(tester.getRect(factor).right, lessThanOrEqualTo(446));

    await tester.tap(factor);
    // 验证码输入会持续播放光标动画，只等待路由过渡完成。
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    final codePage = find.byType(MSXSecurityAuthenticationCodeMainPage);
    expect(codePage, findsOneWidget);
    final codeField =
        find.descendant(of: codePage, matching: find.byType(EditableText));
    final codeRect = tester.getRect(codeField);
    expect(codeRect.left, greaterThanOrEqualTo(64));
    expect(codeRect.right, lessThanOrEqualTo(446));

    router.pop();
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();
    expect(tester.getRect(bind).right, 446 - 16);
    router.pop();
    await tester.pumpAndSettle();
    expect(tester.state(tabs), same(tabState));
    expect(tester.getRect(tabs).left, 64);
    expect(tester.getRect(tabs).right, 446);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('嵌入安全中心按实际横向空间布局，普通手机无额外边距', (tester) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = const Size(390, 844);
    tester.view.padding = const FakeViewPadding(top: 47, bottom: 34);
    addTearDown(tester.view.reset);
    await mount(tester, embedded: true);
    final tabs = find.byType(TabBarView);
    final state = tester.state(tabs);
    expect(tester.getRect(tabs).width, 390);
    tester.view.physicalSize = const Size(951, 669);
    tester.view.padding =
        const FakeViewPadding(left: 20, right: 64, bottom: 34);
    tester.view.viewPadding =
        const FakeViewPadding(left: 20, right: 64, bottom: 34);
    await tester.pumpAndSettle();
    expect(tester.state(tabs), same(state));
    expect(tester.getRect(tabs).left, 20);
    expect(tester.getRect(tabs).right, 887);
    expect(MediaQuery.of(tester.element(tabs)).viewPadding.bottom, 34);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
