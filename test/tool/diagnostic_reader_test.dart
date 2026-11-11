import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final harness =
      File('test/tool/fixtures/msx_diagnostic_reader_cases.py').absolute.path;
  late Directory scratch;
  setUp(() async {
    scratch = await Directory.systemTemp.createTemp('diagnostic-reader-test-');
  });
  tearDown(() => scratch.delete(recursive: true));

  // 运行生产 Python 生成器；使用合成数据，不访问用户归档、网络或密钥。
  for (final scenario in [
    'http_balance_and_missing_body',
    'ws_connection_and_business',
    'ws_count_only_and_absent',
    'ws_suppressed_summary',
    'invalid_values_and_precision',
    'html_escape_and_permissions',
    'existing_output_preserved',
    'sort_filter_and_target_redaction',
    'cli_and_invalid_input',
  ]) {
    test('诊断阅读器：$scenario', () async {
      final result = await Process.run(
        'python3',
        ['-I', harness, 'ReaderCases.test_$scenario'],
        includeParentEnvironment: false,
        environment: {'MSX_TEST_SCRATCH': scratch.path},
      ).timeout(const Duration(seconds: 30));
      expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
      expect(result.stderr, contains('OK'));
    });
  }
}
