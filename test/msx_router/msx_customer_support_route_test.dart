import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:mmkv/mmkv.dart';
// MMKV 的传递依赖用于替换测试进程中的原生存储。
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_common/msx_app_info_manager.dart';
import 'package:msx/msx_router/msx_native_route_handler.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_single_webview/msx_webview_page.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_upgrade/msx_app_info_utils.dart';
import 'package:msx/msx_untils/msx_help_center.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_main.dart';
import 'package:msx/msx_wallets/msx_wallets_recharge_question.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await Lokalise.initMock();
    final original = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _EmptyMmkv();
    addTearDown(() => MMKVPluginPlatform.instance = original);
    await MMKV.initialize(rootDir: 'customer-support-route-test');
  });

  testWidgets('独立客服和帮助路由分流，充值常见问题仍打开站内帮助中心', (tester) async {
    // 挂载实际 URI 路由，拦截 Intercom 原生调用并使用匿名会话隔离网络。
    const channel = MethodChannel('maido.io/intercom');
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final webRequests = <MSXInitRequest>[];
    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, __) => const MSXWalletsRechargeQuestion(),
        ),
        GoRoute(
          path: '/recharge-futures-help',
          builder: (_, __) => const Scaffold(body: MSXRechargeFuturesHelp()),
        ),
        GoRoute(
          path: MSXRouterManifest.webViewPage,
          builder: (_, state) {
            webRequests.add(state.extra! as MSXInitRequest);
            return const SizedBox.shrink();
          },
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp.router(
          routerConfig: router,
          builder: EasyLoading.init(),
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final handled = await MSXUriRouterBridge.handlePushLink(
      'msxpro://app.com/support',
    );
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(calls, contains('loginUnidentifiedUser'));
    expect(calls.where((method) => method == 'displayMessages'), hasLength(1));

    pushTo(
      Global.navigatorKey.currentContext!,
      uri: '${MSXRouteScheme.legacyBaseUri}/support',
    );
    await tester.pumpAndSettle();
    expect(calls.where((method) => method == 'displayMessages'), hasLength(2));
    expect(webRequests, isEmpty);

    expect(
      await MSXUriRouterBridge.handlePushLink('msxpro://app.com/help'),
      isTrue,
    );
    await tester.pumpAndSettle();
    expect(router.location, MSXRouterManifest.webViewPage);
    expect(webRequests.last.url, MSXHelpCenter.helpCenterUrl);
    router.pop();
    await tester.pumpAndSettle();

    pushTo(
      Global.navigatorKey.currentContext!,
      uri: '${MSXRouteScheme.legacyBaseUri}/help',
    );
    await tester.pumpAndSettle();
    expect(router.location, MSXRouterManifest.webViewPage);
    expect(webRequests.last.url, MSXHelpCenter.helpCenterUrl);
    expect(webRequests, hasLength(2));
    expect(calls.where((method) => method == 'displayMessages'), hasLength(2));
    router.pop();
    await tester.pumpAndSettle();

    // 路由测试页直接走原生路由处理器。
    MSXNativeRouteHandler.handleNativeUri(
      Global.navigatorKey.currentContext!,
      'msxpro://app.com/support/?source=route-test',
    );
    await tester.pumpAndSettle();
    expect(calls.where((method) => method == 'displayMessages'), hasLength(3));
    final faq = find.byType(MSXWalletsRechargeQuestion);
    final strings = Lt.of(tester.element(faq));
    expect(find.text('Help Center'), findsOneWidget);
    for (final oldQuestion in [
      strings.recharge_fast_question_list_one,
      strings.recharge_fast_question_list_two,
      strings.recharge_fast_question_list_three,
      strings.recharge_fast_question_list_four,
    ]) {
      expect(find.text(oldQuestion), findsNothing);
    }
    await tester.tap(find.text(strings.jc_help_center));
    await tester.pumpAndSettle();
    expect(router.location, MSXRouterManifest.webViewPage);
    expect(webRequests.last.url, MSXHelpCenter.helpCenterUrl);
    router.pop();
    await tester.pumpAndSettle();

    final appInfo = MSXAppInfoManager();
    final originalInfo = appInfo.appInfo;
    addTearDown(() => appInfo.initAppInfo(originalInfo));
    appInfo.initAppInfo(MSXAppInfo(lang: 'zh_TW'));
    router.push('/recharge-futures-help');
    await tester.pumpAndSettle();
    expect(find.text(strings.recharge_contract_rulue), findsOneWidget);
    await tester.tap(find.text(strings.jc_help_center));
    await tester.pumpAndSettle();
    expect(router.location, MSXRouterManifest.webViewPage);
    expect(Uri.parse(webRequests.last.url).path, '/zh-TW/help-center');
    router.pop();
    await tester.pumpAndSettle();
    router.pop();
    await tester.pumpAndSettle();

    expect(
        await MSXUriRouterBridge.handleInternalUri(
          '${MSXRouteScheme.scheme}://invalid.test/help',
          false,
        ),
        isFalse);
    expect(calls.where((method) => method == 'displayMessages'), hasLength(3));
    expect(router.location, '/');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}

class _EmptyMmkv extends MMKVPluginPlatform {
  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, __, length) {
            length.value = 0;
            return nullptr;
          };

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeBoolFunc() =>
      (_, __, defaultValue) => defaultValue;
}
