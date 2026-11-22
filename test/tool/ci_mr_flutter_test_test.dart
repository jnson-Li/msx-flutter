import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final script = File('tool/ci_mr_flutter_test.py').absolute.path;
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  late Directory root;
  late Directory state;

  setUp(() {
    root = Directory.systemTemp.createTempSync('mr-flutter-test-');
    state = Directory('${root.path}/state');
    File('.gitlab-ci.yml').copySync('${root.path}/source.yml');
  });
  tearDown(() => root.deleteSync(recursive: true));

  File output([String slot = 'primary']) =>
      File('${root.path}/$slot/build/ci/mr-flutter-test.yml');
  List<File> records() => state.existsSync()
      ? state
          .listSync(recursive: true)
          .whereType<File>()
          .where((file) => file.path.endsWith('.json'))
          .toList()
      : [];
  Map<String, dynamic> config([String slot = 'primary']) =>
      jsonDecode(output(slot).readAsStringSync()) as Map<String, dynamic>;
  String mode([String slot = 'primary']) =>
      config(slot)['flutter-test']['rules'][0]['when'] as String;

  // 执行真实 CLI 与文件锁；所有持久目录和工作槽均在测试临时目录中，
  // 不访问网络、不读取本机默认状态，也不要求任何 GitLab Token。
  Future<ProcessResult> run(
      {String slot = 'primary',
      Map<String, String> environment = const {},
      List<String> arguments = const [],
      bool throughAnalyze = false,
      int analyzeStatus = 0}) async {
    final checkout = Directory('${root.path}/$slot')
      ..createSync(recursive: true);
    File('${root.path}/source.yml').copySync('${checkout.path}/.gitlab-ci.yml');
    // 执行真实 analyze 脚本链，仅用替身隔离 Flutter 静态分析，持久记录仍由真实 CLI 生成。
    final bin = Directory('${checkout.path}/bin');
    if (throughAnalyze) {
      bin.createSync();
      final fvm = File('${bin.path}/fvm')
        ..writeAsStringSync(
            '#!/bin/sh\necho ANALYZE_RAN > analyze-called\nexit $analyzeStatus\n');
      expect((await Process.run('chmod', ['+x', fvm.path])).exitCode, 0);
    }
    return Process.run(
        throughAnalyze ? 'bash' : 'python3',
        throughAnalyze
            ? ['-euc', (ci['flutter-analyze']['script'] as YamlList).join('\n')]
            : [script, ...arguments],
        workingDirectory: checkout.path,
        environment: {
          'CI_PIPELINE_SOURCE': 'merge_request_event',
          'CI_PROJECT_ID': '445',
          'CI_MERGE_REQUEST_PROJECT_ID': '445',
          'CI_MERGE_REQUEST_IID': '12',
          'CI_PIPELINE_ID': '500',
          'CI_SERVER_URL': 'https://gitlab.invalid',
          'CI_PROJECT_DIR': checkout.path,
          'MSX_MR_TEST_STATE_ROOT': state.path,
          'MSX_MR_PIPELINE_READ_TOKEN': '',
          'CI_API_V4_URL': '',
          if (throughAnalyze)
            'PATH': '${bin.path}:${Platform.environment['PATH']}',
          ...environment,
        });
  }

  void passed(ProcessResult result) =>
      expect(result.exitCode, 0, reason: '${result.stderr}');

  Future<ProcessResult> runTest({
    String parentPipeline = '500',
    int testStatus = 0,
    Map<String, String> environment = const {},
  }) async {
    final checkout = Directory.systemTemp.createTempSync('mr-flutter-child-');
    try {
      final tool = Directory('${checkout.path}/tool')..createSync();
      File(script).copySync('${tool.path}/ci_mr_flutter_test.py');
      final scripts = Directory('${checkout.path}/scripts')..createSync();
      File('${scripts.path}/run_ci_logged.sh')
          .writeAsStringSync('exit $testStatus\n');
      return await Process.run(
          'bash', ['-euc', (ci['flutter-test']['script'] as YamlList).join('\n')],
          workingDirectory: checkout.path,
          environment: {
            'CI_PIPELINE_SOURCE': 'parent_pipeline',
            'CI_PROJECT_ID': '445',
            'CI_MERGE_REQUEST_PROJECT_ID': '445',
            'CI_MERGE_REQUEST_IID': '12',
            'CI_PIPELINE_ID': '700',
            'MSX_BUNDLER_VERSION': '2.4.0',
            'MSX_MR_TEST_PARENT_PIPELINE_ID': parentPipeline,
            'CI_SERVER_URL': 'https://gitlab.invalid',
            'CI_PROJECT_DIR': checkout.path,
            'MSX_MR_TEST_STATE_ROOT': state.path,
            ...environment,
          });
    } finally {
      checkout.deleteSync(recursive: true);
    }
  }

  test('首次单测失败后下一条分析通过仍自动，单测成功后才可选手动', () async {
    passed(await run());
    expect(mode(), 'on_success');
    expect((await runTest(testStatus: 42)).exitCode, 42);
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'on_success');
    expect(records(), isEmpty);
    final childVariables = Map<String, String>.from(
        config()['flutter-test']['variables'] as Map);
    passed(await runTest(environment: childVariables));
    expect(jsonDecode(records().single.readAsStringSync()),
        containsPair('pipeline', 501));
    passed(await run(environment: {'CI_PIPELINE_ID': '502'}));
    expect(mode(), 'manual');
  });

  test('只有 MR 单测任务失败时才尝试发送 Lark 通知', () async {
    final afterScript =
        (ci['flutter-test']['after_script'] as YamlList).single as String;
    expect(ci['flutter-coverage']['after_script'], isNull);
    File('${root.path}/sitecustomize.py').writeAsStringSync('''
import io
import json
import os
import urllib.request

def mock_urlopen(request, *, timeout):
    assert request.full_url == 'https://lark.invalid/hook'
    assert request.get_method() == 'POST'
    assert timeout == 10
    print(json.loads(request.data)['content']['text'])
    if os.environ['MOCK_LARK_RESPONSE'] == 'offline':
        raise OSError('private webhook details')
    return io.StringIO(os.environ['MOCK_LARK_RESPONSE'])

urllib.request.urlopen = mock_urlopen
''');

    Future<String> notify(String status,
        {String response = '{"code":0}',
        String webhook = 'https://lark.invalid/hook'}) async {
      final result = await Process.run('bash', ['-euc', afterScript],
          workingDirectory: root.path,
          environment: {
            'PYTHONPATH': root.path,
            'MOCK_LARK_RESPONSE': response,
            'CI_JOB_STATUS': status,
            'LARK_FLUTTER_TEST_WEBHOOK': webhook,
            'CI_PROJECT_PATH': 'team/flutter',
            'CI_COMMIT_REF_NAME': 'feature/test',
            'CI_JOB_URL': 'https://gitlab.invalid/-/jobs/42',
          });
      passed(result);
      expect(result.stderr, isEmpty);
      return result.stdout as String;
    }

    expect(await notify('success'), isEmpty);
    expect(await notify('canceled'), isEmpty);
    expect(await notify('failed', webhook: ''),
        contains('缺少 LARK_FLUTTER_TEST_WEBHOOK'));
    final sent = await notify('failed');
    expect(sent, contains('项目：team/flutter'));
    expect(sent, contains('分支：feature/test'));
    expect(sent, contains('任务日志：https://gitlab.invalid/-/jobs/42'));
    expect(sent, contains('Lark 通知已发送'));
    expect(await notify('failed', response: '{"code":1}'),
        contains('Lark 机器人未确认通知成功'));
    final offline = await notify('failed', response: 'offline');
    expect(offline, contains('Lark 通知发送失败（OSError）'));
    expect(offline, isNot(contains('private webhook details')));
  });

  test('无 Token 首次自动执行并持久记录，后续可选手动且不覆盖首次记录', () async {
    passed(await run());
    passed(await runTest());
    expect(mode(), 'on_success');
    expect(config()['flutter-test']['rules'][0]['allow_failure'], isFalse);
    final marker = records().single;
    final original = marker.readAsStringSync();
    expect(jsonDecode(original)['pipeline'], 500);
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'manual');
    expect(config()['flutter-test']['rules'][0]['allow_failure'], isTrue);
    passed(await runTest(parentPipeline: '501'));
    expect(marker.readAsStringSync(), original);
  });

  test('analyze 内生成首次自动和后续手动配置，不再创建独立配置任务', () async {
    // 临时检出复制真实生成器，验证 YAML 命令而不是直接调用工具的替代路径。
    for (final slot in ['primary', 'later']) {
      final tool = Directory('${root.path}/$slot/tool')
        ..createSync(recursive: true);
      File(script).copySync('${tool.path}/ci_mr_flutter_test.py');
    }
    passed(await run(throughAnalyze: true));
    passed(await runTest());
    expect(mode(), 'on_success');
    expect(File('${root.path}/primary/analyze-called').existsSync(), isTrue);
    passed(await run(
        slot: 'later',
        throughAnalyze: true,
        environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode('later'), 'manual');
    expect(ci.containsKey('flutter-test-mr-config'), isFalse);
    expect(records(), hasLength(1));
  });

  test('分析失败保留退出码，下一条分析成功的流水线仍自动测试', () async {
    final tool = Directory('${root.path}/primary/tool')
      ..createSync(recursive: true);
    File(script).copySync('${tool.path}/ci_mr_flutter_test.py');
    final result = await run(throughAnalyze: true, analyzeStatus: 42);
    expect(result.exitCode, 42);
    expect(output().existsSync(), isFalse);
    expect(records(), isEmpty);
    expect(ci['flutter-analyze']['artifacts']['when'], 'on_success');
    expect(ci['flutter-test-mr']['needs'], ['flutter-analyze']);
    passed(await run(
        throughAnalyze: true, environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'on_success');
    expect(records(), isEmpty);
  });

  test('分析通过后配置生成失败仍使任务失败，且不消耗首次资格', () async {
    final tool = Directory('${root.path}/primary/tool')
      ..createSync(recursive: true);
    File(script).copySync('${tool.path}/ci_mr_flutter_test.py');
    final blocked = File('${root.path}/blocked')..writeAsStringSync('file');
    final result = await run(
        throughAnalyze: true,
        environment: {'MSX_MR_TEST_STATE_ROOT': blocked.path});
    expect(result.exitCode, 1);
    expect(File('${root.path}/primary/analyze-called').existsSync(), isTrue);
    expect(records(), isEmpty);
    expect(output().existsSync(), isFalse);
  });

  test('重新生成同一流水线的配置也以成功记录为准', () async {
    passed(await run());
    passed(await run());
    expect(mode(), 'on_success');
    passed(await runTest());
    passed(await run());
    expect(mode(), 'manual');
  });

  test('父任务用 mirror 传递状态，首次测试仍必跑而后续手动保持可选', () async {
    // depend 会将仅含可选手动任务的 Skipped 子流水线误报为失败；不能用全局忽略失败绕过。
    final bridge = ci['flutter-test-mr'];
    expect(bridge['trigger']['strategy'], 'mirror');
    expect(bridge['allow_failure'], isNot(true));
    passed(await run());
    passed(await runTest());
    expect(mode(), 'on_success');
    expect(config()['flutter-test']['rules'][0]['allow_failure'], isFalse);
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'manual');
    expect(config()['flutter-test']['rules'][0]['allow_failure'], isTrue);
    expect(bridge['needs'], ['flutter-analyze']);
    expect(bridge['trigger']['include'][0]['job'], 'flutter-analyze');
  });

  test('后续手动子流水线有轻量自动任务，避免所有任务未运行而进入 Skipped', () async {
    passed(await run());
    passed(await runTest());
    expect(config().containsKey('flutter-test-ready'), isFalse);
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    final ready = config()['flutter-test-ready'] as Map<String, dynamic>;
    expect(ready['stage'], 'check');
    expect(ready['rules'], [
      {'if': r'$CI_PIPELINE_SOURCE == "parent_pipeline"', 'when': 'on_success'},
      {'when': 'never'},
    ]);
    expect(ready['allow_failure'], isFalse);
    expect(ready['inherit'], {'default': false});
    expect(ready['tags'], ci['.flutter_check']['tags']);
    expect(ready['variables'], {'GIT_STRATEGY': 'none'});
    expect(ready['needs'], isEmpty);
    expect(ready['dependencies'], isEmpty);
    expect(ready.containsKey('extends'), isFalse);
    expect(ready.containsKey('trigger'), isFalse);
    final result = await Process.run(
        'bash', ['-euc', (ready['script'] as List).join('\n')],
        workingDirectory: root.path);
    passed(result);
    expect(result.stdout, contains('optional manual'));
    expect(mode(), 'manual');
    expect(config()['flutter-test']['rules'][0]['allow_failure'], isTrue);
    expect(records(), hasLength(1));
    expect(jsonDecode(records().single.readAsStringSync())['pipeline'], 500);
  });

  test('配置已生成但测试没有跑完或被取消时，下一条流水线仍自动测试', () async {
    passed(await run());
    expect(records(), isEmpty);
    passed(await run(slot: 'later', environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode('later'), 'on_success');
  });

  test('旧版认领记录不能跳过测试，成功后原地升级', () async {
    passed(await runTest());
    final marker = records().single;
    final legacy = jsonDecode(marker.readAsStringSync()) as Map<String, dynamic>;
    legacy.remove('test_passed');
    marker.writeAsStringSync(jsonEncode(legacy));
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'on_success');
    expect(jsonDecode(marker.readAsStringSync()), legacy);
    passed(await runTest(parentPipeline: '501'));
    expect(jsonDecode(marker.readAsStringSync()),
        {...legacy, 'pipeline': 501, 'test_passed': true});
    passed(await run(environment: {'CI_PIPELINE_ID': '502'}));
    expect(mode(), 'manual');
  });

  test('测试成功但写入状态失败时，测试任务明确失败', () async {
    final blocked = File('${root.path}/blocked')..writeAsStringSync('file');
    final result = await runTest(
        environment: {'MSX_MR_TEST_STATE_ROOT': blocked.path});
    expect(result.exitCode, 1);
    expect(result.stderr, contains('State/configuration operation failed'));
    expect(records(), isEmpty);
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'on_success');
  });

  test('不同工作槽共享记录，删除检出目录不影响持久状态', () async {
    passed(await run());
    passed(await runTest());
    Directory('${root.path}/primary').deleteSync(recursive: true);
    passed(
        await run(slot: 'other-slot', environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode('other-slot'), 'manual');
    expect(records(), hasLength(1));
  });

  test('并发分析无成功记录时皆自动，多进程完成后只保留一条成功记录', () async {
    final results = await Future.wait(List.generate(
        8,
        (index) => run(
            slot: 'slot-$index',
            environment: {'CI_PIPELINE_ID': '${500 + index}'})));
    for (final result in results) {
      passed(result);
    }
    expect(List.generate(8, (index) => mode('slot-$index')),
        everyElement('on_success'));
    expect(records(), isEmpty);
    final successes = await Future.wait(List.generate(
        8, (index) => runTest(parentPipeline: '${500 + index}')));
    for (final result in successes) {
      passed(result);
    }
    final record = jsonDecode(records().single.readAsStringSync()) as Map;
    expect(record['pipeline'], inInclusiveRange(500, 507));
    expect(record['test_passed'], isTrue);
    expect(state.listSync(recursive: true).whereType<File>(), hasLength(2));
    passed(await run(environment: {'CI_PIPELINE_ID': '508'}));
    expect(mode(), 'manual');
  });

  for (final env in [
    {'CI_MERGE_REQUEST_IID': '13'},
    {'CI_PROJECT_ID': '446', 'CI_MERGE_REQUEST_PROJECT_ID': '446'},
    {'CI_SERVER_URL': 'https://another-gitlab.invalid'},
  ]) {
    test('按实例、项目、MR 隔离成功记录：${env.keys}', () async {
      passed(await runTest());
      passed(await run(environment: {...env, 'CI_PIPELINE_ID': '501'}));
      expect(mode(), 'on_success');
      passed(await runTest(parentPipeline: '501', environment: env));
      expect(records(), hasLength(2));
    });
  }

  for (final content in ['broken', '{}', '{"version":true}', 'x' * 4097]) {
    test('损坏记录不静默重置或改为手动：length=${content.length}', () async {
      passed(await runTest());
      final marker = records().single..writeAsStringSync(content);
      final result = await run(environment: {'CI_PIPELINE_ID': '501'});
      expect(result.exitCode, 1);
      expect(output().existsSync(), isFalse);
      expect(marker.readAsStringSync(), content);
    });
  }

  test('其他 MR 的记录不能复制成当前记录来跳过首次', () async {
    passed(await run());
    passed(await runTest());
    final marker = records().single;
    final data = jsonDecode(marker.readAsStringSync()) as Map<String, dynamic>;
    data['mr'] = 13;
    marker.writeAsStringSync(jsonEncode(data));
    expect((await run()).exitCode, 1);
    expect(output().existsSync(), isFalse);
  });

  for (final invalid in ['relative-state', '']) {
    test('状态目录必须是检出目录外的绝对路径：$invalid', () async {
      final result =
          await run(environment: {'MSX_MR_TEST_STATE_ROOT': invalid});
      expect(result.exitCode, 1);
      expect(records(), isEmpty);
    });
  }

  test('状态目录禁止放在检出目录内，包括经符号链接解析后的路径', () async {
    final checkout = Directory('${root.path}/primary')..createSync();
    final link = Link('${root.path}/checkout-link')..createSync(checkout.path);
    for (final path in [
      checkout.path,
      '${checkout.path}/state',
      '${link.path}/state'
    ]) {
      final result = await run(environment: {'MSX_MR_TEST_STATE_ROOT': path});
      expect(result.exitCode, 1);
      expect(output().existsSync(), isFalse);
    }
  });

  test('存储目录不可用时失败并清除旧子流水线配置，不吞掉错误', () async {
    passed(await run());
    final blocked = File('${root.path}/blocked')..writeAsStringSync('file');
    final result =
        await run(environment: {'MSX_MR_TEST_STATE_ROOT': blocked.path});
    expect(result.exitCode, 1);
    expect(output().existsSync(), isFalse);
    expect(result.stderr, contains('State/configuration operation failed'));
  });

  test('非法 CI 配置不消耗首次资格，修复后仍自动执行', () async {
    final source = File('${root.path}/source.yml');
    final original = source.readAsStringSync();
    source.writeAsStringSync('"unsupported job":\n  script: exit 1\n');
    expect((await run()).exitCode, 1);
    expect(records(), isEmpty);
    source.writeAsStringSync(original);
    passed(await run());
    expect(mode(), 'on_success');
  });

  test('输出创建失败时不消耗首次资格', () async {
    final blocked = File('${root.path}/blocked')..writeAsStringSync('file');
    final result =
        await run(arguments: ['--output', '${blocked.path}/child.yml']);
    expect(result.exitCode, 1);
    expect(records(), isEmpty);
  });

  test('清理持久目录后会重新视为首次，正常流程不自动清理', () async {
    passed(await run());
    passed(await runTest());
    state.deleteSync(recursive: true);
    passed(await run(environment: {'CI_PIPELINE_ID': '501'}));
    expect(mode(), 'on_success');
  });

  for (final env in [
    {'CI_PIPELINE_ID': 'invalid'},
    {'CI_PROJECT_ID': '444'},
    {'CI_MERGE_REQUEST_IID': '../12'},
    {'CI_PIPELINE_SOURCE': 'schedule'},
    {'CI_SERVER_URL': ''},
  ]) {
    test('非法或 fork 上下文不创建记录：${env.keys}', () async {
      expect((await run(environment: env)).exitCode, 1);
      expect(output().existsSync(), isFalse);
      expect(records(), isEmpty);
    });
  }

  for (final env in [
    {'CI_PIPELINE_SOURCE': 'merge_request_event'},
    {'MSX_MR_TEST_PARENT_PIPELINE_ID': ''},
    {'CI_MERGE_REQUEST_PROJECT_ID': '444'},
  ]) {
    test('非同项目 MR 子流水线上下文不能写入成功记录：${env.keys}', () async {
      expect((await runTest(environment: env)).exitCode, 1);
      expect(records(), isEmpty);
    });
  }

  test('子流水线只启用测试，保留报告和触发策略，不递归或启动打包', () async {
    passed(await run());
    final child = config();
    expect(child['include'], [
      {'local': '/.gitlab-ci.yml'}
    ]);
    expect(child['workflow']['rules'][0]['if'],
        r'$CI_PIPELINE_SOURCE == "parent_pipeline"');
    // 用真实 YAML 的任务清单交叉验证顶层扫描，防止漏关打包或递归触发任务。
    for (final entry in ci.entries) {
      final name = entry.key as String;
      if (name.startsWith('.') || entry.value is! YamlMap) continue;
      if (entry.value['script'] == null && entry.value['trigger'] == null) {
        continue;
      }
      if (name == 'flutter-test') continue;
      expect(
          child[name]['rules'],
          [
            {'when': 'never'}
          ],
          reason: name);
    }
    expect(child['flutter-test']['variables'],
        {'MSX_MR_TEST_PARENT_PIPELINE_ID': '500'});
    final generator = ci['flutter-analyze'];
    final bridge = ci['flutter-test-mr'];
    for (final job in [generator, bridge]) {
      final template = job['extends'] == null ? job : ci[job['extends']];
      final rules = job['rules'] ?? template['rules'];
      expect(rules[0]['if'], r'$CI_PIPELINE_SOURCE == "merge_request_event"');
      expect(rules.last['when'], 'never');
      expect(job['interruptible'] ?? template['interruptible'], isTrue);
      expect(job['allow_failure'], isNot(true));
    }
    expect(bridge['needs'], ['flutter-analyze']);
    expect(bridge['trigger']['strategy'], 'mirror');
    expect(bridge['trigger']['include'][0]['job'], 'flutter-analyze');
    expect(generator['artifacts']['paths'], ['build/ci/mr-flutter-test.yml']);
    expect(generator['script'], [
      'fvm flutter analyze --no-fatal-warnings --no-fatal-infos',
      'python3 tool/ci_mr_flutter_test.py',
    ]);
  });
}
