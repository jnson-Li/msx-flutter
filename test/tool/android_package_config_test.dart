import 'dart:io';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Huawei push is retired while Firebase and EngageLab FCM remain enabled',
      () {
    final app = File('android/app/build.gradle.kts').readAsStringSync();
    final root = File('android/build.gradle.kts').readAsStringSync();
    final dependencies = File('android/config.gradle').readAsStringSync();
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    expect(app, contains('id("com.google.gms.google-services")'));
    expect(app, contains('com.engagelab.plugin:google:'));
    // FCM 保持接入，版本由 Firebase BoM 管理，不要求独立版本号。
    expect(app,
        contains('implementation("com.google.firebase:firebase-messaging")'));
    expect(app, isNot(contains('com.google.firebase:firebase-messaging:')));
    expect(app, isNot(contains('com.huawei.agconnect')));
    expect(app, isNot(contains('com.engagelab.plugin:huawei:')));
    expect(root, isNot(contains('com.huawei.agconnect:agcp:')));
    expect(dependencies, isNot(contains('com.huawei.hms:push:')));
    expect(manifest,
        isNot(contains('com.huawei.appmarket.service.commondata.permission.GET_COMMON_DATA')));
  });

  // 正式渠道沿用老 RN 上线包身份；测试渠道保持独立，避免覆盖正式安装。
  test('all Android flavors resolve the requested application package', () {
    final config = File('android/config.gradle').readAsStringSync();
    final ids = {
      for (final key in ['applicationId', 'testAppId'])
        key: RegExp('$key\\s*:\\s*"([^"]+)"').firstMatch(config)?.group(1),
    };
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    for (final entry in {
      'MSXTest': 'testAppId',
      'MSXTestPlay': 'testAppId',
      'MSXPro': 'applicationId',
      'MSXProPlay': 'applicationId',
    }.entries) {
      final start = gradle.indexOf('create("${entry.key}")');
      expect(start, greaterThanOrEqualTo(0));
      final next = gradle.indexOf('\n        create(', start + 1);
      final body = gradle.substring(start, next < 0 ? gradle.length : next);
      expect(body,
          contains('applicationId = configs["${entry.value}"] as String'));
      expect(ids[entry.value],
          entry.value == 'testAppId' ? 'com.aiden' : 'com.msx.exapp');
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

  test('Google Play flavor explicitly removes the audited permissions', () {
    final manifest =
        File('android/app/src/MSXProPlay/AndroidManifest.xml').readAsStringSync();
    for (final permission in [
      'GET_ACCOUNTS',
      'READ_PROFILE',
      'READ_CONTACTS',
      'READ_PHONE_STATE',
      'CALL_PHONE',
      'READ_MEDIA_AUDIO',
      'SYSTEM_ALERT_WINDOW',
      'QUERY_ALL_PACKAGES',
      'REQUEST_INSTALL_PACKAGES',
      'MOUNT_UNMOUNT_FILESYSTEMS',
      'INTERACT_ACROSS_USERS',
      'INTERACT_ACROSS_USERS_FULL',
    ]) {
      expect(
        manifest,
        matches('<uses-permission\\s+android:name="android.permission.$permission"'
            '\\s+tools:node="remove"\\s*/>'),
        reason: permission,
      );
    }
    expect(
      manifest,
      matches(r'<uses-permission-sdk-23\s+android:name="android.permission.'
          r'REQUEST_INSTALL_PACKAGES"\s+tools:node="remove"\s*/>'),
    );
  });

  test('基础配置不再申请挂载文件系统和跨系统用户权限', () {
    final manifest =
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
    for (final permission in [
      'MOUNT_UNMOUNT_FILESYSTEMS',
      'INTERACT_ACROSS_USERS',
      'INTERACT_ACROSS_USERS_FULL',
    ]) {
      expect(manifest.contains('android.permission.$permission'), isFalse,
          reason: '普通安装不具备系统特权，不应申请 $permission');
    }
  });

  test('Android flavor 源集和启动参数统一为 MSX 前缀', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final launch = File('.vscode/launch.json').readAsStringSync();
    // flavor 名称必须与源集和调试入口一致，避免迁移后读取错误的服务配置。
    for (final suffix in ['Test', 'TestPlay', 'Pro', 'ProPlay']) {
      final flavor = 'MSX$suffix';
      expect(gradle.contains('create("$flavor")'), isTrue, reason: flavor);
      expect(Directory('android/app/src/$flavor').existsSync(), isTrue);
      expect(File('android/app/src/$flavor/google-services.json').existsSync(),
          isTrue);
      expect(Directory('android/app/src/Ju$suffix').existsSync(), isFalse);
    }
    expect(launch, contains('--flavor=MSXTest'));
    expect(RegExp(r'--flavor=Ju(?:Test|Pro)').hasMatch(launch), isFalse);
    // Play 改名后不能遗留旧源集，否则可能误加载旧渠道的服务配置。
    for (final flavor in ['MSXTestGp', 'MSXProGp']) {
      expect(gradle, isNot(contains('create("$flavor")')));
      expect(Directory('android/app/src/$flavor').existsSync(), isFalse);
    }
  });

  // Firebase Android 客户端与正式/测试包分别匹配；此处不代表已完成后台应用注册。
  test('Firebase Android clients match every flavor application identity', () {
    for (final entry in {
      'android/app/google-services.json': 'com.msx.exapp',
      'android/app/src/MSXPro/google-services.json': 'com.msx.exapp',
      'android/app/src/MSXProPlay/google-services.json': 'com.msx.exapp',
      'android/app/src/MSXTest/google-services.json': 'com.aiden',
      'android/app/src/MSXTestPlay/google-services.json': 'com.aiden',
    }.entries) {
      final config = jsonDecode(File(entry.key).readAsStringSync()) as Map;
      final clients = config['client'] as List;
      final packages = clients.map((client) =>
          client['client_info']['android_client_info']['package_name']);
      expect(packages, contains(entry.value), reason: entry.key);
      // 同一文件中的 Android OAuth 客户端必须使用同一包名，防止只改外层客户端。
      for (final client in clients) {
        final androidOauth = [
          ...(client['oauth_client'] as List? ?? const []),
          ...(client['services']?['appinvite_service']?['other_platform_oauth_client']
                  as List? ??
              const []),
        ].where((oauth) => oauth['android_info'] != null);
        for (final oauth in androidOauth) {
          expect(oauth['android_info']['package_name'], entry.value,
              reason: '${entry.key}: Android OAuth');
        }
      }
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

  // 关联文件迁移正式包身份，测试包、授权范围和现有证书集合必须保持不变。
  // 这里验证仓库配置，线上部署及 Play 实际分发证书仍需单独核对。
  test('Passkeys associations match the formal and test package identities', () {
    final entitlements = File('ios/MSX/MSX.entitlements').readAsStringSync();
    final associatedDomains = RegExp(r'<string>webcredentials:([^<]+)</string>')
        .allMatches(entitlements)
        .map((match) => match.group(1));
    expect(associatedDomains, unorderedEquals([
      'dev.msxzcun.click',
      'stg.msxzcun.click',
      'qa.msxzcun.click',
    ]));
    for (final domain in associatedDomains) {
      // 每个声明的 RP 域名都需要同时提供 iOS 和 Android 关联文件。
      final wellKnown = 'docs/passkeys/$domain/.well-known';
      final appleAssociation = jsonDecode(
          File('$wellKnown/apple-app-site-association').readAsStringSync());
      expect(appleAssociation['webcredentials']['apps'],
          ['36QCPL8SQX.com.dac.msx'], reason: '$domain: iOS app identity');
      final associations = jsonDecode(
          File('$wellKnown/assetlinks.json').readAsStringSync()) as List;
      final targets = associations.map((entry) => entry['target']);
      expect(targets.map((target) => target['package_name']),
          unorderedEquals(['com.msx.exapp', 'com.aiden']), reason: domain);
      for (final entry in associations) {
        expect(entry['relation'], unorderedEquals([
          'delegate_permission/common.handle_all_urls',
          'delegate_permission/common.get_login_creds',
        ]), reason: domain);
      }
      for (final target in targets) {
        expect(target['namespace'], 'android_app', reason: domain);
        expect(target['sha256_cert_fingerprints'], [
          '69:80:DA:EC:28:6C:5A:11:ED:1B:94:B1:DE:B7:59:E6:96:96:54:36:AF:A9:86:4D:09:D7:FB:BC:66:C7:DB:3C',
        ], reason: '$domain: certificate trust unchanged');
      }
    }
  });

  test('signing uses a private local keystore and external credential sources', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(File('android/keystore/msx.jks').existsSync(), isFalse);
    expect(File('android/keystore/mxcm.jks').existsSync(), isFalse);
    expect(File('android/keystore/jucoin.jks').existsSync(), isFalse);
    for (final field in ['storePassword', 'keyPassword']) {
      // 只检查是否有字面量，不在失败输出中泄露配置文本或凭据。
      expect(RegExp('$field\\s*=\\s*"[^"\\n]+"').hasMatch(gradle), isFalse);
    }
    final signingPolicy = File('android/gradle/msx-release-signing.gradle.kts')
        .readAsStringSync();
    expect(gradle, contains('gradle/msx-release-signing.gradle.kts'));
    expect(signingPolicy.contains('MSX_ANDROID_STORE_PASSWORD'), isTrue);
    expect(signingPolicy.contains('MSX_ANDROID_KEY_PASSWORD'), isTrue);
    expect(signingPolicy, contains('~/.config/msx-fastlane/android/msx.jks'));
    expect(File('android/key.properties.example').readAsStringSync(),
        contains('storeFile=~/.config/msx-fastlane/android/msx.jks'));
    expect(File('android/.gitignore').readAsLinesSync(), contains('**/*.jks'));
    for (final flavor in ['MSXTest', 'MSXTestPlay']) {
      final start = gradle.indexOf('create("$flavor")');
      expect(start, greaterThanOrEqualTo(0));
      final next = gradle.indexOf('\n        create(', start + 1);
      final body = gradle.substring(start, next < 0 ? gradle.length : next);
      expect(body, contains('signingConfigs.getByName("debug")'));
    }
    for (final flavor in ['MSXPro', 'MSXProPlay']) {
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
