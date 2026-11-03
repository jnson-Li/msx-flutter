import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('scripts/upload_fir.sh').absolute.path;
  late Directory support;
  late Directory temp;

  // 假命令、系统命令链接和执行权限只准备一次；每例通过环境变量控制返回值。
  // 产物、HOME 和参数记录仍逐例隔离，执行真实上传脚本及 Ruby 格式化器而不联网。
  setUpAll(() async {
    support = Directory.systemTemp.createTempSync('fir-command-support-');
    final bin = Directory('${support.path}/bin')..createSync();
    for (final name in ['basename', 'env', 'cut', 'dirname', 'uname']) {
      Link('${bin.path}/$name').createSync('/usr/bin/$name');
    }
    final commands = {
      'git': r'''#!/bin/bash
if [[ "$*" == "branch --show-current" ]]; then
  printf '%s\n' 'local/feature-test'
elif [[ "$*" == "log -1 --format=%s" ]]; then
  if [[ "$MOCK_WITHOUT_COMMIT" == 1 ]]; then exit 0; fi
  printf '%s\n' "$MOCK_SUBJECT"
else
  exit 0
fi
''',
      'bundle': r'''#!/bin/bash
if [[ "$MOCK_CLI_MODE" != cli ]]; then exit 1; fi
if [[ "$*" == *--version* ]]; then exit 0; fi
printf '%s\0' "$@" > "$CAPTURE"
exit "$MOCK_EXIT"
''',
      'ruby': r'''#!/bin/bash
if [[ "$1" == "-S" ]]; then exit 1; fi
exec /usr/bin/ruby "$@"
''',
      'rbenv': '#!/bin/bash\nexit 1\n',
      'fir': '#!/bin/bash\nexit 1\n',
    };
    for (final entry in commands.entries) {
      File('${bin.path}/${entry.key}').writeAsStringSync(entry.value);
    }
    final result = await Process.run('/bin/chmod', [
      '+x',
      for (final name in commands.keys) '${bin.path}/$name',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });
  tearDownAll(() => support.deleteSync(recursive: true));

  setUp(() {
    temp = Directory.systemTemp.createTempSync('fir-changelog-');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  Future<ProcessResult> runUpload(String mode, String env, String notes,
      {bool fail = false,
      bool withoutCommitMessage = false,
      String subject = '修复问题并优化下单界面及提示文案',
      String? ciBranch}) async {
    final artifact = File('${temp.path}/mock app.ipa')
      ..writeAsStringSync('mock');
    // 假命令不保存可变状态；全部场景参数随本次进程传入，不继承外部凭据或 Bundler 配置。
    return Process.run('/bin/bash', [
      script,
      artifact.path,
      env
    ], environment: {
      'PATH': '${support.path}/bin',
      'HOME': temp.path,
      'RBENV_ROOT': '${temp.path}/absent',
      'FIR_API_TOKEN': 'offline-placeholder',
      'FIR_CHANGELOG': notes,
      if (ciBranch != null) 'CI_COMMIT_BRANCH': ciBranch,
      'CAPTURE': '${temp.path}/args',
      'MOCK_EXIT': fail ? '1' : '0',
      'MOCK_SUBJECT': subject,
      'MOCK_CLI_MODE': mode,
      'MOCK_WITHOUT_COMMIT': withoutCommitMessage ? '1' : '0',
      'LC_ALL': 'C',
    }, includeParentEnvironment: false);
  }

  for (final env in ['develop', 'test', 'pre', 'prd', '']) {
    test(
        'fir-cli includes correct environment and pins version on download page ($env)',
        () async {
      const notes = '修复问题\n包含 "引号" 和 \$(echo unsafe)';
      final result = await runUpload('cli', env, notes);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final captured = File('${temp.path}/args').readAsStringSync();
      final args = captured.split('\u0000');
      final environmentName = {
        'develop': 'dev',
        'test': 'test',
        'pre': 'pre',
        'prd': 'prod',
      }[env];
      final prefix =
          environmentName == null ? '' : '$environmentName|local/feature-test|';
      expect(
        args,
        contains('$prefix修复问题并优化下单界面及提示文案'),
      );
      expect(args, contains('--force_pin_history'));
    });
  }

  // 默认文案和失败透传与环境矩阵无关，各验证一次，避免重复启动上传脚本。
  test('fir-cli uses default notes and pins version', () async {
    final result = await runUpload('cli', 'pre', '');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final captured = File('${temp.path}/args').readAsStringSync();
    expect(
      captured,
      contains('pre|local/feature-test|修复问题并优化下单界面及提示文案'),
    );
    expect(captured, contains('--force_pin_history'));
  });
  test('fir-cli propagates upload failure', () async {
    final result = await runUpload('cli', 'pre', '', fail: true);
    expect(result.exitCode, isNot(0));
    expect(result.stdout, isNot(contains('FIR 上传完成')));
  });

  // 完整字节边界由 testflight_changelog_formatter_test.dart 验证；
  // 这里保留中文和混排截断的真实 publish 参数验证，覆盖 C locale 下的接线。
  for (final entry in <String, String>{
    '中' * 17: '${'中' * 16}…',
    '${'中' * 10}${'a' * 19}': '${'中' * 10}${'a' * 18}…',
  }.entries) {
    test('FIR publish respects UTF-8 budget (${entry.key.length})', () async {
      final result = await runUpload('cli', 'test', '', subject: entry.key);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final args = File('${temp.path}/args').readAsStringSync().split('\u0000');
      final notes = args[args.indexOf('--changelog') + 1];
      expect(notes, 'test|local/feature-test|${entry.value}');
    });
  }
  test('uses GitLab branch name in the environment prefix', () async {
    final result =
        await runUpload('cli', 'test', '', ciBranch: 'ci/release-branch');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final captured = File('${temp.path}/args').readAsStringSync();
    expect(
      captured,
      contains('test|ci/release-branch|修复问题并优化下单界面及提示文案'),
    );
  });
  test(
      'fails when fir-cli is unavailable because HTTP upload cannot pin versions',
      () async {
    final result = await runUpload('api', 'pre', '');
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('当前 FIR HTTP 上传接口不支持固定历史版本'));
    expect(File('${temp.path}/args').existsSync(), isFalse);
  });
  test('invalid environment fails before upload', () async {
    final result = await runUpload('cli', 'unknown', '');
    expect(result.exitCode, isNot(0));
    expect(File('${temp.path}/args').existsSync(), isFalse);
  });
  test(
      'falls back to original notes when the latest commit message is unavailable',
      () async {
    const notes = '修复问题并优化使用体验';
    final result =
        await runUpload('cli', 'pre', notes, withoutCommitMessage: true);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final captured = File('${temp.path}/args').readAsStringSync();
    expect(captured, contains('pre|local/feature-test|$notes'));
    expect(captured, isNot(contains('pre|local/feature-test|【')));
  });
}
