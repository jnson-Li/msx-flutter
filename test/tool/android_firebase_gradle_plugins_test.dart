import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final root = File('android/build.gradle.kts').readAsStringSync();
  final app = File('android/app/build.gradle.kts').readAsStringSync();

  // 防止 SDK 后续升级再次留下独立 FCM 版本，或回退到不兼容的 v2 属性。
  test('FCM 不声明独立版本，继续应用 FlutterFire 和 Firebase 插件', () {
    expect(
        RegExp(r'implementation\("com.google.firebase:firebase-messaging"\)')
            .hasMatch(app),
        isTrue);
    expect(RegExp(r'firebase-messaging:').hasMatch(app), isFalse);
    for (final plugin in [
      'com.google.gms.google-services',
      'com.google.firebase.crashlytics',
      'com.google.firebase.firebase-perf',
    ]) {
      expect(app, contains('id("$plugin")'));
    }
  });

  test('固定现代构建插件组合，Flutter SDK 不升级', () {
    for (final dependency in [
      'com.google.gms:google-services:4.6.0',
      'com.google.firebase:firebase-crashlytics-gradle:3.0.8',
      'com.google.firebase:perf-plugin:2.0.2',
    ]) {
      expect(root, contains('classpath("$dependency")'));
    }
    expect(jsonDecode(File('.fvmrc').readAsStringSync())['flutter'], '3.38.10');
  });

  test('Release mapping 上传保留原开关及默认关闭，使用 v3 属性', () {
    expect(app, contains('rootProject.extra["fireBaseUpload"]'));
    expect(app, contains('?.toBoolean() ?: false'));
    expect(app, contains('mappingFileUploadEnabled = fbUpload'));
    expect(app, isNot(contains('isMappingFileUploadEnabled')));
    expect(File('android/gradle.properties').readAsStringSync(),
        contains('fireBaseUpload=false'));
  });
}
