import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final hook = File('.husky/pre-commit').readAsStringSync();
  final policy = File('tools/hooks/pre-commit.sh').readAsStringSync();
  final setup = File('tools/setup_husky.sh').readAsStringSync();
  late Directory support;
  late Directory root;
  late File calls;
  late File analyzerArguments;

  // 假命令只创建并授权一次；每个场景仍使用独立目录和调用记录，避免状态串扰。
  // 执行真实薄入口和共享检查脚本，隔离 Git、SDK、npm 与本机开发环境初始化。
  setUpAll(() {
    support = Directory.systemTemp.createTempSync('pre-commit-support-');
    final bin = Directory('${support.path}/bin')..createSync();
    File('${bin.path}/fvm').writeAsStringSync(r'''#!/bin/sh
printf '%s\n' "$*" >> "$CALLS"
if [ "$2" = run ]; then
  exit "${GENERATION_STATUS:-0}"
fi
if [ "$2" = analyze ]; then
  shift 2
  printf '%s\n' "$@" > "$ANALYZER_ARGUMENTS"
  exit "${ANALYSIS_STATUS:-0}"
fi
''');
    File('${bin.path}/python3').writeAsStringSync(r'''#!/bin/sh
printf 'python3 %s\n' "$*" >> "$CALLS"
if [ "$1" = tool/check_new_file_coverage.py ]; then exit "${COVERAGE_STATUS:-0}"; fi
exit "${ARB_STATUS:-0}"
''');
    File('${bin.path}/git').writeAsStringSync(r'''#!/bin/sh
case "$1" in
  show) printf '%s' "${STAGED_LOCK_CONTENT:-}" ;;
  diff)
    case "$*" in *--quiet*) exit "${PARTIAL_STATUS:-0}" ;; esac
    case "$*" in
      *--name-only*) printf '%s' "${STAGED_FILES:-}" ;;
      *--cached*) printf '%s' "${STAGED_DIFF:-}" ;;
    esac
    ;;
  check-ignore) [ "$5" = "${IGNORED_FILE:-}" ]; exit $? ;;
  cat-file)
    case "$*" in *HEAD:*) exit "${NEW_DART_STATUS:-0}" ;; esac
    exit 0 ;;
esac
''');

    for (final name in ['node', 'npm']) {
      File('${bin.path}/$name').writeAsStringSync('#!/bin/sh\nexit 0\n');
    }
    final result = Process.runSync('chmod', [
      '+x',
      for (final name in ['fvm', 'python3', 'git', 'node', 'npm'])
        '${bin.path}/$name',
    ]);
    expect(result.exitCode, 0);
  });
  tearDownAll(() => support.deleteSync(recursive: true));

  setUp(() {
    root = Directory.systemTemp.createTempSync('pre-commit-test-');
    calls = File('${root.path}/calls');
    analyzerArguments = File('${root.path}/analyzer-arguments');
    File('${root.path}/hook').writeAsStringSync(hook);
    Directory('${root.path}/tools/hooks').createSync(recursive: true);
    File('${root.path}/tools/hooks/pre-commit.sh').writeAsStringSync(policy);
  });
  tearDown(() => root.deleteSync(recursive: true));

  Map<String, String> environment() => {
        'PATH': '${support.path}/bin:${Platform.environment['PATH']}',
        'CALLS': calls.path,
        'ANALYZER_ARGUMENTS': analyzerArguments.path,
      };

  Future<ProcessResult> runHook({
    String stagedFiles = 'lib/example.dart\n',
    String stagedDiff = '',
    String stagedLockContent = '',
    int generationStatus = 0,
    int arbStatus = 0,
    int coverageStatus = 0,
    int partialStatus = 0,
    int newDartStatus = 0,
    int analysisStatus = 0,
    String ignoredFile = '',
  }) =>
      Process.run('sh', ['hook'], workingDirectory: root.path, environment: {
        ...environment(),
        'STAGED_FILES': stagedFiles,
        'STAGED_DIFF': stagedDiff,
        'STAGED_LOCK_CONTENT': stagedLockContent,
        'GENERATION_STATUS': '$generationStatus',
        'ARB_STATUS': '$arbStatus',
        'COVERAGE_STATUS': '$coverageStatus',
        'PARTIAL_STATUS': '$partialStatus',
        'NEW_DART_STATUS': '$newDartStatus',
        'ANALYSIS_STATUS': '$analysisStatus',
        'IGNORED_FILE': ignoredFile,
      });

  test('多语言校验成功后才分析 Dart 文件', () async {
    final result = await runHook();
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final commands = calls.readAsLinesSync();
    expect(commands.take(2), [
      'python3 tool/check_arb_duplicate_keys.py',
      'dart run tool/ensure_l10n_generated.dart',
    ]);
    expect(commands, hasLength(3));
    expect(commands[2], startsWith('dart analyze '));
  });

  test('多语言校验失败阻止提交且不执行分析', () async {
    final result = await runHook(generationStatus: 7);
    expect(result.exitCode, 7);
    expect(calls.readAsLinesSync(), [
      'python3 tool/check_arb_duplicate_keys.py',
      'dart run tool/ensure_l10n_generated.dart',
    ]);
  });

  test('含空格的暂存 Dart 路径作为单个分析参数传递', () async {
    final result = await runHook(
      stagedFiles: 'lib/questionnaire_ submitted_page.dart\nlib/example.dart\n',
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(analyzerArguments.readAsLinesSync(), [
      '--no-fatal-warnings',
      'lib/questionnaire_ submitted_page.dart',
      'lib/example.dart',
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

  test('覆盖率门禁已暂停，即使替身配置为失败也不调用', () async {
    final result = await runHook(coverageStatus: 1);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('pre-commit 检查通过'));
    expect(calls.readAsLinesSync().join('\n'), isNot(contains('check_new_file_coverage')));
  });

  test('新增文件部分暂存时先拦截，不让格式化自动暂存未提交代码', () async {
    final result = await runHook(newDartStatus: 1, partialStatus: 1);
    expect(result.exitCode, 1);
    expect(result.stdout, contains('存在未暂存修改'));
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

  // 在隔离目录执行真实安装器；初始化标记和假 npm 避免依赖安装与本机配置修改。
  Future<ProcessResult> install({String? existingHook}) async {
    Directory('${root.path}/.husky').createSync();
    Directory('${root.path}/node_modules/husky').createSync(recursive: true);
    Directory('${root.path}/.dart_tool').createSync();
    File('${root.path}/.dart_tool/.msx_dev_env_initialized')
        .writeAsStringSync('test');
    File('${root.path}/package.json').writeAsStringSync('{}');
    File('${root.path}/tools/setup_husky.sh').writeAsStringSync(setup);
    File('${root.path}/tools/setup_git_commit.sh')
        .writeAsStringSync('#!/bin/sh\nexit 0\n');
    if (existingHook != null) {
      File('${root.path}/.husky/pre-commit').writeAsStringSync(existingHook);
    }
    return Process.run('bash', ['tools/setup_husky.sh', '--prepare'],
        workingDirectory: root.path, environment: environment());
  }

  for (final existing in <String?>[null, '#!/bin/sh\nnpm test\n']) {
    test('安装缺失或默认 hook 时生成仓库相同入口：${existing == null ? "missing" : "npm"}',
        () async {
      final result = await install(existingHook: existing);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(File('${root.path}/.husky/pre-commit').readAsStringSync(), hook);
      // 实际运行生成入口的失败路径，确保安装后加载了同一份检查逻辑。
      final checked = await Process.run('sh', ['.husky/pre-commit'],
          workingDirectory: root.path,
          environment: {...environment(), 'ARB_STATUS': '1'});
      expect(checked.exitCode, 1);
      expect(calls.readAsLinesSync(), ['python3 tool/check_arb_duplicate_keys.py']);
    });
  }

  test('安装过程保留已有自定义 hook', () async {
    const custom = '#!/bin/sh\n# custom\nexit 3\n';
    final result = await install(existingHook: custom);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(File('${root.path}/.husky/pre-commit').readAsStringSync(), custom);
  });

  test('缺少共享检查脚本时安装失败，不生成无效 hook', () async {
    File('${root.path}/tools/hooks/pre-commit.sh').deleteSync();
    final result = await install();
    expect(result.exitCode, 1);
    expect(result.stderr, contains('缺少 pre-commit 检查脚本'));
    expect(File('${root.path}/.husky/pre-commit').existsSync(), isFalse);
  });

  test('analyzer 错误或执行异常阻止提交', () async {
    final result = await runHook(analysisStatus: 3);
    expect(result.exitCode, 3);
    expect(result.stdout, contains('阻止提交'));
    expect(result.stdout, isNot(contains('pre-commit 检查通过')));
  });

  test('被忽略的 Dart 文件不进入分析', () async {
    final result = await runHook(
      stagedFiles: 'lib/generated.dart\n',
      ignoredFile: 'lib/generated.dart',
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(calls.readAsLinesSync(), [
      'python3 tool/check_arb_duplicate_keys.py',
      'dart run tool/ensure_l10n_generated.dart',
    ]);
  });
}
