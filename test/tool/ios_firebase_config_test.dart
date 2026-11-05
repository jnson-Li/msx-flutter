import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('scripts/copy_ios_firebase_config.rb').absolute.path;
  late Directory temporary;

  setUp(() {
    temporary = Directory.systemTemp.createTempSync('ios-firebase-config-');
  });
  tearDown(() => temporary.deleteSync(recursive: true));

  // 用隔离的 plist 和构建目录执行真实脚本，不初始化 SDK 或连接 Firebase 服务。
  File fixture(String relative, {String? bundle, String? project}) {
    final file = File('${temporary.path}/ios/$relative');
    file.parent.createSync(recursive: true);
    file.writeAsStringSync('''
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>BUNDLE_ID</key><string>${bundle ?? 'com.msxfintech.msxex'}</string>
<key>PROJECT_ID</key><string>${project ?? 'msxmsx'}</string>
<key>GOOGLE_APP_ID</key><string>1:123:ios:fixture</string>
<key>GCM_SENDER_ID</key><string>123</string>
<key>API_KEY</key><string>fixture-client-config</string>
</dict></plist>
''');
    return file;
  }

  Future<ProcessResult> copy({String bundle = 'com.msxfintech.msxex'}) {
    return Process.run('ruby', [
      script
    ], environment: {
      'SRCROOT': '${temporary.path}/ios',
      'PRODUCT_BUNDLE_IDENTIFIER': bundle,
      'TARGET_BUILD_DIR': '${temporary.path}/build',
      'UNLOCALIZED_RESOURCES_FOLDER_PATH': 'MSX.app',
    });
  }

  File getOutput() =>
      File('${temporary.path}/build/MSX.app/GoogleService-Info.plist');

  test('formal iOS Firebase config matches the Store app and Android project',
      () async {
    final result = await Process.run('plutil', [
      '-convert',
      'json',
      '-o',
      '-',
      'ios/MSX/Firebase/Store/GoogleService-Info.plist',
    ]);
    expect(result.exitCode, 0, reason: 'Store Firebase plist must be readable');
    final config = jsonDecode(result.stdout as String) as Map;
    expect(config['BUNDLE_ID'], 'com.msxfintech.msxex');
    final android = jsonDecode(
        File('android/app/src/MSXProPlay/google-services.json')
            .readAsStringSync());
    expect(config['PROJECT_ID'], android['project_info']['project_id']);
    for (final key in ['GOOGLE_APP_ID', 'GCM_SENDER_ID', 'API_KEY']) {
      // 仅断言字段存在，失败时不把客户端配置值写入测试日志。
      expect(
          config[key] is String && (config[key] as String).isNotEmpty, isTrue,
          reason: 'missing $key');
    }
  });

  test('Store bundle copies only its Firebase configuration', () async {
    final store = fixture('MSX/Firebase/Store/GoogleService-Info.plist');
    fixture('MSX/GoogleService-Info.plist',
        bundle: 'com.dac.msx', project: 'coinvex2026');
    final result = await copy();
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(getOutput().readAsStringSync() == store.readAsStringSync(), isTrue);
  });

  test('internal bundle keeps its configuration and replaces stale Store data',
      () async {
    fixture('MSX/Firebase/Store/GoogleService-Info.plist');
    final internal = fixture('MSX/GoogleService-Info.plist',
        bundle: 'com.dac.msx', project: 'coinvex2026');
    expect((await copy()).exitCode, 0);
    final result = await copy(bundle: 'com.dac.msx');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(
        getOutput().readAsStringSync() == internal.readAsStringSync(), isTrue);
  });

  test('a missing Store file never falls back to the internal config',
      () async {
    fixture('MSX/GoogleService-Info.plist',
        bundle: 'com.dac.msx', project: 'coinvex2026');
    final result = await copy();
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('Missing Firebase configuration'));
    expect(getOutput().existsSync(), isFalse);
  });

  test('bundle mismatch fails without changing an existing build resource',
      () async {
    final file = fixture('MSX/Firebase/Store/GoogleService-Info.plist');
    expect((await copy()).exitCode, 0);
    final before = getOutput().readAsStringSync();
    file.writeAsStringSync(file
        .readAsStringSync()
        .replaceAll('com.msxfintech.msxex', 'com.dac.msx'));
    final result = await copy();
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('BUNDLE_ID does not match'));
    expect(getOutput().readAsStringSync() == before, isTrue);
  });

  for (final malformed in [false, true]) {
    test('invalid plist fails with safe diagnostics, malformed=$malformed',
        () async {
      final file = fixture('MSX/Firebase/Store/GoogleService-Info.plist');
      file.writeAsStringSync(malformed
          ? '<plist><dict>fixture-sensitive-content'
          : file
              .readAsStringSync()
              .replaceFirst('<key>API_KEY</key>', '<key>UNUSED_FIELD</key>'));
      final result = await copy();
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('Invalid Firebase configuration'));
      expect(
          '${result.stdout}${result.stderr}'
              .contains('fixture-sensitive-content'),
          isFalse);
      expect(
          '${result.stdout}${result.stderr}'.contains('fixture-client-config'),
          isFalse);
      expect(getOutput().existsSync(), isFalse);
    });
  }

  test('unknown bundle is rejected instead of choosing a default project',
      () async {
    fixture('MSX/Firebase/Store/GoogleService-Info.plist');
    final result = await copy(bundle: 'com.example.unknown');
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('Unsupported iOS bundle'));
    expect(getOutput().existsSync(), isFalse);
  });

  test('Xcode copies the selected config once before Flutter embeds resources',
      () async {
    final result = await Process.run('plutil', [
      '-convert',
      'json',
      '-o',
      '-',
      'ios/MSX.xcodeproj/project.pbxproj',
    ]);
    expect(result.exitCode, 0);
    final project = jsonDecode(result.stdout as String) as Map;
    final objects = project['objects'] as Map;
    final target = objects.values.singleWhere((dynamic object) =>
        object['isa'] == 'PBXNativeTarget' && object['name'] == 'MSX') as Map;
    final phases = (target['buildPhases'] as List)
        .map((id) => objects[id] as Map)
        .toList();
    final firebase = phases
        .singleWhere((phase) => phase['name'] == 'Copy Firebase Configuration');
    expect(firebase['alwaysOutOfDate'], '1');
    expect(firebase['outputPaths'], [
      r'$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/GoogleService-Info.plist',
    ]);
    final resources =
        phases.singleWhere((phase) => phase['isa'] == 'PBXResourcesBuildPhase');
    final copiedNames = (resources['files'] as List)
        .map((id) => objects[objects[id]['fileRef']]['path']);
    expect(copiedNames, isNot(contains('GoogleService-Info.plist')));
    expect(phases.indexOf(firebase), greaterThan(phases.indexOf(resources)));
    final thin = phases.singleWhere((phase) =>
        phase['shellScript']?.toString().contains('embed_and_thin') == true);
    expect(phases.indexOf(firebase), lessThan(phases.indexOf(thin)));
  });
}
