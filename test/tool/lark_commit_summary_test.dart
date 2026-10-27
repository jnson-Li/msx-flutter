import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('scripts/notify_lark_card.sh').absolute.path;
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('lark-commit-summary-');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  Future<String> runCard(String subject) async {
    final bin = Directory('${temp.path}/bin')..createSync();
    final git = File('${bin.path}/git')..writeAsStringSync('''#!/bin/bash
if [[ "\$*" == "log -1 --format=%s" ]]; then
  printf '%s\\n' "\$MOCK_SUBJECT"
else
  exit 0
fi
''');
    await Process.run('/bin/chmod', ['+x', git.path]);
    final result = await Process.run(
      '/bin/bash',
      [
        script,
        '--platform',
        'ios',
        '--netenv',
        'pre',
        '--version',
        '1.0.0',
        '--build',
        '123',
        '--dry-run',
      ],
      environment: {
        'PATH': '${bin.path}:/usr/bin:/bin',
        'HOME': temp.path,
        'LARK_NOTIFY_ROBOT': 'https://example.invalid/offline',
        'MOCK_SUBJECT': subject,
        'CI_PIPELINE_ID': '1128',
        'LC_ALL': 'C',
      },
      // 此替身固定使用系统 Ruby，不能继承父进程为另一版本 Ruby 注入的 Bundler。
      includeParentEnvironment: false,
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final payload = result.stdout
        .toString()
        .split('===== dry-run payload =====')
        .last
        .split('===== end =====')
        .first;
    return jsonEncode(jsonDecode(payload));
  }

  test('Lark commit summary keeps at most 16 Chinese characters', () async {
    final sixteen = '中' * 16;
    final payload = await runCard(sixteen);
    expect(payload, contains('**Commit**：$sixteen'));
    expect(payload, isNot(contains('**Commit**：$sixteen…')));
    expect(payload, isNot(contains('流水线')));
  });

  test('Lark commit summary truncates long Chinese subject with ellipsis',
      () async {
    final seventeen = '中' * 17;
    final payload = await runCard(seventeen);
    expect(payload, contains('**Commit**：${'中' * 16}…'));
    expect(payload, isNot(contains(seventeen)));
  });
}
