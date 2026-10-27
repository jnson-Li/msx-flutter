import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 测试与正式包身份完全分离，Google Play 与普通渠道遵循同一环境规则。
  test('all Android flavors resolve the requested application package', () {
    final config = File('android/config.gradle').readAsStringSync();
    final ids = {
      for (final key in ['applicationId', 'testAppId'])
        key: RegExp('$key\\s*:\\s*"([^"]+)"').firstMatch(config)?.group(1),
    };
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    for (final entry in {
      'JuTest': 'testAppId',
      'JuTestGp': 'testAppId',
      'JuPro': 'applicationId',
      'JuProGp': 'applicationId',
    }.entries) {
      final start = gradle.indexOf('create("${entry.key}")');
      expect(start, greaterThanOrEqualTo(0));
      final next = gradle.indexOf('\n        create(', start + 1);
      final body = gradle.substring(start, next < 0 ? gradle.length : next);
      expect(body,
          contains('applicationId = configs["${entry.value}"] as String'));
      expect(ids[entry.value],
          entry.value == 'testAppId' ? 'com.aiden' : 'com.app.msx');
    }
    expect(gradle, isNot(contains('applicationIdSuffix')));
  });

  test('app permissions and file provider authority follow applicationId', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(
        manifest,
        contains(
            r'android:name="${applicationId}.permission.JOPERATE_MESSAGE"'));
    expect(manifest,
        contains(r'android:authorities="${applicationId}.fileProvider"'));
  });

  // Google Services 按应用包名选择客户端配置；每个 flavor 都必须能匹配到对应项。
  test('Firebase Android clients match every flavor application identity', () {
    for (final entry in {
      'android/app/google-services.json': 'com.app.msx',
      'android/app/src/JuPro/google-services.json': 'com.app.msx',
      'android/app/src/JuProGp/google-services.json': 'com.app.msx',
      'android/app/src/JuTest/google-services.json': 'com.aiden',
      'android/app/src/JuTestGp/google-services.json': 'com.aiden',
    }.entries) {
      final config = jsonDecode(File(entry.key).readAsStringSync()) as Map;
      final clients = config['client'] as List;
      final packages = clients.map((client) =>
          client['client_info']['android_client_info']['package_name']);
      expect(packages, contains(entry.value), reason: entry.key);
    }
  });

  test('Firebase iOS bundle metadata matches the Xcode app identity', () {
    final project =
        File('ios/MSX.xcodeproj/project.pbxproj').readAsStringSync();
    final bundleIds = RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = ([^;]+);')
        .allMatches(project)
        .map((match) => match.group(1)!)
        .where((value) => !value.endsWith('MSXTests'))
        .toSet();
    expect(bundleIds, {'com.dac.msx', 'com.msxfintech.msxex'});
    final plist = File('ios/MSX/GoogleService-Info.plist').readAsStringSync();
    final firebaseBundle =
        RegExp(r'<key>BUNDLE_ID</key>\s*<string>([^<]+)</string>')
            .firstMatch(plist)
            ?.group(1);
    expect(bundleIds, contains(firebaseBundle));
  });

  test('Passkeys association files authorize MSX and the independent test app',
      () {
    for (final domain in [
      'demo.msxzcun.click',
      'pre.msxzcun.click',
      'test.msxzcun.click',
    ]) {
      final associations = jsonDecode(
          File('docs/passkeys/$domain/.well-known/assetlinks.json')
              .readAsStringSync()) as List;
      final targets = associations.map((entry) => entry['target']);
      expect(targets.map((target) => target['package_name']),
          containsAll(['com.app.msx', 'com.aiden']));
      for (final target in targets) {
        expect(target['sha256_cert_fingerprints'], isNotEmpty);
      }
    }
  });

  test('signing uses the renamed keystore and external credential sources', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(File('android/keystore/msx.jks').existsSync(), isTrue);
    expect(File('android/keystore/mxcm.jks').existsSync(), isFalse);
    for (final field in ['storePassword', 'keyPassword']) {
      // 只检查是否有字面量，不在失败输出中泄露配置文本或凭据。
      expect(RegExp('$field\\s*=\\s*"[^"\\n]+"').hasMatch(gradle), isFalse);
    }
    final signingPolicy = File('android/gradle/msx-release-signing.gradle.kts')
        .readAsStringSync();
    expect(gradle, contains('gradle/msx-release-signing.gradle.kts'));
    expect(signingPolicy.contains('MSX_ANDROID_STORE_PASSWORD'), isTrue);
    expect(signingPolicy.contains('MSX_ANDROID_KEY_PASSWORD'), isTrue);
    for (final flavor in ['JuTest', 'JuTestGp']) {
      final start = gradle.indexOf('create("$flavor")');
      expect(start, greaterThanOrEqualTo(0));
      final next = gradle.indexOf('\n        create(', start + 1);
      final body = gradle.substring(start, next < 0 ? gradle.length : next);
      expect(body, contains('signingConfigs.getByName("debug")'));
    }
    for (final flavor in ['JuPro', 'JuProGp']) {
      final start = gradle.indexOf('create("$flavor")');
      expect(start, greaterThanOrEqualTo(0));
      final next = gradle.indexOf('\n        create(', start + 1);
      final body = gradle.substring(start, next < 0 ? gradle.length : next);
      expect(body, contains('signingConfigs.getByName("release")'));
    }
    expect(File('android/.gitignore').readAsLinesSync(),
        contains('key.properties'));
  });

  // 仅验证 flavor 曾漏掉更高优先级的 buildType 覆盖，导致 CI 测试包误读正式证书。
  test('release and internal build types defer signing to the selected flavor',
      () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final buildTypesStart = gradle.indexOf('    buildTypes {');
    final flavorsStart = gradle.indexOf('    productFlavors {', buildTypesStart);
    expect(buildTypesStart, greaterThanOrEqualTo(0));
    expect(flavorsStart, greaterThan(buildTypesStart));
    final buildTypes = gradle.substring(buildTypesStart, flavorsStart);
    final debugStart = buildTypes.indexOf('getByName("debug")');
    final internalStart = buildTypes.indexOf('create("internal")');
    expect(debugStart, greaterThan(0));
    expect(internalStart, greaterThan(debugStart));
    for (final body in [
      buildTypes.substring(0, debugStart),
      buildTypes.substring(internalStart),
    ]) {
      expect(body, contains('signingConfig = null'));
      expect(body, isNot(contains('signingConfigs.getByName("release")')));
    }
    expect(buildTypes.substring(debugStart, internalStart),
        contains('signingConfigs.getByName("debug")'));
  });
}
