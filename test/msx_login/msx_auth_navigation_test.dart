import 'package:flutter_svg/flutter_svg.dart';
import 'package:msx/generated/jc_assets.dart';
import 'package:msx/main.dart' show Global;
import 'package:msx/msx_biz/msx_login/msx_ui/msx_local_auth_set_page.dart';
import 'package:msx/msx_biz/msx_2fa/msx_util/msx_2fa_check_item_utils.dart';
import 'package:msx/msx_common/msx_events/msx_flutter_event_bus.dart';
import 'package:msx/msx_common/msx_events/msx_user_login_event_bus.dart';
import 'package:msx/msx_widgets/msx_checkbox.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_welcome_join_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_login/msx_login_routers.dart';
import 'package:msx/msx_biz/msx_login/msx_ui/msx_login_page.dart';
import 'support/msx_auth_test_support.dart';

void main() {
  setUpAuthTests();

  authTest('注册成功页的去交易入口返回主页面', (tester) async {
    final router = await pumpAuthPage(
        tester, const MSXWelcomeJoinPage(registrationComplete: true),
        canPop: true);
    expect(find.text('您的账户已创建成功'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('registration-go-trade')));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
  });

  // 本地生物识别设置页跳过与安全退出测试：
  // 验证在登录流程中进入生物识别（面容/指纹）设置页面后，点击“跳过”能安全彻底清理整个登录栈（包括本地认证页和底层的登录页），
  // 并保存“不再提示”设置，避免跳过设置后错误倒退回登录页面。
  authTest('本地生物识别设置页跳过安全退出整个登录流程，避免倒退回登录页', (tester) async {
    final fakeRepo = FakeLoginRepository();

    await pumpAuthPage(
      tester,
      const Scaffold(body: Text('rootPage')),
      globalNavigator: true,
      routeBuilders: {
        MSXLoginRouters.loginPage: (_) => MSXLoginPage(
              loginRepository: fakeRepo,
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
            ),
        MSXLoginRouters.localAuthSetPage: (_) => MSXLocalAuthSetPage(
              authType: 2,
              loginRepository: fakeRepo,
            ),
      },
    );

    // 跳转至登录页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    // 从登录页面跳转至本地认证设置页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.localAuthSetPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLocalAuthSetPage), findsOneWidget);

    // 验证设置面容解锁页面图标与使用面容解锁页面一致（MsximageAsset.assetSvgMsx2faImgFidoAuth，尺寸 63x63）
    final setFaceIdSvg = tester.widget<SvgPicture>(find
        .descendant(
            of: find.byType(MSXLocalAuthSetPage),
            matching: find.byType(SvgPicture))
        .at(1));
    expect(setFaceIdSvg.width, 63);
    expect(setFaceIdSvg.height, 63);
    expect(setFaceIdSvg.bytesLoader.toString(),
        contains(MsximageAsset.assetSvgMsx2faImgFidoAuth));

    // 点击复选框勾选“不再提示”
    final checkboxFinder = find.byType(MSXCheckboxView);
    expect(checkboxFinder, findsOneWidget);
    await tester.tap(checkboxFinder);
    await tester.pumpAndSettle();

    // 点击右上角“跳过”
    final skipFinder =
        find.text(Lt.of(Global.navigatorKey.currentContext!).skip);
    expect(skipFinder, findsOneWidget);
    await tester.tap(skipFinder);
    await tester.pumpAndSettle();

    // 验证：彻底清除整个登录栈，直接回到主界面或上级页面，不再残留登录页或本地认证页
    expect(find.byType(MSXLocalAuthSetPage), findsNothing);
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('rootPage'), findsOneWidget);
    expect(fakeRepo.promptForLocalAuth, isTrue);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // 本地生物识别设置页关闭测试：
  // 验证在本地认证设置页面点击左上角关闭按钮，同样能触发安全退出逻辑，清理全部登录层级
  authTest('本地生物识别设置页点击左上角关闭图标安全退出登录栈', (tester) async {
    final fakeRepo = FakeLoginRepository();

    await pumpAuthPage(
      tester,
      const Scaffold(body: Text('rootPage')),
      globalNavigator: true,
      routeBuilders: {
        MSXLoginRouters.loginPage: (_) => MSXLoginPage(
              loginRepository: fakeRepo,
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
            ),
        MSXLoginRouters.localAuthSetPage: (_) => MSXLocalAuthSetPage(
              authType: 2,
              loginRepository: fakeRepo,
            ),
      },
    );

    // 跳转至登录页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    // 从登录页面跳转至本地认证设置页面
    Global.navigatorKey.currentContext!.push(MSXLoginRouters.localAuthSetPage);
    await tester.pumpAndSettle();
    expect(find.byType(MSXLocalAuthSetPage), findsOneWidget);

    // 点击左上角关闭按钮（通过 SvgPicture 定位）
    final closeSvg = find
        .descendant(
            of: find.byType(MSXLocalAuthSetPage),
            matching: find.byType(SvgPicture))
        .first;
    await tester.tap(closeSvg);
    await tester.pumpAndSettle();

    // 验证：关闭图标同样触发安全退出，彻底清除登录栈
    expect(find.byType(MSXLocalAuthSetPage), findsNothing);
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('rootPage'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // 全局登录状态事件监听测试：
  // 验证登录页在接收到全局登录成功通知（例如通行密钥验证完成）时，能够自动识别并完成退栈，防止登录成功后登录页面依然挂载在前端
  authTest('登录页监听到全局登录成功事件 MSXUserLoginStatusEvent 时自动退栈', (tester) async {
    final fakeRepo = FakeLoginRepository();
    await pumpAuthPage(
      tester,
      const Scaffold(body: Text('returned')),
      globalNavigator: true,
      routeBuilders: {
        MSXLoginRouters.loginPage: (_) => MSXLoginPage(
              loginRepository: fakeRepo,
              securityService: FakeSecurityRepository(),
              challengeService: FakeChallenge(),
            ),
      },
    );

    Global.navigatorKey.currentContext!.push(MSXLoginRouters.loginPage);
    await tester.pumpAndSettle();

    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    // 触发全局登录成功事件（通行密钥验证成功后发布）
    eventBus.fire(MSXUserLoginStatusEvent(isLogin: true));
    await tester.pumpAndSettle();

    // 验证登录页自动退栈回到原页面
    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('returned'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // loginPop 登录退出清理工具函数测试：
  // 验证 loginPop 能正确识别 Navigator 路由栈中的登录页面并彻底退出，同时重置 hasInLoginPage 全局标记
  authTest('loginPop 针对登录栈进行彻底清理并复位 hasInLoginPage', (tester) async {
    final fakeRepo = FakeLoginRepository();
    await pumpAuthPage(
      tester,
      MSXLoginPage(
        loginRepository: fakeRepo,
        securityService: FakeSecurityRepository(),
        challengeService: FakeChallenge(),
      ),
      canPop: true,
      globalNavigator: true,
    );

    expect(find.byType(MSXLoginPage), findsOneWidget);
    MSXLoginRouters.hasInLoginPage = true;

    loginPop(Global.navigatorKey.currentContext!);
    await tester.pumpAndSettle();

    expect(find.byType(MSXLoginPage), findsNothing);
    expect(find.text('returned'), findsOneWidget);
    expect(MSXLoginRouters.hasInLoginPage, isFalse);
  });

  // 引导页移除测试：验证访问旧引导页路由直接重定向回首页（/），不再展示引导页
  authTest('访问注册引导页路由直接重定向至首页', (tester) async {
    final router = GoRouter(
      initialLocation: MSXLoginRouters.registerGuidePage,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const Scaffold(body: Text('home-main-page')),
        ),
        ...MSXLoginRouters.routersList,
      ],
    );
    await tester.pumpWidget(MaterialApp.router(routerConfig: router));
    await tester.pumpAndSettle();
    expect(router.routeInformationProvider.value.uri.path, '/');
    expect(find.text('home-main-page'), findsOneWidget);
  });
}
