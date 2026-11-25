import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 按团队当前要求暂停门禁用例；保留注册代码，显式手工复跑时再开启。
  // RUN_COVERAGE_GATE_TESTS=1 fvm flutter test test/tool/new_file_coverage_gate_test.dart
  group('新增文件覆盖率门禁（已暂停）', _registerGateTests,
      skip: Platform.environment['RUN_COVERAGE_GATE_TESTS'] == '1'
          ? false
          : '已暂停 Git/CI 的 15% 门禁及对应测试，仅保留全量覆盖率报告');
}

void _registerGateTests() {
  final tools = Directory('tool').absolute.path;
  final dart = File('.fvm/flutter_sdk/bin/dart').resolveSymbolicLinksSync();
  final packages = File('.dart_tool/package_config.json').absolute.path;
  late Directory root;
  late String base;

  Future<String> git(List<String> args) async {
    final result = await Process.run('git', args, workingDirectory: root.path);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return result.stdout.toString().trim();
  }

  Future<void> write(String name, String text) async {
    final file = File('${root.path}/$name');
    await file.parent.create(recursive: true);
    await file.writeAsString(text);
  }

  Future<void> commit() => git([
        '-c',
        'user.name=Coverage Fixture',
        '-c',
        'user.email=fixture@example.invalid',
        'commit',
        '-qm',
        'fixture'
      ]).then((_) {});

  // 每例使用真实的临时 Git 仓库；仅替换 Flutter 执行器，验证暂存区和报告校验链路。
  setUp(() async {
    root = await Directory.systemTemp.createTemp('coverage-gate-');
    await git(['init', '-q']);
    await git(['config', 'core.hooksPath', '${root.path}/fixture-hooks']);
    await write('.gitignore', '.dart_tool/\ncoverage/\nbin/\n');
    await write('lib/old.dart', 'void old() {}\n');
    for (final name in [
      'check_new_file_coverage.py',
      'classify_coverage_sources.dart',
      'coverage_report.py',
      'coverage_exclusions.txt'
    ]) {
      await File('$tools/$name').copy('${root.path}/$name');
      await Directory('${root.path}/tool').create();
      await File('${root.path}/$name').rename('${root.path}/tool/$name');
    }
    await git(['add', '.']);
    await commit();
    base = await git(['rev-parse', 'HEAD']);
    await write(
        'bin/fvm',
        '#!/bin/sh\n'
            'if [ "\$1" = dart ]; then\n'
            '  case "\${CLASSIFIER_MODE:-}" in\n'
            '    fail) exit 3 ;;\n'
            '    invalid) echo invalid; exit 0 ;;\n'
            '    missing) echo "{}"; exit 0 ;;\n'
            '  esac\n'
            '  shift\n  shift\n'
            '  exec "$dart" --packages="$packages" "\$@"\n'
            'fi\n'
            'exec python3 "${root.path}/bin/runner.py" "\$@"\n');
    await write('bin/runner.py', r'''
import json,os,sys
from pathlib import Path
assert sys.argv[1:4] == ['flutter','test','--coverage']
path = Path(next(v.split('=',1)[1] for v in sys.argv if v.startswith('--coverage-path=')))
Path('.dart_tool').mkdir(exist_ok=True)
Path('.dart_tool/executed').write_text('yes')
Path('.dart_tool/command.json').write_text(json.dumps(sys.argv[1:]))
mode = os.environ.get('GATE_SCENARIO', '')
target = os.environ.get('GATE_TARGET', 'lib/new.dart')
total = int(os.environ.get('GATE_TOTAL', '20'))
hits = int(os.environ.get('GATE_HITS', '3'))
if mode != 'missing':
    entries = json.loads(os.environ.get('GATE_RECORDS', 'null'))
    if entries is None: entries = {target: {'total': total, 'hits': hits}}
    path.write_text(''.join('SF:' + name + '\n' + ''.join(f'DA:{i+1},{int(i<values["hits"])}\n' for i in range(values['total'])) + 'end_of_record\n' for name,values in entries.items()))
if mode == 'mutate': Path(target).write_text('changed during test')
if mode == 'fail': sys.exit(3)
''');
    final chmod = await Process.run('chmod', ['+x', '${root.path}/bin/fvm']);
    expect(chmod.exitCode, 0);
  });
  tearDown(() => root.delete(recursive: true));

  Future<void> add(
      {String path = 'lib/new.dart',
      bool withTest = true,
      String source = 'void sample() {}\n'}) async {
    await write(path, source);
    await git(['add', path]);
    if (withTest) {
      final test = 'test/${path.substring(4, path.length - 5)}_test.dart';
      await write(test, 'void main() {}\n');
      await git(['add', test]);
    }
  }

  Future<ProcessResult> gate(
          {bool ci = false, Map<String, String> env = const {}}) =>
      Process.run(
          'python3', ['tool/check_new_file_coverage.py', if (ci) '--ci'],
          workingDirectory: root.path,
          environment: {
            'PATH': '${root.path}/bin:${Platform.environment['PATH']}',
            'CI_MERGE_REQUEST_DIFF_BASE_SHA': base,
            ...env,
          });

  test('恰好 15% 放行，已有高覆盖率报告不替代本次测试', () async {
    await add();
    await write('coverage/lcov.raw.info', 'stale report');
    final result = await gate();
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('3/20 = 15.00%'));
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isTrue);
  });

  Future<List<dynamic>> command() async => jsonDecode(
          await File('${root.path}/.dart_tool/command.json').readAsString())
      as List<dynamic>;

  test('本地只运行同路径对应测试', () async {
    await add(path: 'lib/feature/new.dart');
    final result = await gate(env: {'GATE_TARGET': 'lib/feature/new.dart'});
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect((await command()).where((v) => v.toString().endsWith('_test.dart')),
        ['test/feature/new_test.dart']);
  });

  test('共享测试显式映射去重并替代默认路径', () async {
    await add(withTest: false);
    await add(path: 'lib/second.dart', withTest: false);
    await write('test/shared_test.dart', 'void main() {}\n');
    await write(
        'tool/coverage_test_mapping.json',
        jsonEncode({
          'lib/new.dart': ['test/shared_test.dart'],
          'lib/second.dart': ['test/shared_test.dart'],
        }));
    await git(['add', 'test', 'tool']);
    await gate();
    expect((await command()).where((v) => v.toString().endsWith('_test.dart')),
        ['test/shared_test.dart']);
  });

  test('找不到对应测试时在运行前拦截', () async {
    await add(withTest: false);
    final result = await gate();
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('找不到有效对应测试'));
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
  });

  for (final source in [
    "export 'old.dart';",
    'enum Kind { first, second }',
    'abstract class Contract { void refresh(); }',
    'class Params { final String id; const Params(this.id); }',
    'const label = "class Fake { int value() => 1; }";',
    '// class Removed { void run() {} }',
  ]) {
    test('纯声明无须对应测试即可豁免：$source', () async {
      await add(source: source, withTest: false);
      final result = await gate();
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains('豁免纯声明文件：lib/new.dart'));
      expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
    });
  }

  test('声明文件混入方法实现后必须检查 15%，不能按 Model 类名豁免', () async {
    await add(source: 'class Model { int value() => 1; }');
    final result = await gate(env: {'GATE_HITS': '2'});
    expect(result.exitCode, isNot(0));
    expect(result.stdout, contains('2/20 = 10.00%'));
    expect(result.stdout, isNot(contains('豁免纯声明')));
  });

  test('语法不完整时告警跳过，不要求对应测试', () async {
    await add(source: 'class Broken {', withTest: false);
    final result = await gate();
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('无法解析或分类 lib/new.dart'));
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
  });

  for (final mode in ['fail', 'invalid', 'missing']) {
    test('分类工具异常告警跳过：$mode', () async {
      await add(withTest: false);
      final result = await gate(env: {'CLASSIFIER_MODE': mode});
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains('按前期规则跳过覆盖率门禁'));
      expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
    });
  }

  test('一个文件解析失败不跳过其他逻辑文件的检查', () async {
    await add(source: 'class Broken {', withTest: false);
    await add(path: 'lib/second.dart');
    final result =
        await gate(env: {'GATE_TARGET': 'lib/second.dart', 'GATE_HITS': '2'});
    expect(result.exitCode, isNot(0));
    expect(result.stdout, contains('无法解析或分类 lib/new.dart'));
    expect(result.stdout, contains('合并覆盖率：2/20 = 10.00%'));
  });

  for (final mapping in [
    [],
    {'lib/new.dart': []},
    {
      'lib/new.dart': ['test/../lib/new.dart']
    },
    {
      'lib/new.dart': ['test/missing_test.dart']
    },
    {'lib/new.dart': 'test/new_test.dart'},
  ]) {
    test('无效映射拦截：$mapping', () async {
      await add();
      await write('tool/coverage_test_mapping.json', jsonEncode(mapping));
      await git(['add', 'tool']);
      expect((await gate()).exitCode, isNot(0));
      expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
    });
  }

  test('已识别的逻辑文件缺少记录仍拦截，不从合并分母中丢弃', () async {
    await add();
    await add(path: 'lib/second.dart');
    final result = await gate(env: {'GATE_HITS': '20'});
    expect(result.exitCode, isNot(0));
    expect(result.stdout, contains('lib/second.dart: 缺少'));
  });

  // 合并使用总行数加权：允许个别文件低于 15%，但不能用小文件抬高简单平均。
  for (final scenario in [
    {
      'firstTotal': 100,
      'firstHits': 40,
      'secondTotal': 100,
      'secondHits': 0,
      'pass': true
    },
    {
      'firstTotal': 10,
      'firstHits': 10,
      'secondTotal': 90,
      'secondHits': 0,
      'pass': false
    },
    {
      'firstTotal': 100,
      'firstHits': 30,
      'secondTotal': 100,
      'secondHits': 0,
      'pass': true
    },
    {
      'firstTotal': 100,
      'firstHits': 29,
      'secondTotal': 100,
      'secondHits': 0,
      'pass': false
    },
  ]) {
    test('新增多文件合并覆盖率判断：$scenario', () async {
      await add();
      await add(path: 'lib/second.dart');
      final result = await gate(env: {
        'GATE_RECORDS': jsonEncode({
          'lib/new.dart': {
            'total': scenario['firstTotal'],
            'hits': scenario['firstHits']
          },
          'lib/second.dart': {
            'total': scenario['secondTotal'],
            'hits': scenario['secondHits']
          },
        })
      });
      expect(result.exitCode, scenario['pass'] == true ? 0 : isNot(0),
          reason: '${result.stderr}');
      expect(result.stdout, contains('合并覆盖率：'));
      expect(result.stdout, contains('lib/second.dart: 0/'));
    });
  }

  for (final env in [
    {'GATE_HITS': '2'},
    {'GATE_HITS': '149', 'GATE_TOTAL': '1000'},
    {'GATE_SCENARIO': 'missing'},
    {'GATE_TOTAL': '0'},
    {'GATE_SCENARIO': 'fail', 'GATE_HITS': '20'},
    {'GATE_SCENARIO': 'mutate'},
  ]) {
    test('低覆盖率、缺失/空报告、测试失败和运行中修改均阻断：$env', () async {
      await add();
      final result = await gate(env: env);
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('[Coverage] 检查失败'));
    });
  }

  for (final untracked in [true, false]) {
    test('未暂存源码或部分暂存时阻止执行，untracked=$untracked', () async {
      await add();
      await write(
          untracked ? 'lib/untracked.dart' : 'lib/new.dart', 'unstaged');
      final result = await gate();
      expect(result.exitCode, isNot(0));
      expect(result.stderr, contains('未暂存'));
      expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
    });
  }

  test('没有新增文件和纯生成文件不触发本地定向测试', () async {
    expect((await gate()).exitCode, 0);
    await add(path: 'lib/model.g.dart');
    await add(path: 'lib/l10n/generated/l10n.dart', withTest: false);
    expect((await gate()).exitCode, 0);
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isFalse);
  });

  test('重命名到新路径不能绕过门禁，兼容中文和空格路径', () async {
    const name = 'lib/新增 逻辑.dart';
    await git(['mv', 'lib/old.dart', name]);
    await write('test/新增 逻辑_test.dart', 'void main() {}\n');
    await git(['add', 'test/新增 逻辑_test.dart']);
    final result = await gate(env: {'GATE_TARGET': name, 'GATE_HITS': '2'});
    expect(result.exitCode, isNot(0));
    expect(result.stdout, contains(name));
  });

  test('CI 按 MR 基线复核已提交新增文件', () async {
    await add(withTest: false);
    await commit();
    final result = await gate(ci: true, env: {'GATE_HITS': '2'});
    expect(result.exitCode, isNot(0));
    expect(result.stdout, contains('lib/new.dart'));
    expect((await command()).where((v) => v.toString().endsWith('_test.dart')),
        isEmpty);
  });

  test('CI 即使新增文件都是纯声明，也继续运行全量测试', () async {
    await add(source: 'enum Kind { first, second }', withTest: false);
    await commit();
    final result = await gate(ci: true, env: {'GATE_TARGET': 'lib/old.dart'});
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('豁免纯声明文件：lib/new.dart'));
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isTrue);
    expect((await command()).where((v) => v.toString().endsWith('_test.dart')),
        isEmpty);
  });

  test('CI 同样按新增逻辑文件合并覆盖率放行', () async {
    await add();
    await add(path: 'lib/second.dart');
    await commit();
    final result = await gate(ci: true, env: {
      'GATE_RECORDS': jsonEncode({
        'lib/new.dart': {'total': 100, 'hits': 40},
        'lib/second.dart': {'total': 100, 'hits': 0},
      })
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('合并覆盖率：40/200 = 20.00%'));
    expect((await command()).where((v) => v.toString().endsWith('_test.dart')),
        isEmpty);
  });

  test('CI 分类失败仍运行全量测试，不阻止其他检查', () async {
    await add(withTest: false);
    await commit();
    final result = await gate(ci: true, env: {
      'CLASSIFIER_MODE': 'fail',
      'GATE_TARGET': 'lib/old.dart',
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('按前期规则跳过覆盖率门禁'));
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isTrue);
    expect(File('${root.path}/coverage/lcov.raw.info').existsSync(), isTrue);
  });

  test('CI 缺少基线时失败；即使无新增文件也执行全量测试', () async {
    expect(
        (await gate(ci: true, env: {'CI_MERGE_REQUEST_DIFF_BASE_SHA': ''}))
            .exitCode,
        isNot(0));
    final result = await gate(ci: true, env: {'GATE_TARGET': 'lib/old.dart'});
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(File('${root.path}/.dart_tool/executed').existsSync(), isTrue);
    expect(File('${root.path}/coverage/lcov.raw.info').existsSync(), isTrue);
  });
}
