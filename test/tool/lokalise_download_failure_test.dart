import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('lokalise.sh').absolute.path;
  const locales = ['en', 'zh_CN', 'zh_TW', 'ja', 'ko'];
  late Directory root;
  late Directory bin;
  late Directory temporary;
  late Map<String, String> original;

  void executable(String name, String source) {
    final file = File('${bin.path}/$name');
    file.writeAsStringSync('#!/bin/sh\n$source\n');
    expect(Process.runSync('chmod', ['+x', file.path]).exitCode, 0);
  }

  // 在临时项目执行真实脚本；CLI、等待、替换和 Dart 都隔离，既不下载也不生成真实代码。
  // 失败时按字节比较整个资源目录，覆盖已有 ARB、pending 文件及生成产物。
  setUp(() {
    root = Directory.systemTemp.createTempSync('lokalise-download-test-');
    bin = Directory('${root.path}/bin')..createSync();
    temporary = Directory('${root.path}/temp')..createSync();
    original = {
      for (final locale in locales)
        'intl_$locale.arb': jsonEncode({'brand': '{appName}', 'old': locale}),
      'pending_lokalise.json': '{"keys":{}}',
      'generated/l10n.dart': '// Original generated resource\n',
      'l10n_manifest.json': '{"original":true}',
    };
    for (final entry in original.entries) {
      final file = File('${root.path}/lib/l10n/${entry.key}');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync(entry.value);
    }
    executable('lokalise2', r'''
count=0
if [ -f "$FIXTURE_ROOT/attempts" ]; then count=$(cat "$FIXTURE_ROOT/attempts"); fi
count=$((count + 1))
printf '%s' "$count" > "$FIXTURE_ROOT/attempts"
printf 'download\n' >> "$FIXTURE_ROOT/calls"
while [ "$#" -gt 0 ]; do
  if [ "$1" = --unzip-to ]; then destination=$2; shift; fi
  shift
done
mkdir -p "$destination"
printf '{"new":"partial"}' > "$destination/intl_en.arb"
# 即使输出成功文案，也不能忽略命令失败；同时验证原始 CLI 错误不会泄露凭据。
if [ "$FIXTURE_MODE" = failure ] || { [ "$FIXTURE_MODE" = retry ] && [ "$count" -lt 3 ]; }; then
  echo 'Unzipping to ./lib/l10n...'
  echo "$LOKALISE_API_TOKEN" >&2
  exit 23
fi
if [ "$FIXTURE_MODE" = partial ]; then exit 0; fi
for locale in en zh_CN zh_TW ja ko; do
  printf '{"brand":"{appName}","new":"translated"}' > "$destination/intl_${locale}.arb"
done
if [ "$FIXTURE_MODE" = invalid ]; then echo '{broken' > "$destination/intl_ko.arb"; fi
''');
    executable('sleep', r'printf "sleep\n" >> "$FIXTURE_ROOT/calls"');
    executable('sed', r'''
printf 'replace\n' >> "$FIXTURE_ROOT/calls"
for argument in "$@"; do file=$argument; done
printf '{"brand":"MSX","new":"translated"}' > "$file"
''');
    executable('dart', r'''
printf 'dart %s\n' "$*" >> "$FIXTURE_ROOT/calls"
''');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<ProcessResult> run(String mode, {bool credentials = true}) =>
      Process.run(
        'sh',
        [script],
        workingDirectory: root.path,
        environment: {
          'PATH': '${bin.path}:${Platform.environment['PATH']}',
          'FIXTURE_ROOT': root.path,
          'FIXTURE_MODE': mode,
          'TMPDIR': temporary.path,
          'LOKALISE_API_TOKEN':
              credentials ? 'fixture-download-credential' : '',
        },
      );

  List<String> calls() {
    final file = File('${root.path}/calls');
    return file.existsSync() ? file.readAsLinesSync() : [];
  }

  void expectUnchanged() {
    final directory = Directory('${root.path}/lib/l10n');
    final actual = {
      for (final file in directory.listSync(recursive: true).whereType<File>())
        file.path.substring(directory.path.length + 1): file.readAsStringSync(),
    };
    expect(actual, original);
    expect(temporary.listSync(), isEmpty);
    expect(calls().any((call) => call == 'replace' || call.startsWith('dart ')),
        isFalse);
  }

  test('凭据缺失立即退出，不调用 CLI 或处理本地资源', () async {
    final result = await run('success', credentials: false);
    expect(result.exitCode, isNot(0));
    expect(calls(), isEmpty);
    expectUnchanged();
  });

  for (final mode in ['failure', 'partial', 'invalid']) {
    test('$mode 下载失败重试后退出，半成品不会覆盖项目资源', () async {
      final result = await run(mode);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('停止处理本地翻译资源'));
      expect(calls().where((call) => call == 'download'), hasLength(6));
      expect(calls().where((call) => call == 'sleep'), hasLength(5));
      expectUnchanged();
      expect(
          '${result.stdout}${result.stderr}'
              .contains('fixture-download-credential'),
          isFalse);
    });
  }

  for (final mode in ['success', 'retry']) {
    test('$mode 完整下载后才替换、合并并生成，且清理临时资源', () async {
      final result = await run(mode);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final commands = calls();
      final attempts = mode == 'success' ? 1 : 3;
      expect(commands.where((call) => call == 'download'), hasLength(attempts));
      expect(commands.where((call) => call == 'replace'), hasLength(5));
      expect(commands.indexOf('replace'),
          greaterThan(commands.lastIndexOf('download')));
      expect(commands.where((call) => call.startsWith('dart ')).toList(), [
        'dart run tool/merge_pending_l10n.dart',
        'dart run lokalise_flutter_sdk:gen-lok-l10n',
        'dart run tool/generate_l10n_manifest.dart',
      ]);
      for (final locale in locales) {
        final translated = jsonDecode(
            File('${root.path}/lib/l10n/intl_$locale.arb')
                .readAsStringSync()) as Map;
        expect(translated, {'brand': 'MSX', 'new': 'translated'});
      }
      expect(temporary.listSync(), isEmpty);
    });
  }
}
