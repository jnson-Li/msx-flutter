import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  // 分析告警仅展示，但不能通过允许整个任务失败来放过编译错误。
  test('CI analyze reports warnings and infos without suppressing errors', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    final job = ci['flutter-analyze'] as YamlMap;
    final template = ci[job['extends']] as YamlMap;
    final commands = (job['script'] as YamlList).cast<String>();

    // 分析通过后才生成测试配置，两步都不能吞掉失败退出码。
    expect(commands, hasLength(2));
    expect(commands.last, 'python3 tool/ci_mr_flutter_test.py');
    expect(
      commands.first.split(RegExp(r'\s+')),
      ['fvm', 'flutter', 'analyze', '--no-fatal-warnings', '--no-fatal-infos'],
    );
    expect(job['allow_failure'], isNot(true));
    expect(template['allow_failure'], isNot(true));
  });
}
