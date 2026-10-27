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

  test('public Store job passes external TestFlight options to Fastlane',
      () async {
    final base = ci['.ios_store_testflight_base'] as YamlMap;
    final commands = (base['script'] as YamlList).cast<String>();
    final command = commands.singleWhere(
      (step) => step.contains('bundle exec fastlane ios netenv:test'),
    );
    final result = await Process.run(
      'bash',
      ['-c', '$captureCommand\n$command'],
      environment: {
        'PUBLIC_TESTFLIGHT': 'true',
        'TESTFLIGHT_EXTERNAL_GROUP': '外部测试分组',
        'TESTFLIGHT_CHANGELOG': 'Fixed an order issue.',
      },
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final args = const LineSplitter().convert(result.stdout.toString());
    expect(args, contains('upload_testflight:true'));
    expect(args, contains('public_testflight:true'));
    expect(args, contains('testflight_group:外部测试分组'));
    expect(args, contains('changelog:[Test] Fixed an order issue.'));
  });

  test('pre Store TestFlight job marks the changelog as pre-release',
      () async {
    final job = ci['ios_pre_store_testflight_public'] as YamlMap;
    final script = (job['script'] as YamlList).cast<String>();
    final command = script.singleWhere(
      (step) => step.contains('bundle exec fastlane ios netenv:pre'),
    );
    final result = await Process.run(
      'bash',
      ['-c', '$captureCommand\n$command'],
      environment: {'TESTFLIGHT_CHANGELOG': 'Verified pre-release.'},
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final args = const LineSplitter().convert(result.stdout.toString());
    expect(args, contains('netenv:pre'));
    expect(args, contains('changelog:[Pre-release] Verified pre-release.'));
  });
}
