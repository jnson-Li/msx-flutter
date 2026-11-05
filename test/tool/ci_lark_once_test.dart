import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  Map<dynamic, dynamic> resolve(String job) {
    final value = ci[job] as YamlMap;
    return {
      if (value['extends'] != null) ...resolve(value['extends'] as String),
      ...value,
    };
  }

  List<String> expand(List<dynamic> steps) => steps.expand<String>((step) {
        if (step is YamlList) {
          return expand(ci[step[0]][step[1]] as YamlList);
        }
        return [step as String];
      }).toList();

  // 执行实际 CI 上传/通知片段，隔离外部命令；Store 始终不通知，其它任务成功后仅通知一次。
  for (final name in ci.keys.whereType<String>().where(
        (name) => name.startsWith('ios_') || name.startsWith('android_'),
      )) {
    for (final failure in [false, true]) {
      test('$name ${failure ? 'failure' : 'success'} notification count',
          () async {
        final job = resolve(name);
        final isStore = name == 'ios_store_testflight';
        final steps = expand(job['script'] as YamlList);
        if (isStore) {
          for (final phase in ['before_script', 'script', 'after_script']) {
            final phaseSteps = expand(job[phase] as YamlList? ?? []);
            expect(phaseSteps.where((step) => step.contains('notify_lark_card.sh')),
                isEmpty, reason: 'Store $phase must not send Lark notifications');
          }
        }
        final selected = steps.where((step) =>
            step.contains('bundle exec fastlane') ||
            step.contains('bash scripts/upload_fir.sh') ||
            step.contains('bash scripts/notify_lark_card.sh'));
        final temp = Directory.systemTemp.createTempSync('ci-notify-');
        addTearDown(() => temp.deleteSync(recursive: true));
        for (final artifact in [
          'build/ios/ipa/mock.ipa',
          'build/app/outputs/apk/MSXTest/internal/mock-arm64-v8a.apk',
          'build/app/outputs/flutter-apk/mock-arm64-v8a-msxtest-release.apk',
        ]) {
          final file = File('${temp.path}/$artifact');
          file.parent.createSync(recursive: true);
          file.writeAsStringSync('');
        }
        final result = await Process.run(
          'bash',
          [
            '-e',
            '-c',
            '''
# 拦截外部动作，只记录通知顺序和次数。
bash() {
  case "\$1" in
    scripts/run_ci_logged.sh) ${failure && !steps.any((step) => step.contains('bash scripts/upload_fir.sh')) ? 'return 7' : 'echo build >> events'} ;;
    scripts/upload_fir.sh) ${failure ? 'return 7' : 'echo upload >> events'} ;;
    scripts/notify_lark_card.sh) echo notify >> events ;;
    *) return 99 ;;
  esac
}
${selected.join('\n')}
''',
          ],
          workingDirectory: temp.path,
          environment: {
            'MSX_DEFER_LARK': 'false',
            'PUBLIC_TESTFLIGHT': 'false',
            for (final entry in (job['variables'] as Map? ?? {}).entries)
              '${entry.key}': '${entry.value}',
          },
        );
        final events = File('${temp.path}/events');
        final lines =
            events.existsSync() ? events.readAsLinesSync() : <String>[];
        expect(result.exitCode, failure ? 7 : 0, reason: '${result.stderr}');
        expect(lines.where((line) => line == 'notify').length,
            failure || isStore ? 0 : 1);
        if (!failure) expect(lines.last, isStore ? 'build' : 'notify');
      });
    }
  }
  // 本地快捷命令仅在编译成功后通知，通知失败不掩盖编译结果。
  for (final buildFails in [false, true]) {
    test('local buildIos notification, buildFails=$buildFails', () async {
      final spec = loadYaml(File('pubspec.yaml').readAsStringSync()) as YamlMap;
      // 快捷命令会真实分配序号并写工程构建号，必须在临时项目内执行，避免污染工作区。
      final temp = Directory.systemTemp.createTempSync('local-notify-');
      addTearDown(() => temp.deleteSync(recursive: true));
      Directory('${temp.path}/scripts').createSync();
      Directory('${temp.path}/ios/MSX.xcodeproj').createSync(recursive: true);
      for (final script in ['next_local_build_sequence.rb', 'set_xcode_build_number.rb']) {
        File('scripts/$script').copySync('${temp.path}/scripts/$script');
      }
      File('${temp.path}/ios/MSX.xcodeproj/project.pbxproj')
          .writeAsStringSync('CURRENT_PROJECT_VERSION = 100;\n');
      final result = await Process.run('bash', [
        '-c',
        'fvm() { return ${buildFails ? 7 : 0}; }; '
            'bash() { echo notification; return 1; }; '
            '${spec['scripts']['buildIos']}',
      ], workingDirectory: temp.path);
      expect(result.exitCode, buildFails ? 7 : 0);
      expect(result.stdout.toString().trim(), buildFails ? '' : 'notification');
    });
  }
}
