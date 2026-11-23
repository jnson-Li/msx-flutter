import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script =
      File('scripts/upload_ios_crashlytics_symbols.sh').absolute.path;
  late Directory temporary;
  late Map<String, String> environment;

  // 真实执行上传入口，但用本地工具记录参数，默认测试不连接 Firebase。
  setUp(() {
    temporary = Directory.systemTemp.createTempSync('msx symbols ');
    environment = {
      'CONFIGURATION': 'Release-Store',
      'PLATFORM_NAME': 'iphoneos',
      'SKIP_CRASHLYTICS': 'false',
      'DART_OBFUSCATION': 'false',
      'PODS_ROOT': '${temporary.path}/Pods',
      'TARGET_BUILD_DIR': '${temporary.path}/build',
      'UNLOCALIZED_RESOURCES_FOLDER_PATH': 'MSX.app',
      'DWARF_DSYM_FOLDER_PATH': '${temporary.path}/symbols',
      'DWARF_DSYM_FILE_NAME': 'MSX.app.dSYM',
      'CAPTURE': '${temporary.path}/arguments',
    };
    Directory('${temporary.path}/symbols/MSX.app.dSYM')
        .createSync(recursive: true);
    final config =
        File('${temporary.path}/build/MSX.app/GoogleService-Info.plist');
    config.parent.createSync(recursive: true);
    config.writeAsStringSync('fixture-config');
    final runner = File('${temporary.path}/Pods/FirebaseCrashlytics/run');
    runner.parent.createSync(recursive: true);
    runner.writeAsStringSync('''#!/bin/sh
printf '%s\\n' "\$@" > "\$CAPTURE"
exit "\${MOCK_EXIT:-0}"
''');
    expect(Process.runSync('chmod', ['+x', runner.path]).exitCode, 0);
  });
  tearDown(() => temporary.deleteSync(recursive: true));

  Future<ProcessResult> upload() =>
      Process.run('sh', [script], environment: environment);

  for (final configuration in ['Release-Store']) {
    test(
        '$configuration uses the final MSX App configuration with spaced paths',
        () async {
      environment['CONFIGURATION'] = configuration;
      final result = await upload();
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(File(environment['CAPTURE']!).readAsLinesSync(), [
        '-gsp',
        '${temporary.path}/build/MSX.app/GoogleService-Info.plist',
      ]);
    });
  }

  // 仅允许精确匹配商店 Release 配置；普通发布、未知及缺失配置均不得上传。
  for (final configuration in [
    'Debug',
    'Profile',
    'Release',
    'Store-Release',
    ''
  ]) {
    test('$configuration skips upload even when all artifacts exist', () async {
      environment['CONFIGURATION'] = configuration;
      expect((await upload()).exitCode, 0);
      expect(File(environment['CAPTURE']!).existsSync(), isFalse);
    });
  }

  for (final entry in {
    'CONFIGURATION': 'Debug',
    'PLATFORM_NAME': 'iphonesimulator',
    'SKIP_CRASHLYTICS': 'true'
  }.entries) {
    test('${entry.key}=${entry.value} skips upload even without artifacts',
        () async {
      environment[entry.key] = entry.value;
      Directory('${temporary.path}/build').deleteSync(recursive: true);
      expect((await upload()).exitCode, 0);
      expect(File(environment['CAPTURE']!).existsSync(), isFalse);
    });
  }

  test('missing platform does not upload', () async {
    environment['PLATFORM_NAME'] = '';
    expect((await upload()).exitCode, 0);
    expect(File(environment['CAPTURE']!).existsSync(), isFalse);
  });

  for (final missing in ['configuration', 'symbols', 'tool']) {
    test('missing $missing fails without invoking the uploader', () async {
      final path = {
        'configuration':
            '${temporary.path}/build/MSX.app/GoogleService-Info.plist',
        'symbols': '${temporary.path}/symbols/MSX.app.dSYM',
        'tool': '${temporary.path}/Pods/FirebaseCrashlytics/run',
      }[missing]!;
      if (missing == 'symbols') {
        Directory(path).deleteSync(recursive: true);
      } else {
        File(path).deleteSync();
      }
      final result = await upload();
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('error: Crashlytics'));
      expect(File(environment['CAPTURE']!).existsSync(), isFalse);
    });
  }

  test('uploader validation failure propagates to the build', () async {
    environment['MOCK_EXIT'] = '23';
    expect((await upload()).exitCode, 23);
  });

  // 混淆构建真实执行两个上传入口，替身仅记录参数并模拟失败，不连接 Firebase。
  for (final scenario in [
    'success',
    'missing symbols',
    'empty symbols',
    'missing uploader',
    'validation failure',
    'upload failure',
    'native failure'
  ]) {
    test('obfuscated Flutter dSYM $scenario', () async {
      environment['DART_OBFUSCATION'] = 'true';
      final dwarf = File(
          '${temporary.path}/symbols/App.framework.dSYM/Contents/Resources/DWARF/App');
      dwarf.parent.createSync(recursive: true);
      dwarf.writeAsStringSync(scenario == 'empty symbols' ? '' : 'fixture');
      if (scenario == 'missing symbols') dwarf.deleteSync();
      final uploader =
          File('${temporary.path}/Pods/FirebaseCrashlytics/upload-symbols');
      uploader.writeAsStringSync(r'''#!/bin/sh
printf '%s\n' "$@" >> "$CAPTURE.flutter"
case " $* " in
  *" --validate "*) exit "${FLUTTER_VALIDATE_EXIT:-0}" ;;
  *) exit "${FLUTTER_UPLOAD_EXIT:-0}" ;;
esac
''');
      expect(Process.runSync('chmod', ['+x', uploader.path]).exitCode, 0);
      if (scenario == 'missing uploader') uploader.deleteSync();
      if (scenario == 'validation failure') {
        environment['FLUTTER_VALIDATE_EXIT'] = '21';
      }
      if (scenario == 'upload failure') {
        environment['FLUTTER_UPLOAD_EXIT'] = '22';
      }
      if (scenario == 'native failure') environment['MOCK_EXIT'] = '23';
      final result = await upload();
      if (scenario != 'success') {
        expect(
            result.exitCode,
            {
                  'validation failure': 21,
                  'upload failure': 22,
                  'native failure': 23,
                }[scenario] ??
                1);
        if (scenario.startsWith('missing') ||
            scenario == 'empty symbols' ||
            scenario == 'validation failure') {
          expect(File(environment['CAPTURE']!).existsSync(), isFalse);
        }
        return;
      }
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final config = '${temporary.path}/build/MSX.app/GoogleService-Info.plist';
      final symbols = '${temporary.path}/symbols/App.framework.dSYM';
      expect(File('${environment['CAPTURE']}.flutter').readAsLinesSync(), [
        '--build-phase',
        '--validate',
        '-gsp',
        config,
        '--',
        symbols,
        '--build-phase',
        '-gsp',
        config,
        '--',
        symbols,
      ]);
      expect(File(environment['CAPTURE']!).readAsLinesSync(), ['-gsp', config]);
    });
  }

  test(
      'MSX has one active upload phase after resource and framework processing',
      () async {
    final result = await Process.run('ruby', [
      '-e',
      r'''
require 'xcodeproj'
require 'json'
project = Xcodeproj::Project.open('ios/MSX.xcodeproj')
target = project.targets.find { |item| item.name == 'MSX' }
phases = target.build_phases
uploads = phases.select { |phase| phase.respond_to?(:shell_script) && phase.shell_script.include?('upload_ios_crashlytics_symbols.sh') }
puts JSON.generate({count: uploads.length, last: uploads.first == phases.last, inputs: uploads.first&.input_paths})
'''
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final state = jsonDecode(result.stdout as String) as Map;
    expect(state['count'], 1);
    expect(state['last'], isTrue);
    expect(
        state['inputs'],
        contains(
            r'$(TARGET_BUILD_DIR)/$(UNLOCALIZED_RESOURCES_FOLDER_PATH)/GoogleService-Info.plist'));
    expect(
        state['inputs'],
        contains(
            r'${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Info.plist'));
    expect(
        state['inputs'], contains(r'$(TARGET_BUILD_DIR)/$(EXECUTABLE_PATH)'));
  });

  test('Crashlytics uses the hosted plugin with the declared locked version',
      () async {
    final result = await Process.run('ruby', [
      '-e',
      r'''
require 'yaml'
require 'json'
package = YAML.load_file('pubspec.lock').fetch('packages').fetch('firebase_crashlytics')
declared = YAML.load_file('pubspec.yaml').fetch('dependencies').fetch('firebase_crashlytics')
puts JSON.generate({source: package.fetch('source'), version: package.fetch('version'), declared: declared})
'''
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final package = jsonDecode(result.stdout as String) as Map;
    expect(package['source'], 'hosted');
    // 与项目精确声明保持一致，避免 SDK 升级后旧版本常量造成误报。
    expect(package['declared'], isA<String>());
    expect(package['version'], package['declared']);
  });
}
