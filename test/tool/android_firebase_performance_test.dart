import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  const key = 'firebase_performance_collection_deactivated';
  // Debug 源集覆盖所有 flavor，但不会参与 release/internal/profile 的 Manifest 合并。
  test('Android Debug 在 SDK 初始化前停用 Performance 采集', () {
    final manifest =
        File('android/app/src/debug/AndroidManifest.xml').readAsStringSync();
    final application =
        RegExp(r'<application\b[^>]*>(.*?)</application>', dotAll: true)
            .firstMatch(manifest)
            ?.group(1);
    expect(application, isNotNull);
    final metadata = RegExp(r'<meta-data\b[^>]*>', dotAll: true)
        .allMatches(application!)
        .map((match) => match.group(0)!)
        .singleWhere((tag) => tag.contains('android:name="$key"'));
    expect(metadata, contains('android:value="true"'));
  });

  test('采集停用只属于 Debug，不泄漏到其他构建类型或 flavor', () {
    final manifests = Directory('android/app/src')
        .listSync(recursive: true)
        .whereType<File>()
        .where((file) => file.path.endsWith('/AndroidManifest.xml'));
    expect(
        manifests
            .where((file) => file.readAsStringSync().contains(key))
            .map((file) => file.path),
        ['android/app/src/debug/AndroidManifest.xml']);
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('id("com.google.firebase.firebase-perf")'));
    expect(
        gradle, isNot(contains('firebasePerformanceInstrumentationEnabled')));
  });
}
