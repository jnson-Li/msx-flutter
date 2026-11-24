import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 检查主应用的各构建配置与最终 plist 值，不初始化 SDK 或发送统计请求。
  test('iOS Performance SDK 已通过 Flutter 和 CocoaPods 集成', () {
    expect(File('pubspec.yaml').readAsStringSync(),
        contains('firebase_performance:'));
    expect(File('ios/Podfile.lock').readAsStringSync(),
        contains('FirebasePerformance (12.19.0)'));
  });

  test('iOS 仅在 FirebasePerformance Debug 构建中拦截启动 Trace', () {
    final podfile = File('ios/Podfile').readAsStringSync();
    expect(
      podfile,
      matches(RegExp(
        r"if target\.name == 'FirebasePerformance' && config\.name == 'Debug'\s+"
        r"config\.build_settings\['GCC_PREPROCESSOR_DEFINITIONS'\] << "
        r"'MSX_DISABLE_FIREBASE_APP_START_TRACE=1'",
      )),
    );
    expect(
      podfile,
      matches(RegExp(
        r'- \(BOOL\)isAppStartEnabled \{\s*'
        r'#if MSX_DISABLE_FIREBASE_APP_START_TRACE\s*return NO;\s*'
        r'#else\s*return \[self\.configurations prewarmDetectionMode\] '
        r'!= PrewarmDetectionModeKeepNone;\s*#endif\s*\}',
      )),
    );
    expect(podfile, contains('patch_firebase_app_start_trace(installer.sandbox)'));
  });

  // 只解析受版本控制的 OpenStep 文本：关键策略断言不依赖 macOS 工具或 SDK。
  final project = File('ios/MSX.xcodeproj/project.pbxproj').readAsStringSync();
  final objects = {
    for (final match in RegExp(
      r'^\t\t([A-F0-9]+) /\* [^\n]+ \*/ = \{\n(.*?)^\t\t\};',
      multiLine: true,
      dotAll: true,
    ).allMatches(project))
      match.group(1)!: match.group(2)!,
  };
  final target = objects.values.singleWhere((body) =>
      body.contains('isa = PBXNativeTarget;') &&
      RegExp(r'^\t\t\tname = MSX;', multiLine: true).hasMatch(body));
  final listId = RegExp(r'buildConfigurationList = ([A-F0-9]+)')
      .firstMatch(target)!
      .group(1)!;
  final configurations = <String, String>{
    for (final match
        in RegExp(r'([A-F0-9]+) /\* [^\n]+ \*/').allMatches(objects[listId]!))
      RegExp(r'^\t\t\tname = "?([^";]+)"?;', multiLine: true)
          .firstMatch(objects[match.group(1)]!)!
          .group(1)!: objects[match.group(1)]!,
  };

  group('iOS Performance 跨平台构建采集策略', () {
    test('主应用四种配置均有明确策略', () {
      expect(configurations.keys,
          unorderedEquals(['Debug', 'Profile', 'Release', 'Release-Store']));
    });
    for (final name in ['Debug', 'Profile', 'Release', 'Release-Store']) {
      test('$name Debug 与 Release 允许采集、Profile 停用', () {
        final body = configurations[name]!;
        final release = name == 'Release' || name == 'Release-Store';
        expect(
            RegExp(r'FLUTTER_BUILD_MODE = ([^;]+);').firstMatch(body)?.group(1),
            release ? 'release' : name.toLowerCase());
        expect(
            RegExp(r'MSX_FIREBASE_PERFORMANCE_DEACTIVATED = ([^;]+);')
                .firstMatch(body)
                ?.group(1),
            name == 'Profile' ? 'YES' : 'NO');
        expect(RegExp(r'MSX_FIREBASE_CRASHLYTICS_COLLECTION_ENABLED = ([^;]+);')
            .firstMatch(body)?.group(1), name == 'Debug' ? 'NO' : 'YES');
        final plistPath =
            RegExp(r'INFOPLIST_FILE = ([^;]+);').firstMatch(body)!.group(1)!;
        final plist = File('ios/$plistPath').readAsStringSync();
        expect(RegExp(r'<key>FirebaseCrashlyticsCollectionEnabled</key>\s*'
            r'<string>\$\(MSX_FIREBASE_CRASHLYTICS_COLLECTION_ENABLED\)</string>')
            .hasMatch(plist), isTrue);
        expect(
            RegExp(
              r'<key>firebase_performance_collection_deactivated</key>\s*'
              r'<string>\$\(MSX_FIREBASE_PERFORMANCE_DEACTIVATED\)</string>',
            ).hasMatch(plist),
            isTrue);
        expect(
            RegExp(
              r'<key>firebase_performance_collection_enabled</key>\s*<true\s*/>',
            ).hasMatch(plist),
            isTrue);
      });
    }
  });

  group('iOS Performance 原生配置读取（可选）', () {
    late Directory temporary;
    late String executable;

    setUpAll(() async {
      temporary = await Directory.systemTemp.createTemp('ios-performance-');
      addTearDown(() => temporary.delete(recursive: true));
      // SDK 用 Objective-C boolValue 读取 plist 配置；用 Foundation
      // 验证构建设置展开后的字符串与布尔值可被原生读取，而非仅断言源码文本。
      final source = File('${temporary.path}/main.swift');
      await source.writeAsString(r'''
import Foundation
let data = try Data(contentsOf: URL(fileURLWithPath: CommandLine.arguments[1]))
let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as! NSDictionary
let deactivated = (plist["firebase_performance_collection_deactivated"] as? NSString)?.boolValue ?? false
let enabled = (plist["firebase_performance_collection_enabled"] as? NSNumber)?.boolValue ?? true
let crashEnabled = (plist["FirebaseCrashlyticsCollectionEnabled"] as? NSString)?.boolValue ?? true
let performance = deactivated ? "disabled" : (enabled ? "enabled" : "disabled")
print("\(performance):\(crashEnabled ? "crash-enabled" : "crash-disabled")")
''');
      executable = '${temporary.path}/performance-config';
      final compiled = await Process.run('swiftc', [
        '-module-cache-path',
        '${temporary.path}/module-cache',
        source.path,
        '-o',
        executable,
      ]);
      expect(compiled.exitCode, 0, reason: '${compiled.stderr}');
    });

    for (final name in ['Debug', 'Profile', 'Release', 'Release-Store']) {
      test('$name Debug 与 Release 允许采集、Profile 停用', () async {
        final body = configurations[name]!;
        final flag = RegExp(r'MSX_FIREBASE_PERFORMANCE_DEACTIVATED = ([^;]+);')
            .firstMatch(body)!
            .group(1)!;
        final plistPath =
            RegExp(r'INFOPLIST_FILE = ([^;]+);').firstMatch(body)!.group(1)!;
        final source = File('ios/$plistPath').readAsStringSync();
        final expanded = File('${temporary.path}/$name.plist');
        expanded.writeAsStringSync(source.replaceAll(
            r'$(MSX_FIREBASE_PERFORMANCE_DEACTIVATED)', flag)
            .replaceAll(r'$(MSX_FIREBASE_CRASHLYTICS_COLLECTION_ENABLED)',
              RegExp(r'MSX_FIREBASE_CRASHLYTICS_COLLECTION_ENABLED = ([^;]+);')
                .firstMatch(body)!.group(1)!));
        final result = await Process.run(executable, [expanded.path]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final performance = name == 'Profile' ? 'disabled' : 'enabled';
        final crashlytics = name == 'Debug' ? 'crash-disabled' : 'crash-enabled';
        expect((result.stdout as String).trim(), '$performance:$crashlytics');
      });
    }
  },
      skip: Platform.isMacOS &&
              Platform.environment['RUN_IOS_NATIVE_PERFORMANCE_TESTS'] == '1'
          ? false
          : '可选原生验证：macOS 使用 RUN_IOS_NATIVE_PERFORMANCE_TESTS=1 显式运行');
}
