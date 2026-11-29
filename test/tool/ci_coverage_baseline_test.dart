import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final script = File('tool/ci_coverage_baseline.py').absolute.path;
  late Directory fixture;
  late Directory project;
  late Map<String, String> environment;

  // 真实执行 Python 与 CI shell，源码、LCOV 和主机缓存均隔离在临时目录。
  setUp(() {
    fixture = Directory.systemTemp.createTempSync('coverage-baseline-');
    project = Directory('${fixture.path}/checkout')..createSync();
    Directory('${project.path}/lib').createSync();
    Directory('${project.path}/coverage').createSync();
    Directory('${project.path}/tool').createSync();
    File('${project.path}/lib/sample.dart').writeAsStringSync('void main() {}');
    File('${project.path}/lib/sample.g.dart').writeAsStringSync('// generated');
    File('${project.path}/tool/coverage_exclusions.txt')
        .writeAsStringSync('**/*.g.dart\n');
    File('${project.path}/coverage/lcov.raw.info')
        .writeAsStringSync('SF:lib/sample.dart\nDA:1,1\nDA:2,0\nend_of_record\n'
            'SF:lib/sample.g.dart\nDA:1,0\nend_of_record\n');
    environment = {
      'CI_PROJECT_ID': '445',
      'MSX_COVERAGE_BASELINE_REF': 'main_qa',
      'MSX_COVERAGE_CACHE_ROOT': '${fixture.path}/host-cache',
      'CI_PIPELINE_SOURCE': 'schedule',
      'CI_COMMIT_REF_NAME': 'main_qa',
      'CI_COMMIT_REF_PROTECTED': 'true',
      'CI_COMMIT_SHA': List.filled(40, 'a').join(),
      'CI_PIPELINE_ID': '100',
      'CI_JOB_ID': '200',
    };
  });
  tearDown(() => fixture.deleteSync(recursive: true));

  Future<ProcessResult> run(String action,
          [Map<String, String> overrides = const {}]) =>
      Process.run('python3', [script, action],
          workingDirectory: project.path,
          environment: {...environment, ...overrides});

  File summaryFile() => Directory('${fixture.path}/host-cache')
      .listSync(recursive: true)
      .whereType<File>()
      .singleWhere((file) => file.path.endsWith('.json'));

  void expectUnavailable(ProcessResult result) {
    expect(result.exitCode, 0);
    expect(result.stdout, contains('跳过'));
    expect(result.stdout, isNot(contains('BASELINE_LINE_COVERAGE=')));
  }

  test('基线保存后不同 MR 分支可读取相同的历史比例和来源，不需要 LCOV', () async {
    expect((await run('save')).exitCode, 0);
    File('${project.path}/coverage/lcov.raw.info').deleteSync();
    for (final ref in ['feature/a', 'feature/b']) {
      final result = await run('emit', {
        'CI_PIPELINE_SOURCE': 'merge_request_event',
        'CI_COMMIT_REF_NAME': ref,
        'CI_COMMIT_REF_PROTECTED': 'false',
        'CI_COMMIT_SHA': List.filled(40, 'b').join(),
      });
      expect(result.exitCode, 0);
      expect(result.stdout, contains('BASELINE_LINE_COVERAGE=50.00%'));
      expect(result.stdout, contains('本次 MR 未采集覆盖率'));
      expect(result.stdout, contains('来源：main_qa，提交：aaaaaaaaaaaa'));
      expect(result.stdout, contains('已覆盖 1 / 2 行，文件数 1'));
      expect(result.stdout, contains('采集时间（UTC）'));
    }
    expect(Directory('${project.path}/coverage').listSync(), isEmpty);
  });

  test('真实零覆盖率正常输出，不与缓存缺失混淆', () async {
    File('${project.path}/coverage/lcov.raw.info')
        .writeAsStringSync('SF:lib/sample.dart\nDA:1,0\nend_of_record\n');
    await run('save');
    expect(
        (await run('emit')).stdout, contains('BASELINE_LINE_COVERAGE=0.00%'));
  });

  test('缓存缺失不创建缓存，也不输出虚假零值', () async {
    expectUnavailable(await run('emit'));
    expect(Directory('${fixture.path}/host-cache').existsSync(), isFalse);
  });

  test('项目、基线分支及排除规则不同拒绝读取', () async {
    await run('save');
    expectUnavailable(await run('emit', {'CI_PROJECT_ID': '446'}));
    expectUnavailable(await run('emit', {'MSX_COVERAGE_BASELINE_REF': 'main'}));
    File('${project.path}/tool/coverage_exclusions.txt')
        .writeAsStringSync('**/*.g.dart\nlib/other.dart\n');
    expectUnavailable(await run('emit'));
  });

  for (final overrides in [
    {'CI_PIPELINE_SOURCE': 'merge_request_event'},
    {'CI_COMMIT_REF_NAME': 'feature/a'},
    {'CI_COMMIT_REF_PROTECTED': 'false'},
  ]) {
    test('禁止非基线保护分支定时任务写入：$overrides', () async {
      expectUnavailable(await run('save', overrides));
      expect(Directory('${fixture.path}/host-cache').existsSync(), isFalse);
    });
  }

  for (final input in ['', 'SF:lib/sample.dart\nDA:1,-1\n']) {
    test('空数据或非法 LCOV 不覆盖之前成功的摘要：${input.length}', () async {
      await run('save');
      final before = summaryFile().readAsStringSync();
      File('${project.path}/coverage/lcov.raw.info').writeAsStringSync(input);
      expectUnavailable(await run('save', {'CI_PIPELINE_ID': '101'}));
      expect(summaryFile().readAsStringSync(), before);
    });
  }

  test('损坏缓存及非法计数、来源、时间不会作为有效覆盖率输出', () async {
    await run('save');
    final file = summaryFile();
    final good = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
    for (final changes in [
      {'version': 2},
      {'project': '446'},
      {'covered': 3},
      {'lines': 0},
      {'covered': true},
      {'sha': 'invalid\nSECRET'},
      {'collected_at_utc': 'invalid'},
      {'collected_at_utc': '2026-11-05T12:00:00'},
    ]) {
      file.writeAsStringSync(jsonEncode({...good, ...changes}));
      final result = await run('emit');
      expectUnavailable(result);
      expect(result.stdout, isNot(contains('SECRET')));
    }
    file.writeAsStringSync('{broken');
    expectUnavailable(await run('emit'));
    file.writeAsStringSync('[]');
    expectUnavailable(await run('emit'));
    file.writeAsStringSync('x' * 17000);
    expectUnavailable(await run('emit'));
  });

  test('缓存损坏后下次成功采集可恢复', () async {
    await run('save');
    summaryFile().writeAsStringSync('{broken');
    await run('save', {'CI_PIPELINE_ID': '101'});
    expect(
        (await run('emit')).stdout, contains('BASELINE_LINE_COVERAGE=50.00%'));
  });

  test('旧流水线晚完成及重复通知不能覆盖较新的采集', () async {
    await run('save', {'CI_PIPELINE_ID': '102'});
    final before = summaryFile().readAsStringSync();
    for (final pipeline in ['101', '102']) {
      await run('save', {'CI_PIPELINE_ID': pipeline});
      expect(summaryFile().readAsStringSync(), before);
    }
    await run('save', {'CI_PIPELINE_ID': '102', 'CI_JOB_ID': '201'});
    expect(jsonDecode(summaryFile().readAsStringSync())['job_id'], 201);
  });

  test('旧规则的任务晚完成不能覆盖新规则的新流水线', () async {
    await run('save', {'CI_PIPELINE_ID': '102'});
    final before = summaryFile().readAsStringSync();
    File('${project.path}/tool/coverage_exclusions.txt')
        .writeAsStringSync('**/*.g.dart\nlib/other.dart\n');
    await run('save', {'CI_PIPELINE_ID': '101'});
    expect(summaryFile().readAsStringSync(), before);
    await run('save', {'CI_PIPELINE_ID': '103'});
    expect(
        (await run('emit')).stdout, contains('BASELINE_LINE_COVERAGE=50.00%'));
  });

  test('并发采集原子写入，保留最新流水线，读取始终是完整 JSON', () async {
    final results = await Future.wait([
      for (final id in [104, 101, 103, 102])
        run('save', {'CI_PIPELINE_ID': '$id'}),
    ]);
    expect(results.map((r) => r.exitCode), everyElement(0));
    expect(jsonDecode(summaryFile().readAsStringSync())['pipeline_id'], 104);
    expect(
        (await run('emit')).stdout, contains('BASELINE_LINE_COVERAGE=50.00%'));
  });

  test('缓存目录不可写或位于检出目录时不阻断任务', () async {
    final occupied = File('${fixture.path}/occupied')..writeAsStringSync('x');
    for (final root in [
      occupied.path,
      '${project.path}/cache',
      'relative-cache'
    ]) {
      expectUnavailable(await run('save', {'MSX_COVERAGE_CACHE_ROOT': root}));
      expectUnavailable(await run('emit', {'MSX_COVERAGE_CACHE_ROOT': root}));
    }
  });

  test('保存失败记录阶段和原因类别，不输出缓存路径', () async {
    final occupied = File('${fixture.path}/private-cache-path')
      ..writeAsStringSync('x');
    final result =
        await run('save', {'MSX_COVERAGE_CACHE_ROOT': occupied.path});

    expectUnavailable(result);
    expect(result.stdout,
        matches(r'WARNING save 失败（(?:NotADirectoryError|FileExistsError)）'));
    expect(result.stdout, contains('读写权限'));
    expect(result.stdout, isNot(contains(occupied.path)));
  });

  test('基线元数据缺失或无效时指出字段并保留上次摘要', () async {
    expect((await run('save')).exitCode, 0);
    final saved = summaryFile();
    final previous = saved.readAsStringSync();
    // 先校验元数据，避免 LCOV 故障掩盖可直接定位的 CI 配置问题。
    File('${project.path}/coverage/lcov.raw.info').deleteSync();

    const invalidValue = 'invalid-fixture-value';
    for (final field in ['CI_PIPELINE_ID', 'CI_JOB_ID', 'CI_COMMIT_SHA']) {
      final missing = await run('save', {field: ''});
      expectUnavailable(missing);
      expect(missing.stdout, contains('$field 缺失'));

      final invalid = await run('save', {field: invalidValue});
      expectUnavailable(invalid);
      expect(invalid.stdout, contains('$field 必须是'));
      expect(invalid.stdout, isNot(contains(invalidValue)));
    }
    final invalidId = await run('save', {'CI_JOB_ID': '0'});
    expectUnavailable(invalidId);
    expect(invalidId.stdout, contains('CI_JOB_ID 必须是正整数'));
    expect(saved.readAsStringSync(), previous);
  });

  // 实际执行 CI shell：测试失败优先返回；成功后报告失败也必须阻断，不能显示旧基线。
  for (final testExit in [0, 42]) {
    for (final reportExit in [0, 79]) {
      test('CI 返回测试退出码 $testExit，报告退出码 $reportExit', () async {
        final bin = Directory('${fixture.path}/bin')..createSync();
        for (final name in ['bundle', 'python3']) {
          final file = File('${bin.path}/$name')
            ..writeAsStringSync('#!/bin/bash\n'
                '${name == 'python3' ? r'if [[ "$*" == *--clean* ]]; then echo CLEANED; exit 0; fi; if [[ "$1" == tool/flutter_test_junit.py ]]; then echo JUNIT_RUN; exit 0; fi; if [[ "$1" == tool/ci_test_cache.py ]]; then exit 0; fi; echo REPORT_RUN' : 'echo TEST_RUN'}\n'
                'exit ${name == 'bundle' ? testExit : reportExit}\n');
          expect((await Process.run('chmod', ['+x', file.path])).exitCode, 0);
        }
        final ci =
            loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
        final commands =
            (ci['flutter-coverage']['script'] as YamlList).join('\n');
        final result = await Process.run('bash', ['-euc', commands],
            workingDirectory: project.path,
            environment: {
              'PATH': '${bin.path}:${Platform.environment['PATH']}',
              'MSX_BUNDLER_VERSION': 'test',
            });
        expect(result.exitCode, testExit != 0 ? testExit : reportExit,
            reason: '${result.stderr}');
        expect(result.stdout, contains('CLEANED\nTEST_RUN'));
        expect(result.stdout, contains('JUNIT_RUN'));
        expect(result.stdout.toString().contains('REPORT_RUN'), testExit == 0);
        expect(commands, isNot(contains('ci_coverage_baseline.py emit')));
      });
    }
  }
}
