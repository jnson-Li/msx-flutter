import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final converter = File('tool/flutter_test_junit.py').absolute;
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('flutter-junit-');
  });
  tearDown(() => root.delete(recursive: true));

  Map<String, dynamic> start(int id, String name, {int suite = 0}) => {
        'type': 'testStart',
        'time': 10,
        'test': {'id': id, 'name': name, 'suiteID': suite},
      };
  Map<String, dynamic> done(int id,
          {String result = 'success',
          bool hidden = false,
          bool skip = false}) =>
      {
        'type': 'testDone',
        'testID': id,
        'time': 1010,
        'result': result,
        'hidden': hidden,
        'skipped': skip,
      };
  Future<File> input(List<Map<String, dynamic>> events) async =>
      File('${root.path}/events.json')
        ..writeAsStringSync(events.map(jsonEncode).join('\n'));
  Future<ProcessResult> run(File source) => Process.run(
      'python3', [converter.path, source.path, '${root.path}/junit.xml']);
  // 使用 Python 标准库独立解析实际 XML，无需为 CI 工具增加 Dart 依赖。
  Map<String, dynamic> report({bool coverage = false}) {
    final path = '${root.path}/${coverage ? 'coverage/' : ''}junit.xml';
    final result = Process.runSync('python3', [
      '-c',
      r"""
import json, sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
print(json.dumps(dict(root.attrib, cases=[dict(c.attrib,
  failure=c.findtext('failure'), error=c.find('error') is not None)
  for c in root.iter('testcase')])))
""",
      path
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout as String) as Map<String, dynamic>;
  }

  test('并发事件保留通过、失败、跳过、中文及 XML 转义，不统计成功加载器', () async {
    final source = await input([
      {
        'type': 'suite',
        'suite': {'id': 0, 'path': 'test/a_test.dart'}
      },
      start(0, 'loading'),
      done(0, hidden: true),
      start(1, '中文 <通过>'),
      start(2, '失败 & 错误'),
      start(3, '跳过'),
      {
        'type': 'error',
        'testID': 2,
        'error': 'expected <2> & 3\u0001',
        'stackTrace': 'fixture stack'
      },
      done(3, skip: true),
      done(1),
      done(2, result: 'failure'),
      {'type': 'done', 'success': false},
    ]);
    expect((await run(source)).exitCode, 1);
    final xml = report();
    expect(xml['tests'], '3');
    expect(xml['failures'], '1');
    expect(xml['skipped'], '1');
    final cases = xml['cases'] as List;
    expect(cases.first['name'], '中文 <通过>');
    expect(cases.first['time'], '1.0');
    expect(cases[1]['failure'], 'expected <2> & 3\nfixture stack');
  });

  test('同文件重名用例仍保留，跨文件同名按 classname 区分', () async {
    final source = await input([
      {
        'type': 'suite',
        'suite': {'id': 0, 'path': 'test/a_test.dart'}
      },
      {
        'type': 'suite',
        'suite': {'id': 1, 'path': 'test/b_test.dart'}
      },
      start(1, 'same'),
      done(1),
      start(2, 'same'),
      done(2),
      start(3, 'same', suite: 1),
      done(3),
      {'type': 'done', 'success': true},
    ]);
    expect((await run(source)).exitCode, 0);
    final cases = report()['cases'] as List;
    expect(cases, hasLength(3));
    expect(cases.map((c) => '${c['classname']}:${c['name']}').toSet(),
        hasLength(3));
  });

  test('隐藏的编译失败仍计入失败报告', () async {
    final source = await input([
      start(1, 'loading test/broken.dart'),
      {'type': 'error', 'testID': 1, 'error': 'compile failed'},
      done(1, hidden: true, result: 'error'),
      {'type': 'done', 'success': false},
    ]);
    expect((await run(source)).exitCode, 1);
    expect(report()['failures'], '1');
  });

  for (final content in [
    '',
    'not json',
    '{"type":"done","success":false}',
    '{"type":"testStart","test":{"id":1,"name":"pending"}}'
  ]) {
    test('不完整或损坏事件生成错误报告，不能误报全过: $content', () async {
      final source = File('${root.path}/events.json')
        ..writeAsStringSync(content);
      expect((await run(source)).exitCode, 1);
      expect((report()['cases'] as List).where((c) => c['error'] == true),
          isNotEmpty);
    });
  }

  // 执行 CI 的真实脚本块：只替换 Flutter 命令，使用真实转换器验证退出码及失败报告。
  for (final jobName in ['flutter-test', 'flutter-coverage']) {
    for (final status in [0, 42]) {
      test('$jobName 同次运行生成报告并保留测试退出码 $status', () async {
        final source = await input([
          start(1, 'fixture'),
          done(1, result: status == 0 ? 'success' : 'failure'),
          {'type': 'done', 'success': status == 0},
        ]);
        await Directory('${root.path}/tool').create();
        await converter.copy('${root.path}/tool/flutter_test_junit.py');
        final bin = await Directory('${root.path}/bin').create();
        final bundle = File('${bin.path}/bundle');
        await bundle.writeAsString(
          '#!/bin/sh\ncp "${source.path}" coverage/flutter-tests.json\nexit $status\n',
        );
        await Process.run('chmod', ['+x', bundle.path]);
        final script = (ci[jobName]['script'] as YamlList)[1] as String;
        final result = await Process.run(
          'bash',
          ['-euc', script],
          workingDirectory: root.path,
          environment: {
            'PATH': '${bin.path}:${Platform.environment['PATH']}',
            'MSX_BUNDLER_VERSION': 'fixture',
          },
        );
        expect(result.exitCode, status, reason: '${result.stderr}');
        final xml = report(coverage: true);
        expect(xml['tests'], '1');
        expect(xml['failures'], status == 0 ? '0' : '1');
      });
    }

    test('$jobName 测试成功但事件报告缺失时仍失败并生成错误报告', () async {
      await Directory('${root.path}/tool').create();
      await converter.copy('${root.path}/tool/flutter_test_junit.py');
      final bin = await Directory('${root.path}/bin').create();
      final bundle = File('${bin.path}/bundle');
      await bundle.writeAsString('#!/bin/sh\nexit 0\n');
      await Process.run('chmod', ['+x', bundle.path]);
      final script = (ci[jobName]['script'] as YamlList)[1] as String;
      final result = await Process.run(
        'bash',
        ['-euc', script],
        workingDirectory: root.path,
        environment: {
          'PATH': '${bin.path}:${Platform.environment['PATH']}',
          'MSX_BUNDLER_VERSION': 'fixture',
        },
      );
      expect(result.exitCode, 1, reason: '${result.stderr}');
      final xml = report(coverage: true);
      expect(xml['errors'], '1');
      expect((xml['cases'] as List).single['error'], isTrue);
    });
  }

  test('两类任务共享报告和单次测试命令，触发及缓存策略保持独立', () {
    final regular = ci['flutter-test'];
    final scheduled = ci['flutter-coverage'];
    expect(scheduled['rules'][0]['if'], r'$CI_PIPELINE_SOURCE == "schedule"');
    expect(
      regular['rules'][0]['if'],
      r'$CI_PIPELINE_SOURCE == "push" && $CI_COMMIT_BRANCH == "main_qa"',
    );
    expect(scheduled['cache']['paths'], ['.ci-test-cache/']);
    expect(regular['cache'], isNull);
    expect(regular['artifacts'], scheduled['artifacts']);
    expect(regular['script'][1], scheduled['script'][1]);
    for (final job in [regular, scheduled]) {
      expect(job['artifacts']['reports']['junit'], 'coverage/junit.xml');
      expect(job['artifacts']['when'], 'always');
      expect(job['artifacts']['expire_in'], '14 days');
      expect(job['artifacts']['paths'], contains('coverage/单测覆盖率报告.md'));
      expect(
        job['artifacts']['reports']['coverage_report']['coverage_format'],
        'cobertura',
      );
      expect(job['script'].toString(), contains('file-reporter'));
    }
  });
}
