import 'dart:ffi';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_easyloading/flutter_easyloading.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:mmkv/mmkv.dart';
// MMKV 的传递依赖用于替换测试进程中的原生存储。
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:msx/msx_routers_host.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    final original = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _EmptyMmkv();
    addTearDown(() => MMKVPluginPlatform.instance = original);
    await MMKV.initialize(rootDir: 'customer-support-route-test');
  });

  testWidgets('客服推送和旧版应用内链接都打开 Intercom 消息页', (tester) async {
    // 挂载实际 URI 路由，拦截 Intercom 原生调用并使用匿名会话隔离网络。
    const channel = MethodChannel('maido.io/intercom');
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    const legacyChannel = MethodChannel('zendesk_messaging');
    final legacyCalls = <String>[];
    messenger.setMockMethodCallHandler(legacyChannel, (call) async {
      legacyCalls.add(call.method);
      return call.method == 'isInitialized' ? true : null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    addTearDown(() => messenger.setMockMethodCallHandler(legacyChannel, null));

    final router = GoRouter(
      navigatorKey: Global.navigatorKey,
      routes: [GoRoute(path: '/', builder: (_, __) => const SizedBox())],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(routerConfig: router, builder: EasyLoading.init()),
    );
    await tester.pumpAndSettle();

    final handled = await MSXUriRouterBridge.handlePushLink(
      '${MSXRouteScheme.baseUri}/help',
    );
    await tester.pumpAndSettle();
    expect(handled, isTrue);
    expect(calls, contains('loginUnidentifiedUser'));
    expect(calls.where((method) => method == 'displayMessages'), hasLength(1));

    pushTo(
      Global.navigatorKey.currentContext!,
      uri: '${MSXRouteScheme.legacyBaseUri}/help',
    );
    await tester.pumpAndSettle();
    expect(calls.where((method) => method == 'displayMessages'), hasLength(2));
    expect(legacyCalls, isEmpty);

    expect(
        await MSXUriRouterBridge.handleInternalUri(
          '${MSXRouteScheme.scheme}://invalid.test/help',
          false,
        ),
        isFalse);
    expect(calls.where((method) => method == 'displayMessages'), hasLength(2));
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
