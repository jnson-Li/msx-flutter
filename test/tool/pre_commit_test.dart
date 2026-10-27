import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final hook = File('.husky/pre-commit').readAsStringSync();
  final setup = File('tools/setup_husky.sh').readAsStringSync();
  final template = setup.split("<<'HOOK'\n")[1].split('\nHOOK')[0];

  // 在临时目录中执行真实 hook 和初始化模板，以假命令隔离 Git 暂存区和 SDK。
  // 记录调用顺序，确保校验发生在分析前，且失败时不会继续执行后续检查。
  for (final entry in {'hook': hook, 'template': template}.entries) {
    group(entry.key, () {
      late Directory root;
      late File calls;

      setUp(() {
        root = Directory.systemTemp.createTempSync('pre-commit-test-');
        calls = File('${root.path}/calls');
        File('${root.path}/hook').writeAsStringSync(entry.value);
        final bin = Directory('${root.path}/bin')..createSync();
        File('${bin.path}/fvm').writeAsStringSync(r'''#!/bin/sh
printf '%s\n' "$*" >> "$CALLS"
if [ "$2" = run ]; then
  exit "${GENERATION_STATUS:-0}"
fi
''');
        File('${bin.path}/python3').writeAsStringSync(r'''#!/bin/sh
printf 'python3 %s\n' "$*" >> "$CALLS"
exit "${ARB_STATUS:-0}"
''');
        File('${bin.path}/git').writeAsStringSync(r'''#!/bin/sh
case "$1" in
  show) printf '%s' "${STAGED_LOCK_CONTENT:-}" ;;
  diff)
    case "$*" in
      *--name-only*) printf '%s' "${STAGED_FILES:-}" ;;
      *--cached*) printf '%s' "${STAGED_DIFF:-}" ;;
    esac
    ;;
  check-ignore) exit 1 ;;
  cat-file) exit 0 ;;
esac
''');
        final result = Process.runSync('chmod', [
          '+x',
          '${bin.path}/fvm',
          '${bin.path}/python3',
          '${bin.path}/git',
        ]);
        expect(result.exitCode, 0);
      });

      tearDown(() => root.deleteSync(recursive: true));

      Future<ProcessResult> runHook({
        String stagedFiles = 'lib/example.dart\n',
        String stagedDiff = '',
        String stagedLockContent = '',
        int generationStatus = 0,
        int arbStatus = 0,
      }) =>
          Process.run(
            'sh',
            ['hook'],
            workingDirectory: root.path,
            environment: {
              'PATH': '${root.path}/bin:${Platform.environment['PATH']}',
              'CALLS': calls.path,
              'STAGED_FILES': stagedFiles,
              'STAGED_DIFF': stagedDiff,
              'STAGED_LOCK_CONTENT': stagedLockContent,
              'GENERATION_STATUS': '$generationStatus',
              'ARB_STATUS': '$arbStatus',
            },
          );

      test('多语言校验成功后才分析 Dart 文件', () async {
        final result = await runHook();
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final commands = calls.readAsLinesSync();
        expect(commands.take(2), [
          'python3 tool/check_arb_duplicate_keys.py',
          'dart run tool/ensure_l10n_generated.dart',
        ]);
        expect(commands, hasLength(3));
        expect(commands.last, startsWith('dart analyze '));
      });

      test('多语言校验失败阻止提交且不执行分析', () async {
        final result = await runHook(generationStatus: 7);
        expect(result.exitCode, 7);
        expect(calls.readAsLinesSync(), [
          'python3 tool/check_arb_duplicate_keys.py',
          'dart run tool/ensure_l10n_generated.dart',
        ]);
      });

      test('ARB 重复键检查失败时阻止提交', () async {
        final result = await runHook(arbStatus: 1);
        expect(result.exitCode, 1);
        expect(calls.readAsLinesSync(),
            ['python3 tool/check_arb_duplicate_keys.py']);
      });

      test('没有暂存 Dart 文件时仍校验多语言代码', () async {
        final result = await runHook(stagedFiles: '');
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(calls.readAsLinesSync(), [
          'python3 tool/check_arb_duplicate_keys.py',
          'dart run tool/ensure_l10n_generated.dart',
        ]);
      });

      test('把 Pub 仓库地址改为 pub.dev 时阻止提交', () async {
        final result = await runHook(
          stagedLockContent: '      url: "https://pub.dev"\n',
        );

        expect(result.exitCode, 1);
        expect(result.stdout, contains('阻止提交'));
        expect(calls.existsSync(), isFalse);
      });

      test('只检查 pubspec.lock，其他文件中的 pub.dev 不拦截', () async {
        final result = await runHook(
          stagedLockContent: '      url: "https://pub.flutter-io.cn"\n',
          stagedDiff: '''
diff --git a/docs/example.md b/docs/example.md
@@ -1 +1 @@
+See https://pub.dev/packages/example for package documentation.
diff --git a/.env.example b/.env.example
@@ -1 +1 @@
+PUB_HOSTED_URL=https://pub.dev
''',
        );

        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(
            calls.readAsLinesSync(),
            containsAllInOrder([
              'python3 tool/check_arb_duplicate_keys.py',
              'dart run tool/ensure_l10n_generated.dart',
            ]));
      });
    });
  }
}
