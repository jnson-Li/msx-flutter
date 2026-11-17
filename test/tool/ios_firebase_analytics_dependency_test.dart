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
  test('iOS Analytics 启用无广告标识变体并保持 SDK 10.9.0', () {
    expect(
      RegExp(r'^\$FirebaseAnalyticsWithoutAdIdSupport\s*=\s*true\s*$',
              multiLine: true)
          .hasMatch(podfile),
      isTrue,
    );
    expect(
      RegExp(r"^\$FirebaseSDKVersion\s*=\s*'10\.9\.0'\s*$", multiLine: true)
          .hasMatch(podfile),
      isTrue,
    );
    expect(pods['firebase_analytics (10.4.1)'],
        contains('Firebase/AnalyticsWithoutAdIdSupport (= 10.9.0)'));
    expect(pods['Firebase/AnalyticsWithoutAdIdSupport (10.9.0)'],
        contains('FirebaseAnalytics/WithoutAdIdSupport (~> 10.9.0)'));
    expect(pods['FirebaseAnalytics/WithoutAdIdSupport (10.9.0)'],
        contains('GoogleAppMeasurement/WithoutAdIdSupport (= 10.9.0)'));
    expect(pods.keys,
        contains('GoogleAppMeasurement/WithoutAdIdSupport (10.9.0)'));
  });

  test('任何已解析依赖均不得重新引入默认 Analytics 或广告标识变体', () {
    final forbidden = RegExp(
      r'^(?:Firebase/(?:Analytics|Core)|FirebaseAnalytics|'
      r'GoogleAppMeasurement)(?:/AdIdSupport)?(?:\s|$)',
    );
    expect(pods.keys.where(forbidden.hasMatch), isEmpty);
    expect(
        pods.values
            .expand((dependencies) => dependencies)
            .where(forbidden.hasMatch),
        isEmpty);
  });

  test('Analytics 切换后 Core、Crashlytics 和 Performance 保持 10.9.0', () {
    for (final name in [
      'Firebase/CoreOnly',
      'FirebaseCore',
      'Firebase/Crashlytics',
      'FirebaseCrashlytics',
      'Firebase/Performance',
      'FirebasePerformance',
    ]) {
      expect(pods.keys, contains('$name (10.9.0)'), reason: name);
    }
  });
}
