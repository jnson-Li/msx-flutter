import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final localPython =
      File('.dart_tool/msx-diagnostic-python/bin/python3').absolute;
  final python = Platform.environment['MSX_DIAGNOSTIC_PYTHON'] ??
      (localPython.existsSync() ? localPython.path : 'python3');
  final harness =
      File('test/tool/fixtures/msx_decrypt_archive_cases.py').absolute.path;
  late Directory scratch;
  setUp(() async {
    scratch = await Directory.systemTemp.createTemp('diagnostic-decrypt-test-');
  });
  tearDown(() => scratch.delete(recursive: true));

  // 真实 Python 入口与 AES-GCM，合成归档；不读取本机密钥或访问任何外部服务。
  for (final scenario in [
    'hex_round_trip',
    'legacy_round_trip',
    'wrong_key',
    'tampered_archive',
    'unsafe_paths',
    'symlink',
    'duplicate_paths',
    'non_json_only',
    'member_limit',
    'json_size_limit',
    'encrypted_size_limit',
    'partial_extraction_cleanup',
    'existing_output_preserved',
    'invalid_hex_configuration',
  ]) {
    test('Python diagnostic archive: $scenario', () async {
      final result = await Process.run(
        python,
        ['-I', harness, 'ArchiveCases.test_$scenario'],
        includeParentEnvironment: false,
        environment: {'MSX_TEST_SCRATCH': scratch.path},
      ).timeout(const Duration(seconds: 30));
      expect(result.exitCode, 0,
          reason: '${result.stdout}\n${result.stderr}\n'
              '缺依赖时先运行 source scripts/prepare_ci_test_python.sh');
      expect(result.stderr, contains('OK'));
    });
  }
}
