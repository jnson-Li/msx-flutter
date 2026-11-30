import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('iOS installed Debug environment', () {
    late Directory temporary;
    late String executable;
    late Map debugBuildSettings;

    setUpAll(() async {
      temporary = await Directory.systemTemp.createTemp('msx-ios-environment-');
      addTearDown(() => temporary.delete(recursive: true));
      final projectResult = await Process.run('plutil', [
        '-convert',
        'json',
        '-o',
        '-',
        'ios/MSX.xcodeproj/project.pbxproj',
      ]);
      expect(projectResult.exitCode, 0, reason: '${projectResult.stderr}');
      final project = jsonDecode(projectResult.stdout as String) as Map;
      final objects = project['objects'] as Map;
      final target = objects.values.singleWhere((dynamic value) =>
          value['isa'] == 'PBXNativeTarget' && value['name'] == 'MSX') as Map;
      final configurationList =
          objects[target['buildConfigurationList']] as Map;
      final debug = (configurationList['buildConfigurations'] as List)
          .map((dynamic id) => objects[id] as Map)
          .singleWhere((value) => value['name'] == 'Debug');
      debugBuildSettings = debug['buildSettings'] as Map;
      final conditions =
          debugBuildSettings['SWIFT_ACTIVE_COMPILATION_CONDITIONS']
              ?.toString()
              .split(RegExp(r'\s+')) ??
          <String>[];

      // 使用主应用的实际编译条件和原生决策代码，重现缺少 Swift DEBUG 时忽略构建序号的问题。
      // 仅隔离配置与 UserDefaults，避免启动 Flutter、SDK 或访问真实账号数据。
      final delegate = await File('ios/MSX/AppDelegate.swift').readAsString();
      final decision = delegate
          .substring(delegate.indexOf('    static let identity: String'),
              delegate.indexOf('    static func register('))
          .replaceAll('UserDefaults.standard', 'defaults');
      final source = File('${temporary.path}/main.swift');
      await source.writeAsString('''
import Foundation
enum MSXEnvironmentBootstrap {
    static let config = try! JSONSerialization.jsonObject(with: Data(CommandLine.arguments[1].utf8)) as! [String: String]
    static let canSwitch = config["allowEnvironmentSwitch"] == "true"
    static let defaults = UserDefaults(suiteName: "msx-test-\\(UUID().uuidString)")!
$decision
}
let defaults = MSXEnvironmentBootstrap.defaults
defaults.set(CommandLine.arguments[2], forKey: "msx_dev_env_package")
defaults.set(CommandLine.arguments[3], forKey: "msx_dev_env")
print(MSXEnvironmentBootstrap.identity)
print(MSXEnvironmentBootstrap.environment)
defaults.removeObject(forKey: "msx_dev_env_package")
defaults.removeObject(forKey: "msx_dev_env")
''');
      executable = '${temporary.path}/environment';
      final compiled = await Process.run('swiftc', [
        '-module-cache-path',
        '${temporary.path}/module-cache',
        for (final condition in conditions)
          if (condition != r'$(inherited)') ...['-D', condition],
        source.path,
        '-o',
        executable,
      ]);
      expect(compiled.exitCode, 0, reason: '${compiled.stderr}');
    });

    test('Debug uses manual APNs signing on physical iOS devices', () async {
      expect(debugBuildSettings['CODE_SIGN_STYLE[sdk=iphoneos*]'], 'Manual');
      expect(
        debugBuildSettings['PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]'],
        matches(RegExp(r'^[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}$',
            caseSensitive: false)),
      );
      expect(debugBuildSettings['CODE_SIGN_STYLE'], 'Automatic');
      expect(debugBuildSettings['PROVISIONING_PROFILE_SPECIFIER'], isEmpty);
      const setting = 'MSX_DEBUG_ENTITLEMENTS_FILE';
      expect(debugBuildSettings['CODE_SIGN_ENTITLEMENTS'], '\$($setting)');
      final debugConfig = await File('ios/Flutter/Debug.xcconfig').readAsString();
      final debugEntitlementsPath = RegExp('^$setting = (.+)\$', multiLine: true)
          .firstMatch(debugConfig)!
          .group(1)!;

      Future<Map<String, dynamic>> readEntitlements(String path) async {
        final result = await Process.run('plutil', [
          '-convert',
          'json',
          '-o',
          '-',
          'ios/$path',
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        return jsonDecode(result.stdout as String) as Map<String, dynamic>;
      }

      final deviceEntitlementsPath =
          debugBuildSettings['CODE_SIGN_ENTITLEMENTS[sdk=iphoneos*]'] as String;
      final pushEntitlements = await readEntitlements(deviceEntitlementsPath);
      expect(pushEntitlements.remove('aps-environment'), 'development');
      final debugEntitlements = await readEntitlements(debugEntitlementsPath);
      expect(debugEntitlements, pushEntitlements);
    });

    Future<List<String>> launch({
      String sequence = '10002',
      String savedPackage = '',
      String savedEnvironment = 'pre',
      bool canSwitch = true,
    }) async {
      final result = await Process.run(executable, [
        jsonEncode({
          'buildEnvironment': 'test',
          'debugBuildIdentity': sequence,
          'allowEnvironmentSwitch': '$canSwitch',
        }),
        savedPackage,
        savedEnvironment,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      return (result.stdout as String).trim().split('\n');
    }

    test('new Debug install overrides saved pre with package test', () async {
      final previous = await launch(sequence: '10001');
      final current = await launch(savedPackage: previous.first);
      expect(current.first, isNot(previous.first));
      expect(current.last, 'test');
    });

    test('reopening the same Debug build restores the DevTool choice',
        () async {
      final installed = await launch();
      final reopened = await launch(savedPackage: installed.first);
      expect(reopened.last, 'pre');
    });

    test('invalid saved environment falls back to the package environment',
        () async {
      final installed = await launch();
      final reopened = await launch(
        savedPackage: installed.first,
        savedEnvironment: 'invalid',
      );
      expect(reopened.last, 'test');
    });

    test('packages that disallow switching ignore the saved choice', () async {
      final installed = await launch();
      final reopened = await launch(
        savedPackage: installed.first,
        canSwitch: false,
      );
      expect(reopened.last, 'test');
    });
  },
      skip: Platform.isMacOS
          ? false
          : 'Requires the iOS Swift toolchain on macOS');
}
