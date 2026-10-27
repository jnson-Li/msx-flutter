import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('scripts/upload_fir.sh').absolute.path;
  late Directory temp;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('fir-changelog-');
  });
  tearDown(() => temp.deleteSync(recursive: true));

  // 隔离命令查找与网络，执行真实上传脚本，不上传任何文件。
  Future<ProcessResult> runUpload(String mode, String env, String notes,
      {bool fail = false,
      bool withoutCommitMessage = false,
      String subject = '修复问题并优化下单界面及提示文案',
      String? ciBranch}) async {
    final bin = Directory('${temp.path}/bin')..createSync();
    final artifact = File('${temp.path}/mock app.ipa')
      ..writeAsStringSync('mock');
    Link('${bin.path}/basename').createSync('/usr/bin/basename');
    Link('${bin.path}/env').createSync('/usr/bin/env');
    Link('${bin.path}/cut').createSync('/usr/bin/cut');
    Link('${bin.path}/dirname').createSync('/usr/bin/dirname');
    Link('${bin.path}/uname').createSync('/usr/bin/uname');
    final git = File('${bin.path}/git')..writeAsStringSync('''#!/bin/bash
if [[ "\$*" == "branch --show-current" ]]; then
  printf '%s\\n' 'local/feature-test'
elif [[ "\$*" == "log -1 --format=%s" ]]; then
  ${withoutCommitMessage ? 'exit 0' : 'printf "%s\\n" "\$MOCK_SUBJECT"'}
else
  exit 0
fi
''');
    await Process.run('/bin/chmod', ['+x', git.path]);
    for (final name in ['bundle', 'ruby', 'rbenv', 'fir']) {
      final file = File('${bin.path}/$name');
      file.writeAsStringSync(name == 'bundle' && mode == 'cli'
          ? '''#!/bin/bash
if [[ "\$*" == *--version* ]]; then exit 0; fi
printf '%s\\0' "\$@" > "\$CAPTURE"
exit "\$MOCK_EXIT"
'''
          : name == 'ruby'
              ? '#!/bin/bash\nif [[ "\$1" == "-S" ]]; then exit 1; fi\nexec /usr/bin/ruby "\$@"\n'
              : '#!/bin/bash\nexit 1\n');
      await Process.run('/bin/chmod', ['+x', file.path]);
    }
    // 命令均为隔离替身；避免系统 Ruby 继承 CI 的 Bundler 启动参数和外部凭据。
    return Process.run('/bin/bash', [
      script,
      artifact.path,
      env
    ], environment: {
      'PATH': bin.path,
      'HOME': temp.path,
      'RBENV_ROOT': '${temp.path}/absent',
      'FIR_API_TOKEN': 'offline-placeholder',
      'FIR_CHANGELOG': notes,
      if (ciBranch != null) 'CI_COMMIT_BRANCH': ciBranch,
      'CAPTURE': '${temp.path}/args',
      'MOCK_EXIT': fail ? '1' : '0',
      'MOCK_SUBJECT': subject,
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
  }
  // 在 C locale 下验证最终 publish 参数，覆盖中文、英文和混排的预算边界。
  for (final entry in <String, String>{
    '中' * 16: '中' * 16,
    '中' * 17: '${'中' * 16}…',
    'a' * 48: 'a' * 48,
    'a' * 49: '${'a' * 48}…',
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
