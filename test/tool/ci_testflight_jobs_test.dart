import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;

  test('ordinary TestFlight jobs are removed and test template is hidden', () {
    expect(ci.containsKey('ios_test_adhoc_testflight'), isFalse);
    expect(ci.containsKey('ios_pre_adhoc_testflight'), isFalse);
    expect(ci.containsKey('.ios_store_testflight_base'), isTrue);
    expect(ci['ios_test_store_testflight_public']['extends'],
        '.ios_store_testflight_base');
  });

  test('distribution tasks appear in the requested independent stage order', () {
    const expected = [
      'ios_test_adhoc_fir',
      'android_test_fir',
      'ios_test_store_testflight_public',
      'ios_pre_adhoc_fir',
      'android_pre_fir',
      'ios_pre_store_testflight_public',
    ];
    final stages = (ci['stages'] as YamlList).cast<String>();
    // GitLab 的 stage 下拉列表按声明顺序反向呈现，因此配置顺序应与预期相反。
    final actual = stages.reversed
        .where((stage) =>
            expected.any((jobName) => ci[jobName]['stage'] == stage))
        .map((stage) =>
            expected.singleWhere((jobName) => ci[jobName]['stage'] == stage))
        .toList();

    expect(actual, expected);
    for (final jobName in expected) {
      expect(
        ci[jobName]['needs'],
        isEmpty,
        reason: '$jobName starts independently',
      );
    }
  });

  // 截获真正传入 Fastlane 的参数，验证 public 开关、外部分组和环境，无实际打包或上传。
  for (final env in ['test', 'pre']) {
    test('$env public job passes external distribution options', () async {
      final job = ci['ios_${env}_store_testflight_public'] as YamlMap;
      final variables = job['variables'] as YamlMap;
      expect(variables['PUBLIC_TESTFLIGHT'], 'true');
      expect(variables['TESTFLIGHT_EXTERNAL_GROUP'], '外部测试分组');
      final steps = env == 'test'
          ? ci['.ios_store_testflight_base']['script'] as YamlList
          : job['script'] as YamlList;
      final command = steps.whereType<String>().singleWhere(
            (s) => s.contains('bundle exec fastlane ios '),
          );
      final result = await Process.run(
        'bash',
        [
          '-c',
          'bash() { printf "%s\\n" "\$@"; };\n$command',
        ],
        environment: {
          for (final entry in variables.entries)
            '${entry.key}': '${entry.value}',
        },
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final args = const LineSplitter().convert(result.stdout.toString());
      expect(args, contains('public_testflight:true'));
      expect(args, contains('testflight_group:外部测试分组'));
      expect(args, contains('netenv:$env'));
    });
  }

  // 执行任务中的真实 shell 参数展开，确保测试和预发说明都带对应环境标识。
  for (final env in ['test', 'pre']) {
    for (final notes in ['', 'Fixed an order issue and improved usability.']) {
      test('$env changelog keeps environment marker with notes "$notes"',
          () async {
        final job = ci['ios_${env}_store_testflight_public'] as YamlMap;
        final script = env == 'test'
            ? ci['.ios_store_testflight_base']['script'] as YamlList
            : job['script'] as YamlList;
        final command = script.whereType<String>().singleWhere(
              (s) => s.contains('bundle exec fastlane ios '),
            );
        final result = await Process.run(
          'bash',
          ['-c', 'bash() { printf "%s\\n" "\$@"; };\n$command'],
          environment: {'TESTFLIGHT_CHANGELOG': notes},
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final args = const LineSplitter().convert(result.stdout.toString());
        final expectedNotes = notes.isEmpty
            ? 'Improved usability and stability.'
            : notes;
        final environmentPrefix = env == 'pre' ? '[Pre-release] ' : '[Test] ';
        expect(args, contains('changelog:$environmentPrefix$expectedNotes'));
      });
    }
  }

}
