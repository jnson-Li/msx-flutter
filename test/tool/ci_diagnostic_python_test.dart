import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late File setup;
  setUp(() async {
    root = await Directory.systemTemp.createTemp('diagnostic-python-setup-');
    final scripts = Directory('${root.path}/scripts')..createSync();
    setup = await File('scripts/prepare_ci_test_python.sh')
        .copy('${scripts.path}/prepare_ci_test_python.sh');
    await File('scripts/diagnostic_python_requirements.txt')
        .copy('${scripts.path}/diagnostic_python_requirements.txt');
    final bin = Directory('${root.path}/bin')..createSync();
    final python = File('${bin.path}/python3');
    // 替身仅验证依赖准备和导出流程；实际 AES 解密由另一组测试验证。
    await python.writeAsString(r'''#!/bin/bash
printf '%s\n' "$*" >> "$TEST_CALLS"
if [ "$1" = '-m' ] && [ "$2" = 'venv' ]; then
  mkdir -p "$3/bin"
  cp "$0" "$3/bin/python3"
elif [ "$1" = '-I' ] && [ "${TEST_IMPORT_FAIL:-}" = 'true' ]; then
  exit 7
fi
''');
    expect((await Process.run('chmod', ['700', python.path])).exitCode, 0);
  });
  tearDown(() => root.delete(recursive: true));

  Future<ProcessResult> run(Map<String, String> overrides) => Process.run(
        '/bin/bash',
        [
          '-ec',
          r'source "$1"; printf "SELECTED=%s\n" "$MSX_DIAGNOSTIC_PYTHON"',
          'diagnostic-python-test',
          setup.path,
        ],
        includeParentEnvironment: false,
        environment: {
          'PATH': '${root.path}/bin:/usr/bin:/bin',
          'TEST_CALLS': '${root.path}/calls',
          ...overrides,
        },
      );

  test('准备私有虚拟环境并安装固定依赖，导出解释器供子进程使用', () async {
    final result = await run({});
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(
        result.stdout,
        contains(
            'SELECTED=${root.path}/.dart_tool/msx-diagnostic-python/bin/python3'));
    final calls = await File('${root.path}/calls').readAsString();
    expect(calls, contains('-m venv'));
    expect(calls, contains('-m pip install'));
    expect(calls, contains('diagnostic_python_requirements.txt'));
    expect(calls, contains('-I -c'));
  });

  test('显式解释器验证成功后复用，不联网安装', () async {
    final selected = '${root.path}/bin/python3';
    final result = await run({'MSX_DIAGNOSTIC_PYTHON': selected});
    expect(result.exitCode, 0);
    expect(result.stdout, contains('SELECTED=$selected'));
    final calls = await File('${root.path}/calls').readAsString();
    expect(calls, contains('-I -c'));
    expect(calls, isNot(contains('-m pip')));
    expect(calls, isNot(contains('-m venv')));
  });

  test('显式解释器缺少解密依赖时明确失败', () async {
    final result = await run({
      'MSX_DIAGNOSTIC_PYTHON': '${root.path}/bin/python3',
      'TEST_IMPORT_FAIL': 'true',
    });
    expect(result.exitCode, 1);
    expect(result.stdout, isNot(contains('SELECTED=')));
  });
}
