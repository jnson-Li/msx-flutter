import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final script = File('tool/coverage_report.py').absolute.path;
  late Directory root;

  // 用临时源码和真实脚本验证报告口径，不运行外部服务或修改项目覆盖率产物。
  setUp(() {
    root = Directory.systemTemp.createTempSync('coverage-report-');
    for (final name in [
      'lib/orders/a.dart',
      'lib/orders/a.g.dart',
      'lib/l10n/manual.dart',
      'lib/l10n/generated/l10n.dart',
      'lib/msx_apis/pigeon/AppHostApi.dart',
      'lib/msx_apis/pigeon/app_host_api_impl.dart',
      'lib/absent.dart'
    ]) {
      final file = File('${root.path}/$name');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('// fixture\n');
    }
    Directory('${root.path}/tool').createSync();
    File('tool/coverage_exclusions.txt')
        .copySync('${root.path}/tool/coverage_exclusions.txt');
    Directory('${root.path}/coverage').createSync();
  });
  tearDown(() => root.deleteSync(recursive: true));

  Future<ProcessResult> run(String input, {List<String> arguments = const []}) {
    File('${root.path}/coverage/lcov.raw.info').writeAsStringSync(input);
    return Process.run('python3', [script, '--root', root.path, ...arguments]);
  }

  Map<String, dynamic> summary() =>
      jsonDecode(File('${root.path}/coverage/summary.json').readAsStringSync());

  test('纳入本地化生成代码，排除其余生成文件并合并 DA 重算比例', () async {
    final input = [
      'SF:${root.path}/lib/orders/a.dart\nDA:1,1\nDA:2,0\nLF:999\nLH:999\nend_of_record',
      'SF:lib/orders/a.dart\nDA:2,1\nDA:3,0\nend_of_record',
      for (final path in [
        'lib/orders/a.g.dart',
        'lib/l10n/generated/l10n.dart',
        'lib/msx_apis/pigeon/AppHostApi.dart'
      ])
        'SF:$path\nDA:1,1\nend_of_record',
      'SF:lib/l10n/manual.dart\nDA:1,0\nend_of_record',
      'SF:lib/msx_apis/pigeon/app_host_api_impl.dart\nDA:1,1\nend_of_record',
    ].join('\n');
    final result = await run(input);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final data = summary();
    expect(data['filtered'], {'files': 4, 'lines': 6, 'covered': 4});
    expect(data['coverage_percent'], closeTo(66.6667, 0.0001));
    expect(data['additional_covered_lines_for_20_percent'], 0);
    expect(data['additional_covered_lines_for_40_percent'], 0);
    expect(data['missing_sources'], ['lib/absent.dart']);
    expect(result.stdout, contains('FILTERED_LINE_COVERAGE=66.67%'));
    final lcov =
        File('${root.path}/coverage/lcov.filtered.info').readAsStringSync();
    expect(lcov, contains('DA:2,1'));
    expect(lcov, isNot(contains('.g.dart')));
    expect(lcov, contains('SF:lib/l10n/generated/l10n.dart'));
    expect(lcov, contains('SF:lib/l10n/manual.dart'));
    final xml = Directory('${root.path}/coverage/cobertura')
        .listSync()
        .whereType<File>()
        .map((file) => file.readAsStringSync())
        .join();
    expect(xml, contains('filename="lib/orders/a.dart"'));
    expect(xml, contains('number="3" hits="0"'));
    int xmlTotal(String attribute) => RegExp('$attribute="(\\d+)"')
        .allMatches(xml)
        .fold(0, (sum, match) => sum + int.parse(match.group(1)!));
    expect(xmlTotal('lines-covered'), 4);
    expect(xmlTotal('lines-valid'), 6);
    expect(xml, contains('filename="lib/l10n/generated/l10n.dart"'));
    final report = File('${root.path}/coverage/单测覆盖率报告.md').readAsStringSync();
    expect(report, contains('66.67%（4/6）'));
    expect(report, contains('测试工具已记录的可执行代码行'));
    expect(report, contains('已记录文件数'));
    expect(report, isNot(contains('LCOV 已采集可执行行')));
    expect(report, contains('lib/absent.dart'));
    expect(report, contains('| 排除规则 | 文件用途 | 使用场景 | 排除原因与测试边界 |'));
    expect(report, contains('JSON 序列化与反序列化'));
    expect(report, contains('Freezed 生成的不可变数据类'));
    expect(report, contains('jc_assets.dart'));
    expect(report, isNot(contains('| `lib/l10n/generated/*` |')));
    expect(report, contains('Pigeon 生成的 Flutter 与 Android/iOS 通信协议'));
    expect(report, contains('路由枚举及路径映射'));
    expect(report, contains('页面参数类及 toMap/fromMap'));
    expect(report, contains('不跳过测试执行'));
  });

  test('精确排除开发组件展示页，保留同目录公共组件及相似文件名', () async {
    const showcase = 'lib/msx_widgets/msx_widget_showcase_page.dart';
    const retained = [
      'lib/msx_widgets/msx_button.dart',
      'lib/msx_widgets/msx_widget_showcase_page_helper.dart',
    ];
    // 展示页只影响报告口径；公共组件和相似名称文件不能被连带过滤。
    for (final name in [showcase, ...retained]) {
      final file = File('${root.path}/$name');
      file.parent.createSync(recursive: true);
      file.writeAsStringSync('// fixture\n');
    }
    final result = await run([
      'SF:$showcase\nDA:1,1\nDA:2,0\nend_of_record',
      for (final name in retained) 'SF:$name\nDA:1,1\nend_of_record',
    ].join('\n'));
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(summary()['filtered'], {'files': 2, 'lines': 2, 'covered': 2});
    final filtered = File('${root.path}/coverage/lcov.filtered.info').readAsStringSync();
    expect(filtered, isNot(contains('SF:$showcase\n')));
    for (final name in retained) {
      expect(filtered, contains('SF:$name\n'));
    }
    final report = File('${root.path}/coverage/单测覆盖率报告.md').readAsStringSync();
    expect(report, contains('开发调试用组件展示页'));
    expect(report, contains('实际公共组件继续统计和测试'));
  });

  test('自定义排除项保留真实规则并提示补充用途，不影响统计', () async {
    File('${root.path}/tool/custom.txt').writeAsStringSync('lib/orders/a.g.dart\n');
    final result = await run('SF:lib/orders/a.dart\nDA:1,1\nend_of_record',
        arguments: ['--exclusions', 'tool/custom.txt']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(summary()['filtered'], {'files': 1, 'lines': 1, 'covered': 1});
    final report = File('${root.path}/coverage/单测覆盖率报告.md').readAsStringSync();
    expect(report, contains('| `lib/orders/a.g.dart` | 未配置用途说明 |'));
    expect(report, isNot(contains('| `**/*.g.dart` |')));
  });

  test('未采集文件逐项展示用途场景及排查方向，不将源码字符串带入报告', () async {
    // 用不同源码角色验证初筛输出；注释和接口不能被直接判定为漏测业务。
    final sources = {
      'lib/msx_market/index.dart': "export 'screen.dart';",
      'lib/msx_market/screen.dart': 'class MarketWidget extends StatelessWidget {}',
      'lib/msx_apis/market_repository.dart': 'class MarketRepository {}',
      'lib/msx_market/contract.dart': 'abstract class MarketContract {}',
      'lib/msx_market/empty.dart': '// class RemovedLogic {}',
      'lib/msx_market/value_model.dart': 'class ValueModel {}',
      'lib/msx_market/scope_binding.dart': 'class ScopeBinding {}',
      'lib/msx_market/runtime.dart': "const note = 'fixture-only-literal';",
    };
    for (final entry in sources.entries) {
      File('${root.path}/${entry.key}')
        ..parent.createSync(recursive: true)
        ..writeAsStringSync(entry.value);
    }
    final result = await run('SF:lib/orders/a.dart\nDA:1,1\nend_of_record');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final report = File('${root.path}/coverage/单测覆盖率报告.md').readAsStringSync();
    final checklist = report.split('## 统计范围内未被测试工具记录的文件').last;
    expect(checklist, contains('| 文件 | 用途（源码初筛） | 使用场景 | 排查原因与建议 |'));
    for (final path in sources.keys) {
      expect(checklist, contains('| `$path` |'));
    }
    for (final role in ['库导出或组合入口', '页面、弹窗或 UI 组件', '数据访问、服务或状态管理实现',
      '接口、回调或枚举定义候选', '空文件或仅注释的候选文件', '数据模型或实体', '依赖绑定实现']) {
      expect(checklist, contains(role));
    }
    expect(checklist, contains('声明：MarketRepository'));
    expect(checklist, contains('无法单独证明未测试、未使用或应被排除'));
    expect(checklist, isNot(contains('RemovedLogic')));
    expect(checklist, isNot(contains('fixture-only-literal')));
    expect(checklist, contains('lib/l10n/generated/l10n.dart'));
    expect(summary()['filtered'], {'files': 1, 'lines': 1, 'covered': 1});
  });

  for (final input in [
    '',
    'SF:lib/orders/a.g.dart\nDA:1,1',
    'SF:lib/missing.dart\nDA:1,1',
    'SF:lib/orders/a.dart\nDA:1,-2',
    'SF:lib/orders/a.dart\nDA:bad',
    'SF:../outside.dart\nDA:1,1'
  ]) {
    test('缺失、非法或无可统计数据时失败，不输出误导覆盖率：$input', () async {
      final result = await run(input);
      expect(result.exitCode, isNot(0));
      expect(result.stdout, isNot(contains('FILTERED_LINE_COVERAGE=')));
      expect(File('${root.path}/coverage/summary.json').existsSync(), isFalse);
    });
  }

  test('零覆盖仍作为有效数据统计；清理只删除指定产物', () async {
    final result = await run('SF:lib/orders/a.dart\nDA:1,0\nend_of_record');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(summary()['coverage_percent'], 0);
    expect(summary()['additional_covered_lines_for_40_percent'], 1);
    final preserved = File('${root.path}/coverage/历史报告.md')
      ..writeAsStringSync('keep');
    final clean =
        await Process.run('python3', [script, '--root', root.path, '--clean']);
    expect(clean.exitCode, 0);
    expect(File('${root.path}/coverage/lcov.raw.info').existsSync(), isFalse);
    expect(File('${root.path}/coverage/summary.json').existsSync(), isFalse);
    expect(preserved.readAsStringSync(), 'keep');
  });

  test('CI 先清理再运行一次全部测试，成功后生成覆盖率报告并上传 JUnit，无覆盖率门槛', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    final job = ci['flutter-coverage'] as YamlMap;
    expect(job['extends'], '.flutter_check');
    final commands = (job['script'] as YamlList).cast<String>();
    expect(commands.first, 'python3 tool/coverage_report.py --clean');
    expect(commands[1], contains(
        r'bundle _${MSX_BUNDLER_VERSION}_ exec fvm flutter test --no-pub --coverage --coverage-path=coverage/lcov.raw.info --concurrency="${MSX_TEST_CONCURRENCY:-12}" --no-dds --reporter expanded --file-reporter=json:coverage/flutter-tests.json'));
    expect(commands.join('\n'), isNot(contains('check_new_file_coverage')));
    expect(commands[3], 'python3 tool/coverage_report.py --exclusions=tool/coverage_exclusions.txt');
    expect(commands.last, 'python3 tool/ci_coverage_baseline.py save || true');
    expect(commands.where((value) => value.contains('fvm flutter test')), hasLength(1));
    expect(job['coverage'], contains('FILTERED_LINE_COVERAGE='));
    expect(job['artifacts']['when'], 'always');
    expect(job['artifacts']['reports']['junit'], 'coverage/junit.xml');
    expect(job['artifacts'], ci['flutter-test']['artifacts']);
    expect(job['cache']['paths'], ['.ci-test-cache/']);
    expect(job['cache']['when'], 'on_success');
    expect(job['cache']['key']['files'], ['pubspec.lock', '.fvmrc']);
    expect(commands[2], 'python3 tool/ci_test_cache.py save');
    expect(job['allow_failure'], isNot(true));
  });

  test('main_qa 合并后同一次全量测试采集并上传本次真实覆盖率', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    final job = ci['flutter-test'] as YamlMap;
    final commands = (job['script'] as YamlList).cast<String>();
    expect(commands, hasLength(3));
    expect(commands.first, 'python3 tool/coverage_report.py --clean');
    expect(commands[1], contains(
      r'bundle _${MSX_BUNDLER_VERSION}_ exec fvm flutter test --no-pub --coverage --coverage-path=coverage/lcov.raw.info --concurrency="${MSX_TEST_CONCURRENCY:-12}" --no-dds --reporter expanded'));
    expect(commands.last, 'python3 tool/coverage_report.py --exclusions=tool/coverage_exclusions.txt');
    expect(commands.where((value) => value.contains('fvm flutter test')), hasLength(1));
    expect(commands.join('\n'), isNot(contains('ci_coverage_baseline.py emit')));
    expect(commands.join('\n'), isNot(contains('ci_test_cache.py')));
    expect(job['cache'], isNull);
    expect(job['before_script'].toString(), isNot(contains('ci_test_cache.py')));
    expect(job['coverage'], contains('FILTERED_LINE_COVERAGE='));
    final artifacts = job['artifacts'];
    expect(artifacts['when'], 'always');
    expect(artifacts['reports']['junit'], 'coverage/junit.xml');
    expect(artifacts['expire_in'], '14 days');
    expect(artifacts['paths'], ['coverage/lcov.filtered.info', 'coverage/summary.json',
      'coverage/单测覆盖率报告.md', 'coverage/模块覆盖率.csv']);
    expect(artifacts['reports']['coverage_report']['coverage_format'], 'cobertura');
    expect(artifacts['reports']['coverage_report']['path'], 'coverage/cobertura/coverage-*.xml');
  });

  // 执行 CI 的真实命令顺序，仅替换测试进程；报告生成器处理本次 LCOV 和旧报告清理。
  for (final jobName in ['flutter-test', 'flutter-coverage']) {
    for (final failed in [false, true]) {
      test('$jobName 报告来自唯一一次测试，失败不保留旧覆盖率：failed=$failed', () async {
        final ci =
            loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
        File(script).copySync('${root.path}/tool/coverage_report.py');
        File(
          'tool/flutter_test_junit.py',
        ).copySync('${root.path}/tool/flutter_test_junit.py');
        // 缓存及历史摘要另有专门测试；此处仅隔离这两个外部状态工具。
        for (final tool in ['ci_test_cache.py', 'ci_coverage_baseline.py']) {
          File('${root.path}/tool/$tool').writeAsStringSync('pass\n');
        }
        File('${root.path}/coverage/junit.xml').writeAsStringSync('stale');
        File('${root.path}/coverage/summary.json').writeAsStringSync('stale');
        final bin = Directory('${root.path}/bin')..createSync();
        final bundle = File('${bin.path}/bundle')
          ..writeAsStringSync(
            '#!/bin/bash\n'
            'echo TEST_RUN >> test-calls\n'
            'mkdir -p coverage\n'
            "printf 'SF:lib/orders/a.dart\\nDA:1,1\\nDA:2,0\\nend_of_record\\n' > coverage/lcov.raw.info\n"
            'cat > coverage/flutter-tests.json << EOF\n'
            '{"type":"suite","suite":{"id":0,"path":"test/fixture_test.dart"}}\n'
            '{"type":"testStart","test":{"id":1,"suiteID":0,"name":"fixture"}}\n'
            '{"type":"testDone","testID":1,"result":"${failed ? 'failure' : 'success'}"}\n'
            '{"type":"done","success":${!failed}}\n'
            'EOF\n'
            'exit ${failed ? 42 : 0}\n',
          );
        expect((await Process.run('chmod', ['+x', bundle.path])).exitCode, 0);
        final result = await Process.run(
          'bash',
          ['-euc', (ci[jobName]['script'] as YamlList).join('\n')],
          workingDirectory: root.path,
          environment: {
            'PATH': '${bin.path}:${Platform.environment['PATH']}',
            'MSX_BUNDLER_VERSION': 'fixture',
          },
        );
        expect(result.exitCode, failed ? 42 : 0, reason: '${result.stderr}');
        expect(
          File('${root.path}/coverage/junit.xml').readAsStringSync(),
          contains('<testsuites'),
        );
        expect(File('${root.path}/test-calls').readAsLinesSync(), ['TEST_RUN']);
        expect(
          File('${root.path}/coverage/summary.json').existsSync(),
          !failed,
        );
        expect(
          result.stdout.toString().contains('FILTERED_LINE_COVERAGE=50.00%'),
          !failed,
        );
        expect(result.stdout, isNot(contains('BASELINE_LINE_COVERAGE=')));
        if (!failed) {
          expect(summary()['filtered'], {'files': 1, 'lines': 2, 'covered': 1});
          expect(File('${root.path}/coverage/单测覆盖率报告.md').existsSync(), isTrue);
          expect(
            Directory('${root.path}/coverage/cobertura').listSync(),
            isNotEmpty,
          );
        }
      });
    }
  }

  test('仅打印模式与文件报告比例一致，不创建报告目录', () async {
    const input = 'SF:lib/orders/a.dart\nDA:1,1\nDA:2,0\nend_of_record\n'
        'SF:lib/l10n/generated/l10n.dart\nDA:1,1\nend_of_record';
    final result = await run(input,
        arguments: ['--print-only', '--output', 'not-created']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('最新单测行覆盖率：66.67%'));
    expect(result.stdout.toString().trim().split('\n').last,
        'FILTERED_LINE_COVERAGE=66.67%');
    expect(Directory('${root.path}/not-created').existsSync(), isFalse);
    expect(File('${root.path}/coverage/summary.json').existsSync(), isFalse);
    final invalid = await run('SF:lib/orders/a.dart\nDA:bad',
        arguments: ['--print-only']);
    expect(invalid.exitCode, isNot(0));
    expect(invalid.stdout, isNot(contains('FILTERED_LINE_COVERAGE=')));
  });

  test('简要模式输出最新覆盖率并仅生成两份摘要，不生成源码明细和 XML', () async {
    final result = await run('SF:lib/orders/a.dart\nDA:1,1\nDA:2,0\nend_of_record\n'
        'SF:lib/l10n/generated/l10n.dart\nDA:1,1\nend_of_record',
        arguments: ['--summary-only']);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(summary()['filtered'], {'files': 2, 'lines': 3, 'covered': 2});
    expect(result.stdout, contains('最新单测行覆盖率：66.67%'));
    expect(result.stdout.toString().trim().split('\n').last,
        'FILTERED_LINE_COVERAGE=66.67%');
    expect(summary().containsKey('missing_sources'), isFalse);
    final report = File('${root.path}/coverage/单测覆盖率报告.md').readAsStringSync();
    expect(report, contains('已覆盖 2 / 可执行 3 行'));
    expect(report, isNot(contains('排查')));
    expect(Directory('${root.path}/coverage/cobertura').existsSync(), isFalse);
    expect(File('${root.path}/coverage/模块覆盖率.csv').existsSync(), isFalse);
    expect(File('${root.path}/coverage/lcov.filtered.info').existsSync(), isFalse);
    final zero = await run('SF:lib/orders/a.dart\nDA:1,0\nend_of_record',
        arguments: ['--summary-only']);
    expect(zero.exitCode, 0, reason: '${zero.stderr}');
    expect(zero.stdout, contains('FILTERED_LINE_COVERAGE=0.00%'));
  });
}
