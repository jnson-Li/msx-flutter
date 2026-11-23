import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Android Debug 在原生启动前默认关闭 Crashlytics，其他源集不全局关闭', () {
    const key = 'firebase_crashlytics_collection_enabled';
    final manifests = Directory('android/app/src').listSync(recursive: true)
        .whereType<File>().where((file) => file.path.endsWith('/AndroidManifest.xml'));
    final overrides = manifests.where((file) => file.readAsStringSync().contains(key)).toList();
    expect(overrides.map((file) => file.path), ['android/app/src/debug/AndroidManifest.xml']);
    final metadata = RegExp(r'<meta-data\b[^>]*>', dotAll: true)
        .allMatches(overrides.single.readAsStringSync())
        .map((match) => match.group(0)!)
        .singleWhere((tag) => tag.contains('android:name="$key"'));
    expect(metadata, contains('android:value="false"'));
  });

  const key = 'firebase_performance_collection_deactivated';
  test('Android 在首个 Activity 创建前仅取消 Debug 的启动 Trace 回调', () {
    final source = File('android/app/src/main/java/com/app/cv/App.kt')
        .readAsStringSync();
    expect(
      source,
      matches(RegExp(
        r'override fun onCreate\(\) \{\s*super\.onCreate\(\)\s*'
        r'if \(!ProcessUtils\.isMainProcess\(\)\) return\s*'
        r'(?:\s*//[^\n]*\n)*\s*if \(BuildConfig\.BUILD_TYPE == "debug"\) \{\s*'
        r'AppStartTrace\.getInstance\(\)\.unregisterActivityLifecycleCallbacks\(\)\s*\}',
      )),
    );
    expect(File('android/app/build.gradle.kts').readAsStringSync(),
        contains('implementation("com.google.firebase:firebase-perf")'));
  });

  test('Android Debug 不在 SDK 初始化前停用 Performance 采集', () {
    final manifest =
        File('android/app/src/debug/AndroidManifest.xml').readAsStringSync();
    expect(manifest, isNot(contains(key)));
  });

  test('所有 Android 构建类型与 flavor 均不声明采集停用', () {
    final manifests = Directory('android/app/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('/AndroidManifest.xml'));
    expect(
        manifests
            .where((file) => file.readAsStringSync().contains(key))
            .map((file) => file.path),
        isEmpty);
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('id("com.google.firebase.firebase-perf")'));
    expect(
        gradle, isNot(contains('firebasePerformanceInstrumentationEnabled')));
  });
}
