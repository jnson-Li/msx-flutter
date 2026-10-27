import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_2fa/msx_router/msx_security_authentication_router.dart';
import 'package:msx/msx_biz/msx_2fa/msx_security_authentication_new_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_enum/msx_security_center_enum.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_google_authenticator/msx_google_authenticator_bound_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_fa_item_management/msx_security_fa_item_management_page.dart';
import 'package:msx/msx_biz/msx_security_center/msx_model/msx_security_center_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_widgets/msx_button.dart';
import 'package:msx/msx_widgets/msx_common_button_widget.dart';
import 'package:lifecycle/lifecycle.dart';

// 请求替身：仅模拟 getFaCheckItem 返回谷歌验证项，其余返回空数据，不触达真实网关。
class _UnbindFixtureRequests implements MSXRequest {
  final calls = <Map<String, dynamic>>[];

  /// 手动挂起/放行 getFaCheckItem 响应，避免测试环境下响应过快
  /// 与弹窗关闭动画产生 navigator 锁竞态
  Completer<dynamic>? manualCheckItem;
  @override
  dynamic noSuchMethod(Invocation invocation) {
    final args = invocation.namedArguments;
    final path = args[#path] as String?;
    calls.add({
      'method': invocation.memberName,
      'path': path,
      'query': args[#queryParameters],
    });
    if (path?.endsWith('/getFaCheckItem') == true) {
      if (manualCheckItem != null && !manualCheckItem!.isCompleted) {
        return manualCheckItem!.future;
      }
      // 与解绑谷歌接口契约一致：多项验证（faType=2），返回谷歌验证项
      return Future<dynamic>.value({
        'faCheckId': 'fixture-check',
        'faType': 2,
        'faItems': [
          {'validateItemType': 2, 'msgType': 'USER_2015', 'priority': 1}
        ]
      });
    }
    return Future<dynamic>.value(<String, dynamic>{});
  }
}

/// 覆盖谷歌验证器解绑确认后的路由行为：
/// 确认弹窗组件自身会关闭弹窗，业务回调里不得额外 pop，
/// 否则会把 FA 管理页一并 pop 掉，导致 2FA 验证页无法进入（历史缺陷回归用例）。
void main() {
  setUp(() async {
    // l10n 走 mock 数据，避免测试请求 Lokalise 远端配置
    await Lokalise.initMock();
  });

  MSXUserFaConfigs buildConfigs() {
    final configs = MSXUserFaConfigs();
    // 谷歌与邮箱均绑定且启用，才允许进入解绑确认弹窗
    configs.ga =
        MSXFaUserConfig(type: MSXSecurityFaType.ga, bind: 1, enable: 1);
    configs.email =
        MSXFaUserConfig(type: MSXSecurityFaType.email, bind: 1, enable: 1);
    configs.passkey =
        MSXFaUserConfig(type: MSXSecurityFaType.passkey, bind: 0, enable: 0);
    return configs;
  }

  Future<List<dynamic>> pumpUnbindPage(WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final requests = _UnbindFixtureRequests();
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => MSXSecurityFaItemManagementPage(
            faType: MSXSecurityFaType.ga,
            configs: buildConfigs(),
            request: requests,
          ),
        ),
        // 注册 2FA 验证页路由，验证解绑流程能正常进入
        ...MSXSecurityAuthenticationRouters.routersList,
      ],
      // 页面使用 LifecycleAware，需要与生产路由一致注册 lifecycle 观察者
      observers: [defaultLifecycleObserver],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
              routerConfig: router,
              debugShowCheckedModeBanner: false,
              builder: EasyLoading.init(),
              theme: MSXJCThemeData.light,
              locale: const Locale('zh', 'CN'),
              localizationsDelegates: Lt.localizationsDelegates,
              supportedLocales: Lt.supportedLocales)),
    ));
    await tester.pumpAndSettle();
    return [router, requests];
  }

  testWidgets('谷歌解绑确认后停留在当前页并进入2FA验证页', (tester) async {
    final returned = await pumpUnbindPage(tester);
    final GoRouter router = returned[0] as GoRouter;
    final _UnbindFixtureRequests requests = returned[1];

    // 当前为已绑定谷歌验证器状态页，仅提供解绑按钮
    expect(find.byType(MSXGoogleAuthenticatorBoundPage), findsOneWidget);
    await tester.tap(find.byType(MSXCommonButton));
    await tester.pumpAndSettle();

    // 弹出解绑确认底部弹窗（含取消/确认两个 MSXGeneralButton）
    expect(find.byType(MSXGeneralButton), findsNWidgets(2));
    // 勾选复选框后确认按钮才可点击（复选框为弹窗内唯一的 SvgPicture）
    await tester.tap(find.byType(SvgPicture).last);
    await tester.pumpAndSettle();
    // 挂起 getFaCheckItem 响应，先让弹窗完成自身的关闭动画
    requests.manualCheckItem = Completer<dynamic>();
    await tester.tap(find.byType(MSXGeneralButton).last);
    await tester.pumpAndSettle();

    // 回归断言一：确认后弹窗已关闭
    expect(find.byType(MSXGeneralButton), findsNothing);
    // 回归断言二：FA 管理页未被额外 pop，仍停留在路由栈中
    expect(find.byType(MSXGoogleAuthenticatorBoundPage), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.matches.length, 1);
    // 契约断言：解绑流程以 unbindGa('2') 业务类型请求 getFaCheckItem
    final checkItemCall = requests.calls.firstWhere(
        (call) => (call['path'] as String).endsWith('/getFaCheckItem'));
    expect(checkItemCall['query']['faBizType'], '2');

    // 放行 getFaCheckItem 响应，验证能正常进入 2FA 验证页
    requests.manualCheckItem!.complete({
      'faCheckId': 'fixture-check',
      'faType': 2,
      'faItems': [
        {'validateItemType': 2, 'msgType': 'USER_2015', 'priority': 1}
      ]
    });
    await tester.pumpAndSettle();
    // 回归断言三：已进入 2FA 验证页
    expect(find.byType(MSXSecurityAuthenticationNewPage), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.matches.length, 2);
  });
}
