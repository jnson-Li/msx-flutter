import 'dart:async';
import 'dart:io';

import 'package:adjust_sdk/adjust_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_adjust/msx_AdjustManager.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_manager/msx_case/msx_user_info_case.dart';
import 'package:package_info_plus/package_info_plus.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const adjustChannel = MethodChannel('com.adjust.sdk/api');
  const sensorsChannel = MethodChannel('sensors_analytics_flutter_plugin');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final manager = MSXAdjustManager();

  test('Adjust production package matches the Android release configuration',
      () {
    final config = File('android/config.gradle').readAsStringSync();
    final package =
        RegExp(r'applicationId\s*:\s*"([^"]+)"').firstMatch(config)!.group(1);
    expect(MSXStringConstants.newPackagesName, package);
  });

  for (final package in ['com.msx.exapp', 'com.aiden', 'com.dac.msx']) {
    test('Adjust initializes the expected SDK configuration for $package',
        () async {
      final previousLegacyToken = manager.jcAdjustToken;
      final previousMsxToken = manager.msxAdjustToken;
      final previousAppToken = manager.appToken;
      final previousEvents = Map<String, String>.from(manager.eventMap as Map);
      final previousOldEvents =
          Map<String, String>.from(manager.oldEventMap as Map);
      final previousUser = MSXUserInfoCase().getUserInfoCase;
      final previousAdid = manager.getAdid();
      final done = Completer<void>();
      Map<dynamic, dynamic>? sdkConfig;
      manager.jcAdjustToken = 'fixture-old';
      manager.msxAdjustToken = 'fixture-msx';
      MSXUserInfoCase().setUserInfoCase = null;
      PackageInfo.setMockInitialValues(
        appName: 'MSX',
        packageName: package,
        version: '1.0.0',
        buildNumber: '1',
        buildSignature: '',
      );
      messenger.setMockMethodCallHandler(adjustChannel, (call) async {
        if (call.method == 'initSdk') sdkConfig = call.arguments as Map;
        if (call.method == 'addGlobalPartnerParameter' &&
            (call.arguments as Map)['key'] == 'sensors_is_login') {
          done.complete();
        }
        return null;
      });
      messenger.setMockMethodCallHandler(sensorsChannel, (_) async => '');
      try {
        manager.init(AdjustEnvironment.sandbox);
        await done.future.timeout(const Duration(seconds: 5));
        final expected =
            package == 'com.msx.exapp' ? 'fixture-msx' : 'fixture-old';
        expect(sdkConfig, isNotNull);
        expect(sdkConfig!['appToken'], expected);
        expect(manager.appToken, expected);
        expect(manager.eventMap, MSXAdjustName().setAdjustMap(expected));
      } finally {
        messenger.setMockMethodCallHandler(adjustChannel, null);
        messenger.setMockMethodCallHandler(sensorsChannel, null);
        manager.jcAdjustToken = previousLegacyToken;
        manager.msxAdjustToken = previousMsxToken;
        manager.appToken = previousAppToken;
        manager.setAdjustMap(previousEvents);
        manager.setOldAdjustMap(previousOldEvents);
        manager.setAdid(previousAdid);
        manager.adjustConfig = null;
        MSXUserInfoCase().setUserInfoCase = previousUser;
      }
    });
  }
}
