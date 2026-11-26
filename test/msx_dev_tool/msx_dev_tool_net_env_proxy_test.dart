import 'dart:ffi';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_net_env.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  setUpAll(() async {
    final originalStorage = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _ProxyTestStorage();
    addTearDown(() => MMKVPluginPlatform.instance = originalStorage);
    await MSXMMKVUtil.initialize(rootDir: 'dev-tool-proxy-test');
  });

  testWidgets('网络配置应用和关闭代理时仍更新主请求客户端', (tester) async {
    final request = MSXRequest();
    final originalIp = MSXDevToolConfig.proxyIp;
    final originalPort = MSXDevToolConfig.proxyPort;
    addTearDown(() {
      MSXDevToolConfig.proxyIp = originalIp;
      MSXDevToolConfig.proxyPort = originalPort;
      request.resetProxy();
    });
    MSXDevToolConfig.proxyIp = '';
    MSXDevToolConfig.proxyPort = '';
    request.resetProxy();
    final originalAdapter = request.dioForTesting.httpClientAdapter;

    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: MSXJCDevTool())),
    );
    await tester.pumpAndSettle();

    final ipField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Mac的IP地址',
    );
    final portField = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == '代理端口（如8888）',
    );
    await tester.ensureVisible(ipField);
    await tester.enterText(ipField, '127.0.0.1');
    await tester.ensureVisible(portField);
    await tester.enterText(portField, '8888');
    final apply = find.text('应用代理');
    await tester.ensureVisible(apply);
    await tester.tap(apply);
    await tester.pumpAndSettle();

    expect(MSXDevToolConfig.proxyIp, '127.0.0.1');
    expect(MSXDevToolConfig.proxyPort, '8888');
    expect(find.text('当前代理：127.0.0.1:8888'), findsOneWidget);
    final manualAdapter = request.dioForTesting.httpClientAdapter;
    expect(manualAdapter, isNot(same(originalAdapter)));

    final reset = find.text('关闭代理');
    await tester.ensureVisible(reset);
    await tester.tap(reset);
    await tester.pumpAndSettle();

    expect(MSXDevToolConfig.proxyIp, isEmpty);
    expect(MSXDevToolConfig.proxyPort, isEmpty);
    expect(find.text('当前代理：未设置'), findsOneWidget);
    expect(request.dioForTesting.httpClientAdapter, isNot(same(manualAdapter)));
  });
}

class _ProxyTestStorage extends MMKVPluginPlatform {
  @override
  Future<String> initialize(
    String rootDir, {
    String? groupDir,
    int logLevel = 1,
  }) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, __, ___, ____) => 1;
}
