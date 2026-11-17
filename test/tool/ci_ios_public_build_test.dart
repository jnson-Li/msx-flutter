import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  const captureCommand = r'bash() { printf "%s\n" "$@"; };';

  test('public TestFlight job inherits Store signing and upload steps', () {
    final job = ci['ios_test_store_testflight_public'] as YamlMap;
    final script = job['script'] as YamlList;
    final reference = script.first as YamlList;
    expect(reference, ['.ios_store_testflight_base', 'script']);
    final base = ci['.ios_store_testflight_base'] as YamlMap;
    final commands = (base['script'] as YamlList).cast<String>().join('\n');
    expect(commands, contains('IOS_TESTFLIGHT_PROFILE_BASE64'));
    expect(commands, contains('testflight-profile.plist'));
    expect(commands, isNot(contains('appstore-profile.plist')));
    expect(commands, contains('ExportOptionsTestFlight.plist'));
    expect(commands, contains('fastlane ios netenv:test'));
    expect(commands, contains('upload_testflight:true'));
    expect(commands, contains(r'public_testflight:"${PUBLIC_TESTFLIGHT:-false}"'));
    expect(commands, isNot(contains('FIR_API_TOKEN')));
    expect(commands, isNot(contains('scripts/upload_fir.sh')));
    expect(script.last, contains('scripts/notify_lark_card.sh'));
  });

  // 集中执行 test/pre 两种环境的真实命令展开：默认值、公开任务变量与显式覆盖。
  // 仅截获参数，不执行签名、构建、上传或通知；上方保留签名与模板继承检查。
  for (final env in ['test', 'pre']) {
    final job = ci['ios_${env}_store_testflight_public'] as YamlMap;
    final variables = job['variables'] as YamlMap;
    final commands = (env == 'test'
            ? ci['.ios_store_testflight_base']['script']
            : job['script']) as YamlList;
    final command = commands.whereType<String>().singleWhere(
          (step) => step.contains('bundle exec fastlane ios '),
        );
    for (final scenario in ['defaults', 'jobVariables', 'override']) {
      test('$env TestFlight 参数：$scenario', () async {
        expect(variables['PUBLIC_TESTFLIGHT'], 'true');
        expect(variables['TESTFLIGHT_EXTERNAL_GROUP'], '外部测试分组');
        const customNotes = 'Fixed an order issue and improved usability.';
        const customGroup = '自定义 外部组';
        final environment = <String, String>{
          if (scenario == 'jobVariables')
            for (final entry in variables.entries)
              '${entry.key}': '${entry.value}',
          if (scenario == 'override') ...{
            'PUBLIC_TESTFLIGHT': 'false',
            'TESTFLIGHT_EXTERNAL_GROUP': customGroup,
            'TESTFLIGHT_CHANGELOG': customNotes,
          },
        };
        final result = await Process.run(
          'bash',
          ['-c', '$captureCommand\n$command'],
          environment: environment,
          includeParentEnvironment: false,
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final args = const LineSplitter().convert(result.stdout.toString());
        final isPublic = scenario == 'jobVariables' ||
            (scenario == 'defaults' && env == 'pre');
        final group = scenario == 'override'
            ? customGroup
            : (scenario == 'jobVariables' ? '外部测试分组' : '');
        final notes = scenario == 'override'
            ? customNotes
            : 'Improved usability and stability.';
        final prefix = env == 'pre' ? '[Pre-release]' : '[Test]';
        expect(args, contains('upload_testflight:true'));
        expect(args, contains('public_testflight:$isPublic'));
        expect(args, contains('testflight_group:$group'));
        expect(args, contains('netenv:$env'));
        expect(args, contains('changelog:$prefix $notes'));
      });
    }
  }
}
