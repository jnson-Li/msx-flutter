import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('tools/updateRunnerLogSize.py').absolute.path;
  late Directory root;
  late File config;
  const original = '''concurrent = 2
[[runners]]
  name = "first"
  token = "fixture-only-value"
  output_limit = 4096
  [runners.cache]
    Type = "s3"
[[runners]] # second runner
  name = "second"
  [runners.docker]
    image = "fixture-image"
''';

  // 真实 CLI 只读写临时配置，不接触本机 Runner，也不需要网络或额外 Python 包。
  setUp(() {
    root = Directory.systemTemp.createTempSync('runner-log-size-');
    config = File('${root.path}/config.toml')..writeAsStringSync(original);
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<ProcessResult> run([List<String> extra = const []]) =>
      Process.run('python3', [script, '--config', config.path, ...extra]);
  List<File> backups() => root
      .listSync()
      .whereType<File>()
      .where((f) => f.path.contains('.bak-'))
      .toList();
  void passed(ProcessResult result) {
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect('${result.stdout}${result.stderr}',
        isNot(contains('fixture-only-value')));
  }

  test('默认64MB更新所有Runner，保留其他配置并备份原始文件和权限', () async {
    final chmod = await Process.run('chmod', ['600', config.path]);
    expect(chmod.exitCode, 0);
    final result = await run();
    passed(result);
    const expected = '''concurrent = 2
[[runners]]
  output_limit = 65536
  name = "first"
  token = "fixture-only-value"
  [runners.cache]
    Type = "s3"
[[runners]] # second runner
  output_limit = 65536
  name = "second"
  [runners.docker]
    image = "fixture-image"
''';
    expect(config.readAsStringSync(), expected);
    expect(backups(), hasLength(1));
    expect(backups().single.readAsStringSync(), original);
    expect(config.statSync().mode & 0x1ff, 0x180);
    expect(backups().single.statSync().mode & 0x1ff, 0x180);
    expect(root.listSync(), hasLength(2));
  });

  test('指定容量按KB写入，重复执行不改配置、不新增备份', () async {
    passed(await run(['--mb', '16']));
    final updated = config.readAsStringSync();
    expect('output_limit = 16384'.allMatches(updated), hasLength(2));
    final result = await run(['--mb', '16']);
    passed(result);
    expect(result.stdout, contains('无需修改'));
    expect(config.readAsStringSync(), updated);
    expect(backups(), hasLength(1));
  });

  for (final size in ['0', '-1', '101', 'invalid']) {
    test('非法容量 $size 明确失败且不写入或备份', () async {
      final result = await run(['--mb', size]);
      expect(result.exitCode, isNot(0));
      expect(config.readAsStringSync(), original);
      expect(backups(), isEmpty);
    });
  }

  test('没有Runner配置时失败并保留原文件', () async {
    config.writeAsStringSync('concurrent = 2\n');
    final result = await run();
    expect(result.exitCode, 1);
    expect(result.stderr, contains('未找到 [[runners]]'));
    expect(config.readAsStringSync(), 'concurrent = 2\n');
    expect(backups(), isEmpty);
  });

  test('配置不存在时提示指定路径，不创建空配置', () async {
    config.deleteSync();
    final result = await run();
    expect(result.exitCode, 1);
    expect(result.stderr, contains('--config'));
    expect(config.existsSync(), isFalse);
    expect(root.listSync(), isEmpty);
  });

  test('默认配置路径来自执行用户HOME', () async {
    final homeConfig = File('${root.path}/.gitlab-runner/config.toml');
    homeConfig.parent.createSync();
    homeConfig.writeAsStringSync(original);
    final result = await Process.run('python3', [script],
        environment: {'HOME': root.path});
    passed(result);
    expect(homeConfig.readAsStringSync(), contains('output_limit = 65536'));
    expect(config.readAsStringSync(), original);
  });
}
