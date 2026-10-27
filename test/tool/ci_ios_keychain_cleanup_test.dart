import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  // 模拟 after_script 的新 shell：没有导出的 keychain 路径，只有 GitLab 内置 ID。
  // rm 使用替身记录目标，验证实际命令展开与路径边界，不操作系统钥匙串。
  Future<ProcessResult> cleanup(String pipeline, String job) async {
    return Process.run('bash', [
      '-c',
      r'''
unset CI_KEYCHAIN_PATH
rm() { printf 'cleanup-target:%s\n' "$@"; }
export -f rm
bash scripts/cleanup_ci_ios_keychain.sh
''',
    ], environment: {
      'CI_PIPELINE_ID': pipeline,
      'CI_JOB_ID': job
    });
  }

  test('cleanup rebuilds the current job path in a new shell', () async {
    final result = await cleanup('1885', '9464');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(
        result.stdout,
        contains(
            'cleanup-target:/tmp/msx-build-signing-1885-9464.keychain-db'));
    expect(result.stdout, contains('cleanup-target:--'));
  });

  for (final ids in [
    ['', '9464'],
    ['1885', ''],
    ['../other', '9464'],
    ['1885', '*'],
  ]) {
    test('cleanup refuses missing or unsafe IDs: $ids', () async {
      final result = await cleanup(ids[0], ids[1]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains('Skip keychain cleanup'));
      expect(result.stdout, isNot(contains('cleanup-target:')));
    });
  }

  test('all iOS job templates use cleanup without exported shell state', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    for (final job in [
      '.ios_store_testflight_base',
      'ios_pre_store_testflight_public',
      '.ios_fir_adhoc',
      'ios_store_testflight',
    ]) {
      final steps = (ci[job]['after_script'] as YamlList).cast<String>();
      expect(steps, contains('bash scripts/cleanup_ci_ios_keychain.sh'));
      expect(steps.any((step) => step.contains(r'$CI_KEYCHAIN_PATH')), isFalse);
    }
  });
}
