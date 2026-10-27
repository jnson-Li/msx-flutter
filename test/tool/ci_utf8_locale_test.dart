import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  // 使用 CI 中真实的初始化命令，从 ASCII 环境启动 Ruby，重现工程文件读取路径。
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  for (final job in ['.flutter_job', '.ios_job']) {
    test('$job initializes UTF-8 before Ruby and reads Chinese text', () async {
      final steps = ci[job]['before_script'] as YamlList;
      final setup = steps.take(2).cast<String>().join('\n');
      final directory = Directory.systemTemp.createTempSync('ci_utf8_test_');
      addTearDown(() => directory.deleteSync(recursive: true));
      final fixture = File('${directory.path}/project.txt');
      fixture.writeAsStringSync('// 工程配置\n');
      final result = await Process.run(
        'bash',
        [
          '-c',
          '''
set -e
$setup
ruby -e 'abort "expected UTF-8" unless Encoding.default_external == Encoding::UTF_8; text = File.read(ARGV[0]); abort "invalid encoding" unless text.valid_encoding?; text.match(/conflict/); text.strip; puts "UTF-8 OK"' "\$1"
''',
          'ci-locale-test',
          fixture.path,
        ],
        environment: {
          'LANG': 'C',
          'LC_ALL': 'C',
          'LC_CTYPE': 'C',
        },
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout.toString().trim(), 'UTF-8 OK');
    });
  }
}
