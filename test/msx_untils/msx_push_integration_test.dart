import 'dart:io';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_untils/msx_intercom_service.dart';
import 'package:msx/msx_untils/msx_intercom_config.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('Android route bridge announces readiness after installing its listener',
      () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    const channel = MethodChannel('uri_router_bridge');
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    await MSXUriRouterBridge.initialize();
    expect(calls, ['ready']);
  });

  test('push links reject malformed schemes and unauthorized internal hosts',
      () {
    for (final value in [
      null,
      '',
      'javascript:alert(1)',
      'file:///tmp/example',
      'msxpro://evil/notifications',
      'https:///'
    ]) {
      expect(MSXUriRouterBridge.validPushLink(value), isNull);
    }
    for (final value in [
      'msxpro://app.com/futures/usd-m?market=btc_usdt&side=SELL',
      'https://example.com/path',
      'http://example.com/path'
    ]) {
      expect(MSXUriRouterBridge.validPushLink(value), value);
    }
  });

  test('customer service uses the SDK initialized by the native host',
      () async {
    const channel = MethodChannel('maido.io/intercom');
    final calls = <String>[];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final service = MSXIntercomService(fetchServiceToken: () async => null);

    await service.showCustomerService(isLoggedIn: false, language: 'en');
    await service.clearSession();

    expect(calls, isNot(contains('initialize')));
    expect(
        calls,
        containsAll([
          'setLauncherVisibility',
          'setInAppMessagesVisibility',
          'loginUnidentifiedUser',
          'displayMessages',
          'logout'
        ]));
  });

  test('iOS native configuration is generated from the central client file',
      () async {
    final directory = await Directory.systemTemp.createTemp('push-config-test');
    addTearDown(() => directory.delete(recursive: true));
    final output = '${directory.path}/PushConfig.plist';
    final result =
        await Process.run('ruby', ['scripts/generate_push_config.rb', output]);
    expect(result.exitCode, 0, reason: 'Client configuration generator failed');
    final content = await File(output).readAsString();
    for (final name in [
      'intercomAppId',
      'intercomIosApiKey',
      'mtpushAppKey',
      'mtpushChannel'
    ]) {
      // 仅断言字段存在，不将 SDK 参数值写入失败信息或测试输出。
      expect(content.contains('<key>$name</key><string>'), isTrue,
          reason: 'Missing $name');
    }
    expect(
      content.contains('<key>mtpushAppKey</key><string>$mtpushAppKey</string>'),
      isTrue,
      reason: 'Generated iOS push config must match mtpushAppKey',
    );
  });

  test('iOS entitlements enable APNs push environment', () {
    final entitlements = File('ios/MSX/MSX.entitlements').readAsStringSync();
    expect(
      RegExp(r'<key>aps-environment</key>\s*<string>(development|production)</string>')
          .hasMatch(entitlements),
      isTrue,
      reason: 'iOS entitlements must declare aps-environment for APNs',
    );
  });

  // 执行真实 iOS 配置生成器，覆盖测试 Release、生产内部包及默认/兼容环境参数。
  const channelCases = [
    _ChannelCase('Debug', {'MSXEnv': 'prd'}, 'developer-default'),
    _ChannelCase('Profile', {'MSXEnv': 'prd'}, 'developer-default'),
    _ChannelCase('Release', {'MSXEnv': 'test'}, 'developer-default'),
    _ChannelCase('Release', {'MSXEnv': 'pre'}, 'developer-default'),
    _ChannelCase('Release', {'MSXEnv': 'develop'}, 'developer-default'),
    _ChannelCase('Release', {'MSXEnv': 'prd'}, 'production'),
    _ChannelCase('Release-Store', {'MSXEnv': 'prd'}, 'production'),
    _ChannelCase('Release', {'MSXEnv': 'prd', 'ENABLE_DEVTOOL': 'true'},
        'developer-default'),
    _ChannelCase('Release', <String, String>{}, 'production'),
    _ChannelCase('Release', {'MSXEnv': 'invalid'}, 'developer-default'),
    _ChannelCase('Release', {'MCMEnv': 'test'}, 'developer-default'),
    _ChannelCase('', {'MSXEnv': 'prd'}, 'developer-default'),
    _ChannelCase(
        'Release',
        {
          'MSXEnv': 'prd',
          'ENABLE_DEVTOOL': 'false',
          'MSX_PACKAGE_PURPOSE': 'internal'
        },
        'developer-default'),
    _ChannelCase('Release', {'MSXEnv': 'prd', 'MSX_PACKAGE_PURPOSE': 'store'},
        'production'),
    _ChannelCase('Release', {'MSXEnv': 'prd', 'MSX_PACKAGE_PURPOSE': 'unknown'},
        'developer-default'),
  ];
  for (var index = 0; index < channelCases.length; index++) {
    final scenario = channelCases[index];
    final configuration = scenario.configuration;
    final defines = scenario.defines;
    final expected = scenario.expected;
    test('push channel follows package purpose: case $index', () async {
      final directory =
          await Directory.systemTemp.createTemp('push-channel-test');
      addTearDown(() => directory.delete(recursive: true));
      final output = '${directory.path}/PushConfig.plist';
      final result = await Process.run('ruby', [
        'scripts/generate_push_config.rb',
        output
      ], environment: {
        'CONFIGURATION': configuration,
        'DART_DEFINES': defines.entries
            .map((entry) =>
                base64Encode(utf8.encode('${entry.key}=${entry.value}')))
            .join(','),
      });
      expect(result.exitCode, 0,
          reason: 'Channel configuration generation failed');
      final content = await File(output).readAsString();
      expect(
          content
              .contains('<key>mtpushChannel</key><string>$expected</string>'),
          isTrue,
          reason: 'Wrong channel for package-purpose case $index');
    });
  }

  // Workspace selection follows the service environment, independent of build mode/package purpose.
  for (final scenario in [
    {'environment': 'develop', 'appId': intercomTestAppId, 'iosKey': intercomTestIosApiKey},
    {'environment': 'test', 'appId': intercomTestAppId, 'iosKey': intercomTestIosApiKey},
    {'environment': 'pre', 'appId': intercomProductionAppId, 'iosKey': intercomProductionIosApiKey},
    {'environment': 'prd', 'appId': intercomProductionAppId, 'iosKey': intercomProductionIosApiKey},
  ]) {
    test('Intercom workspace follows MSXEnv=${scenario['environment']}', () async {
      final directory = await Directory.systemTemp.createTemp('intercom-env-');
      addTearDown(() => directory.delete(recursive: true));
      final output = '${directory.path}/PushConfig.plist';
      final result = await Process.run(
        'ruby',
        ['scripts/generate_push_config.rb', output],
        environment: {
          'CONFIGURATION': 'Release',
          'DART_DEFINES': base64Encode(utf8.encode('MSXEnv=${scenario['environment']}')),
        },
      );
      expect(result.exitCode, 0, reason: 'Intercom config generation failed');
      final content = await File(output).readAsString();
      expect(
        content.contains(
            '<key>intercomAppId</key><string>${scenario['appId']}</string>'),
        isTrue,
      );
      expect(content.contains(
          '<key>intercomIosApiKey</key><string>${scenario['iosKey']}</string>'),
          isTrue, reason: 'Platform key must match the selected workspace');
    });
  }

  test('native tap gate queues cold starts and suppresses duplicate callbacks',
      () async {
    final directory = await Directory.systemTemp.createTemp('push-tap-test');
    addTearDown(() => directory.delete(recursive: true));
    final mainFile = File('${directory.path}/main.swift');
    // 执行真实 Swift 门禁逻辑，覆盖未挂载窗口、重复回调、不同通知与超时再次点击。
    await mainFile.writeAsString('''
import Foundation
var gate = PushTapGate()
let payload: [AnyHashable: Any] = ["message": "fixture"]
let now = Date(timeIntervalSince1970: 100)
precondition(!gate.accept(payload, ready: false, now: now))
precondition(gate.takePending() != nil)
precondition(gate.takePending() == nil)
precondition(gate.accept(payload, ready: true, now: now))
precondition(!gate.accept(payload, ready: true, now: now.addingTimeInterval(2)))
precondition(gate.accept(payload, ready: true, now: now.addingTimeInterval(3)))
precondition(gate.accept(["message": "other"], ready: true, now: now.addingTimeInterval(3)))
precondition(PushTapGate.validBusinessLink(nil) == nil)
precondition(PushTapGate.validBusinessLink("javascript:alert(1)") == nil)
precondition(PushTapGate.validBusinessLink("msxpro://app.com/notifications") != nil)
precondition(PushTapGate.validBusinessLink("msxpro://evil/notifications") == nil)
precondition(PushTapGate.validBusinessLink("https://example.com/path") != nil)
precondition(PushTapGate.acceptsUniversalLinkHost("msx.tech"))
precondition(PushTapGate.acceptsUniversalLinkHost("x.msx.tech"))
precondition(PushTapGate.acceptsUniversalLinkHost("pre.msxzcun.click"))
precondition(!PushTapGate.acceptsUniversalLinkHost(nil))
precondition(!PushTapGate.acceptsUniversalLinkHost("example.com"))
''');
    final executable = '${directory.path}/gate';
    final compile = await Process.run('xcrun', [
      'swiftc',
      '-module-cache-path',
      '${directory.path}/cache',
      'ios/MSX/PushTapGate.swift',
      mainFile.path,
      '-o',
      executable,
    ]);
    expect(compile.exitCode, 0,
        reason: 'Native tap gate compilation failed: ${compile.stderr}');
    final result = await Process.run(executable, []);
    expect(result.exitCode, 0,
        reason: 'Native cold-start/deduplication regression');
  }, skip: !Platform.isMacOS ? 'Requires the macOS Swift toolchain' : false);
}

// 测试场景显式区分构建类型、现有环境参数与期望渠道，兼容项目 Dart 语言版本。
class _ChannelCase {
  const _ChannelCase(this.configuration, this.defines, this.expected);

  final String configuration;
  final Map<String, String> defines;
  final String expected;
}
