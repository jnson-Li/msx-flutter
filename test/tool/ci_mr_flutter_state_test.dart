import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final generator = File('tool/ci_mr_flutter_test.py').absolute.path;
  final manager = File('tool/ci_mr_flutter_state.py').absolute.path;
  late Directory root;
  late Directory checkout;
  late Directory state;

  // 所有状态、锁及备份均隔离在临时目录；执行真实 CLI，不访问网络或本机 Runner 状态。
  setUp(() {
    root = Directory.systemTemp.createTempSync('mr-state-recovery-');
    checkout = Directory('${root.path}/checkout')..createSync();
    state = Directory('${root.path}/state');
    File('.gitlab-ci.yml').copySync('${checkout.path}/.gitlab-ci.yml');
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<ProcessResult> generate(
          {String pipeline = '500', String mr = '12', bool success = false}) =>
      Process.run('python3', [generator, if (success) '--record-success'],
          workingDirectory: checkout.path,
          environment: {
            'CI_PIPELINE_SOURCE':
                success ? 'parent_pipeline' : 'merge_request_event',
            'CI_PROJECT_ID': '445',
            'CI_MERGE_REQUEST_PROJECT_ID': '445',
            'CI_MERGE_REQUEST_IID': mr,
            'CI_PIPELINE_ID': pipeline,
            'MSX_MR_TEST_PARENT_PIPELINE_ID': pipeline,
            'CI_SERVER_URL': 'https://gitlab.invalid',
            'CI_PROJECT_DIR': checkout.path,
            'MSX_MR_TEST_STATE_ROOT': state.path,
          });

  Future<ProcessResult> manage(String action,
          {List<String> extra = const [],
          String mr = '12',
          String project = '445',
          String? stateRoot}) =>
      Process.run(
          'python3',
          [
            manager,
            action,
            '--server-url',
            'https://gitlab.invalid',
            '--project-id',
            project,
            '--mr-iid',
            mr,
            '--state-root',
            stateRoot ?? state.path,
            ...extra
          ],
          workingDirectory: checkout.path,
          environment: {'CI_PROJECT_DIR': checkout.path});

  Map<String, dynamic> data(ProcessResult result) =>
      jsonDecode(result.stdout as String) as Map<String, dynamic>;
  void passed(ProcessResult result) =>
      expect(result.exitCode, 0, reason: '${result.stderr}');
  File record([String mr = '12']) => state
      .listSync(recursive: true)
      .whereType<File>()
      .singleWhere((f) => f.path.endsWith('/$mr.json'));
  List<File> backups() => state
      .listSync(recursive: true)
      .whereType<File>()
      .where((f) => f.path.endsWith('.bak'))
      .toList();
  String digest(File file) => sha256.convert(file.readAsBytesSync()).toString();
  String mode() => (jsonDecode(
          File('${checkout.path}/build/ci/mr-flutter-test.yml')
              .readAsStringSync()) as Map)['flutter-test']['rules'][0]['when']
      as String;

  test('status 查看不存在的 MR 不创建记录、目录或子流水线', () async {
    final result = await manage('status');
    passed(result);
    expect(data(result)['status'], 'missing');
    expect(data(result)['record_sha256'], isNull);
    expect(state.existsSync(), isFalse);
    expect(Directory('${checkout.path}/build').existsSync(), isFalse);
  });

  test('status 输出明确身份、成功流水线和摘要，不改变后续模式', () async {
    passed(await generate(success: true));
    final file = record();
    final before = file.readAsStringSync();
    final result = await manage('status');
    passed(result);
    expect(data(result), containsPair('record_sha256', digest(file)));
    expect(data(result)['project'], 445);
    expect(data(result)['mr'], 12);
    expect(data(result)['recorded_pipeline'], 500);
    expect(data(result)['successful_pipeline'], 500);
    expect(data(result)['state_file'], file.resolveSymbolicLinksSync());
    expect(file.readAsStringSync(), before);
    final later = await generate(pipeline: '501');
    passed(later);
    expect(mode(), 'manual');
    expect(later.stdout, contains('"successful_pipeline": 500'));
    expect(later.stdout, contains('"pipeline": 501'));
    expect(later.stdout, contains('"mode": "manual"'));
  });

  test('status 区分旧认领记录和实际通过单测的流水线', () async {
    passed(await generate(success: true));
    final file = record();
    final legacy = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    legacy.remove('test_passed');
    file.writeAsStringSync(jsonEncode(legacy));
    final result = await manage('status');
    passed(result);
    expect(data(result)['recorded_pipeline'], 500);
    expect(data(result)['successful_pipeline'], isNull);
    passed(await generate(pipeline: '501'));
    expect(mode(), 'on_success');
  });

  test('reset 默认仅预览，apply 必须提供有效摘要', () async {
    passed(await generate(success: true));
    final file = record();
    final before = file.readAsStringSync();
    final preview = await manage('reset');
    passed(preview);
    expect(data(preview)['preview_only'], isTrue);
    expect(data(preview)['reset_applied'], isFalse);
    for (final args in [
      <String>['--apply'],
      ['--apply', '--expected-sha256', 'bad']
    ]) {
      expect((await manage('reset', extra: args)).exitCode, 1);
    }
    expect(file.readAsStringSync(), before);
    expect(backups(), isEmpty);
  });

  test('只重置指定 MR，备份原始字节并保留锁，下一次生成恢复自动资格', () async {
    passed(await generate(success: true));
    passed(await generate(mr: '13', success: true));
    final file = record();
    final before = file.readAsBytesSync();
    final other = record('13').readAsBytesSync();
    final lock = File(file.path.replaceFirst('.json', '.lock'))
      ..writeAsStringSync('lock-marker');
    final result = await manage('reset',
        extra: ['--apply', '--expected-sha256', digest(file)]);
    passed(result);
    expect(data(result)['reset_applied'], isTrue);
    expect(
        File(data(result)['backup_file'] as String).readAsBytesSync(), before);
    expect(file.existsSync(), isFalse);
    expect(record('13').readAsBytesSync(), other);
    expect(lock.readAsStringSync(), 'lock-marker');
    final permissions = await Process.run('python3', [
      '-c',
      'import os,sys; print(oct(os.stat(sys.argv[1]).st_mode & 0o777)); print(oct(os.stat(os.path.dirname(sys.argv[1])).st_mode & 0o777))',
      backups().single.path
    ]);
    passed(permissions);
    expect(
        (permissions.stdout as String).trim().split('\n'), ['0o600', '0o700']);
    passed(await generate(pipeline: '501'));
    expect(mode(), 'on_success');
    expect(file.existsSync(), isFalse);
    passed(await generate(pipeline: '501', success: true));
    expect(jsonDecode(record().readAsStringSync())['pipeline'], 501);
    passed(await generate(pipeline: '502'));
    expect(mode(), 'manual');
  });

  for (final content in ['fixture-private-record', '{}', 'x' * 5000]) {
    test('损坏记录可诊断和备份恢复，输出不包含原始内容：length=${content.length}', () async {
      passed(await generate(success: true));
      final file = record()..writeAsStringSync(content);
      final status = await manage('status');
      expect(status.exitCode, 1);
      expect(data(status)['status'], 'invalid');
      expect(data(status)['record_sha256'], digest(file));
      expect('${status.stdout}${status.stderr}', isNot(contains(content)));
      final failed = await generate(pipeline: '501');
      expect(failed.exitCode, 1);
      expect(failed.stderr, contains('"mr": 12'));
      expect(failed.stderr, contains('ci_mr_flutter_state.py'));
      final result = await manage('reset',
          extra: ['--apply', '--expected-sha256', digest(file)]);
      passed(result);
      expect(backups().single.readAsStringSync(), content);
      passed(await generate(pipeline: '501'));
      expect(mode(), 'on_success');
    });
  }

  test('预览后记录变化时拒绝重置，不能清除变动后的记录', () async {
    passed(await generate(success: true));
    final file = record();
    final oldDigest = digest(file);
    final changed = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    changed['pipeline'] = 501;
    file.writeAsStringSync(jsonEncode(changed));
    final result = await manage('reset',
        extra: ['--apply', '--expected-sha256', oldDigest]);
    expect(result.exitCode, 1);
    expect(result.stderr, contains('State changed since preview'));
    expect(jsonDecode(file.readAsStringSync())['pipeline'], 501);
    expect(backups(), isEmpty);
  });

  test('备份失败保留原记录，不放开自动资格', () async {
    passed(await generate(success: true));
    final file = record();
    final before = file.readAsStringSync();
    File('${file.parent.path}/backups').writeAsStringSync('blocked');
    expect(
        (await manage('reset',
                extra: ['--apply', '--expected-sha256', digest(file)]))
            .exitCode,
        1);
    expect(file.readAsStringSync(), before);
    passed(await generate(pipeline: '501'));
    expect(mode(), 'manual');
  });

  test('并发重置同一摘要只备份清除一次，重复请求保持幂等', () async {
    passed(await generate(success: true));
    final expected = digest(record());
    final results = await Future.wait(List.generate(
        4,
        (_) => manage('reset',
            extra: ['--apply', '--expected-sha256', expected])));
    for (final result in results) {
      passed(result);
    }
    expect(
        results.where((r) => data(r)['reset_applied'] == true), hasLength(1));
    expect(backups(), hasLength(1));
    passed(await generate(pipeline: '501'));
    expect(mode(), 'on_success');
  });

  test('错误目标、非法参数和检出目录内状态路径不会修改已有 MR', () async {
    passed(await generate(success: true));
    final file = record();
    final before = file.readAsStringSync();
    final wrong = await manage('status', project: '446');
    passed(wrong);
    expect(data(wrong)['status'], 'missing');
    expect((await manage('reset', mr: '../12')).exitCode, 1);
    expect((await manage('status', project: '0')).exitCode, 1);
    expect((await manage('status', stateRoot: checkout.path)).exitCode, 1);
    expect((await manage('status', extra: ['--apply'])).exitCode, 1);
    expect(file.readAsStringSync(), before);
    expect(backups(), isEmpty);
  });

  test('符号链接记录不能被重置，原目标保持不变', () async {
    passed(await generate(success: true));
    final file = record();
    final target = File('${root.path}/target')
      ..writeAsStringSync('private-target');
    file.deleteSync();
    Link(file.path).createSync(target.path);
    final status = await manage('status');
    expect(status.exitCode, 1);
    expect(status.stderr, isNot(contains('private-target')));
    expect(
        (await manage('reset',
                extra: ['--apply', '--expected-sha256', digest(target)]))
            .exitCode,
        1);
    expect(target.readAsStringSync(), 'private-target');
    expect(backups(), isEmpty);
  });
}
