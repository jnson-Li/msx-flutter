import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final podfile = File('ios/Podfile').readAsStringSync();
  final lock = loadYaml(File('ios/Podfile.lock').readAsStringSync()) as YamlMap;
  final pods = <String, List<String>>{};
  for (final entry in lock['PODS'] as YamlList) {
    if (entry is String) {
      pods[entry] = [];
    } else {
      final map = entry as YamlMap;
      pods[map.keys.single as String] =
          (map.values.single as YamlList).cast<String>();
    }
  }

  // 同时校验安装开关和实际解析的依赖图，防止只改注释、保留旧锁文件，
  // 或另一条传递依赖重新引入 IDFA 支持；不初始化 SDK 或访问外部服务。
  test('iOS Analytics 使用新版无 IDFA Core 变体', () {
    expect(podfile, contains(r'$FirebaseAnalyticsWithoutAdIdSupport = true'));
    expect(podfile, contains("\$FirebaseSDKVersion = '12.19.3'"));
    expect(pods['firebase_analytics (12.6.1)'],
        contains('FirebaseAnalytics/Core (~> 12.19.0)'));
    expect(pods.keys, contains('FirebaseAnalytics/Core (12.19.0)'));
    expect(pods.keys, contains('GoogleAppMeasurement/Core (12.19.0)'));
  });

  test('任何已解析依赖均不得重新引入默认 Analytics 或广告标识变体', () {
    final forbidden = RegExp(
      r'^(?:Firebase/Analytics(?:WithoutAdIdSupport)?|Firebase/Core|'
      r'FirebaseAnalytics(?:/AdIdSupport)?|GoogleAppMeasurement(?:/AdIdSupport)?|'
      r'GoogleAppMeasurementIdentitySupport)(?:\s|$)',
    );
    expect(pods.keys.where(forbidden.hasMatch), isEmpty);
    expect(
        pods.values
            .expand((dependencies) => dependencies)
            .where(forbidden.hasMatch),
        isEmpty);
  });

  test('Firebase 原生模块使用实际发布的 12.19 系列', () {
    expect(pods.keys, contains('FirebaseCore (12.19.3)'));
    for (final name in ['FirebaseCrashlytics', 'FirebasePerformance']) {
      expect(pods.keys, contains('$name (12.19.0)'), reason: name);
    }
  });
}
