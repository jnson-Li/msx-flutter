import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  const testCommand =
      r'bash scripts/run_ci_logged.sh build/ci/flutter-test.log bundle _${MSX_BUNDLER_VERSION}_ exec fvm flutter test --no-pub --concurrency="${MSX_TEST_CONCURRENCY:-12}" --no-dds --reporter expanded';

  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  final job = ci['flutter-test'] as YamlMap;
  final setup = job['before_script'] as YamlList;
  final javaSetup = File('scripts/prepare_ci_test_java.sh').absolute.path;
  final rubySetupPath = File('scripts/prepare_ci_test_ruby.sh').absolute.path;
  late Directory fixture;
  late Directory commandsFixture;
  late Directory bin;
  late Directory java17;
  late Directory java25;

  Future<void> executable(String path, String source) async {
    final file = File(path);
    await file.parent.create(recursive: true);
    await file.writeAsString('#!/usr/bin/env bash\nset -e\n$source\n');
    final result = await Process.run('chmod', ['+x', path]);
    expect(result.exitCode, 0);
  }

  // 所有 Java、Homebrew 和命令执行都使用临时替身，不安装软件或访问外部服务。
  setUpAll(() async {
    commandsFixture = await Directory.systemTemp.createTemp('ci-flutter-commands-');
    bin = await Directory('${commandsFixture.path}/bin').create();
    java17 = Directory('${commandsFixture.path}/jdk 17');
    java25 = Directory('${commandsFixture.path}/jdk 25');
    await executable(
        '${java17.path}/bin/java', 'echo \'openjdk version "17.0.1"\' >&2');
    await executable(
        '${java25.path}/bin/java', 'echo \'openjdk version "25.0.2"\' >&2');
    await executable('${bin.path}/brew', r'''
echo "brew:$*" >> "$FIXTURE_CALLS"
if [[ "$*" == '--prefix openjdk@17' ]]; then
  printf '%s\n' "$FIXTURE_JAVA17"
else
  echo 'unexpected installation' >&2
  exit 99
fi
''');

    // 所有命令只读共享；退出码、调用日志和 Gem 目录仍由每个场景独立提供。
    await executable('${bin.path}/bundle', r'''
  echo "bundle:$*" >> "$FIXTURE_CALLS"
  if [[ "$1" == config || "$2" == check ]]; then exit 0; fi
  [[ "$1" == "_${MSX_BUNDLER_VERSION}_" && "$2" == exec ]]
  shift 2
  export FIXTURE_BUNDLE_ACTIVE=true
  exec "$@"
  ''');
    final rbenvRoot = '${commandsFixture.path}/.rbenv';
    await executable('$rbenvRoot/shims/bundle',
        'exec "${bin.path}/bundle" "\$@"');
    await executable('${bin.path}/rbenv', '''
  case "\$1" in
root) echo "$rbenvRoot" ;;
commands) echo install ;;
init|install|rehash) exit 0 ;;
*) exit 9 ;;
  esac
  ''');
    await executable('$rbenvRoot/shims/ruby', r'''
  if [[ "$*" == *Gem::Version* ]]; then exit "$FIXTURE_VERSION_EXIT"; fi
  if [[ "$*" != *xcodeproj* ]]; then exit 0; fi
  [[ "${FIXTURE_BUNDLE_ACTIVE:-false}" == true ]]
  exit "$FIXTURE_RUBY_EXIT"
  ''');
    await executable('${bin.path}/fvm', r'''
  [[ "$FIXTURE_BUNDLE_ACTIVE" == true ]]
  [[ "$*" == "$FIXTURE_EXPECTED_TEST_COMMAND" ]]
  echo TEST_STARTED
  exit "$FIXTURE_TEST_EXIT"
  ''');
    // 报告脚本由专门的临时数据测试覆盖；此处替身避免清理项目真实覆盖率文件。
    await executable('${bin.path}/python3', r'''
  echo "$*" >> "$FIXTURE_REPORT_CALLS"
  ''');
  });
  tearDownAll(() => commandsFixture.delete(recursive: true));
  setUp(() async {
    fixture = await Directory.systemTemp.createTemp('ci-flutter-env-');
    await Directory('${fixture.path}/scripts').create();
    await File('scripts/run_ci_logged.sh')
        .copy('${fixture.path}/scripts/run_ci_logged.sh');
  });
  tearDown(() => fixture.delete(recursive: true));

  Map<String, String> environment() => {
        'PATH': '${bin.path}:${Platform.environment['PATH']}',
        'MSX_TEST_JAVA_HOME': '',
        'JAVA_HOME': java25.path,
        'FIXTURE_JAVA17': java17.path,
        'FIXTURE_CALLS': '${fixture.path}/calls',
        'MSX_BUNDLER_VERSION': '${ci['variables']['MSX_BUNDLER_VERSION']}',
        'MSX_TEST_CONCURRENCY': '12',
        'MSX_RUBY_VERSION': '${ci['variables']['MSX_RUBY_VERSION']}',
        'MSX_TEST_BUNDLE_CACHE_ROOT': '${fixture.path}/gems',
      };

  test('test job prepares locked Ruby gems while analyze stays Flutter-only',
      () {
    expect(setup.first, ['.flutter_check', 'before_script']);
    final rubySetup = File(rubySetupPath).readAsStringSync();
    expect(rubySetup, contains(r'rbenv install -s "$MSX_RUBY_VERSION"'));
    expect(rubySetup, contains(r'export RBENV_VERSION="$MSX_RUBY_VERSION"'));
    expect(rubySetup, contains(r'bundle _${MSX_BUNDLER_VERSION}_ check'));
    expect(rubySetup, contains(r'bundle _${MSX_BUNDLER_VERSION}_ install'));
    expect(setup[1], 'source scripts/prepare_ci_test_ruby.sh');
    expect(setup[2], 'source scripts/prepare_ci_test_java.sh');
    expect(setup[3], 'source scripts/prepare_ci_test_python.sh');
    expect(setup, hasLength(4));
    expect(setup.join('\n'), isNot(contains('ci_test_cache.py')));
    expect(job['cache'], isNull);
    expect(rubySetup, contains('require "xcodeproj"; require "cfpropertylist"'));
    expect(rubySetup, isNot(contains('CI_PROJECT_DIR/build')));
    // 打包任务仍保持原来的清理流程，单测只复用 Flutter 准备。
    expect((ci['.flutter_job']['before_script'] as YamlList).join('\n'),
        contains(r'rm -rf -- "$CI_PROJECT_DIR/build"'));
    expect(job['script'], [
      testCommand,
      'python3 tool/ci_mr_flutter_test.py --record-success',
    ]);
    expect(job['allow_failure'], isNot(true));
    expect(job['extends'], '.flutter_check');
    expect(ci['flutter-analyze']['before_script'], isNull);
    expect(ci['.flutter_check']['before_script'].toString(),
        isNot(contains('bundle')));
  });

  test('仅定时覆盖率使用跨分支内核缓存，普通单测不恢复或保存内核', () {
    final coverage = ci['flutter-coverage'] as YamlMap;
    final cache = coverage['cache'] as YamlMap;
    final key = cache['key'] as YamlMap;
    final prefix = key['prefix'] as String;
    // 分支仅用于验证键相同；项目、Runner、工作槽和 SDK 仍各自隔离。
    final identity = {
      'CI_PROJECT_ID': '445',
      'CI_RUNNER_ID': '6',
      'CI_CONCURRENT_PROJECT_ID': '0',
      'FLUTTER_VERSION': '3.38.10',
      'CI_COMMIT_REF_SLUG': 'branch-a',
    };
    String render(Map<String, String> values) => prefix.replaceAllMapped(
        RegExp(r'\$\{([^}]+)\}'), (match) => values[match[1]]!);

    final first = render(identity);
    expect(render({...identity, 'CI_COMMIT_REF_SLUG': 'branch-b'}), first);
    expect(prefix, isNot(contains('CI_COMMIT_REF')));
    for (final name
        in identity.keys.where((name) => name != 'CI_COMMIT_REF_SLUG')) {
      expect(render({...identity, name: 'different'}), isNot(first),
          reason: '$name 必须保持缓存隔离');
    }
    expect(key['files'], ['pubspec.lock', '.fvmrc']);
    expect(cache['paths'], ['.ci-test-cache/']);
    expect(cache['policy'], 'pull-push');
    expect(cache['when'], 'on_success');
    expect(cache['unprotect'], isNot(true));
    expect(coverage['extends'], '.flutter_check');
    expect(coverage['before_script'], [
      ['flutter-test', 'before_script'],
      'python3 tool/ci_test_cache.py restore',
    ]);
    // 合并后的普通单测可继承依赖缓存，但不能恢复内核或保存测试编译结果。
    expect(job['cache'], isNull);
    expect(ci['default']['cache']['paths'],
        isNot(contains('.ci-test-cache/')));
    expect(job['script'].toString(), isNot(contains('ci_test_cache.py')));
  });

  for (final explicit in [true, false]) {
    test('JDK 17 is exported to child processes, explicit=$explicit', () async {
      final result = await Process.run('bash', [
        '-euc',
        r'''source "$1"; bash -c 'printf "JAVA_HOME=%s\n" "$JAVA_HOME"; java -version' ''',
        'ci-java-test',
        javaSetup,
      ], environment: {
        ...environment(),
        if (explicit) 'MSX_TEST_JAVA_HOME': java17.path,
        if (!explicit) 'JAVA_HOME': java17.path,
      });
      expect(result.exitCode, 0, reason: '${result.stderr}');
      expect(result.stdout, contains('JAVA_HOME=${java17.path}'));
      expect(result.stderr, contains('17.0.1'));
      expect(await File('${fixture.path}/calls').exists(), isFalse);
    });
  }

  test('Runner Java 25 is replaced with cached JDK 17 without installation',
      () async {
    final result = await Process.run(
        'bash',
        [
          '-euc',
          r'source "$1"; printf "JAVA_HOME=%s\n" "$JAVA_HOME"',
          'ci-java-test',
          javaSetup,
        ],
        environment: environment());
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('JAVA_HOME=${java17.path}'));
    expect(await File('${fixture.path}/calls').readAsLines(),
        ['brew:--prefix openjdk@17']);
  });

  test('explicit Java 25 fails before running the tests', () async {
    final result = await Process.run('bash', [
      '-euc',
      r'source "$1"; echo TEST_STARTED',
      'ci-java-test',
      javaSetup,
    ], environment: {
      ...environment(),
      'MSX_TEST_JAVA_HOME': java25.path,
    });
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('must point to JDK 17'));
    expect(result.stdout, isNot(contains('TEST_STARTED')));
  });

  // 子进程必须在结束前输出进度，避免 CI 超时前一直看不到编译错误或失败用例。
  test('普通单测实时输出并使用指定并发数，失败日志与退出码完整保留', () async {
    final localBin = await Directory('${fixture.path}/bin').create();
    final release = File('${fixture.path}/release');
    await executable('${localBin.path}/fvm', r'''
exec "$BASH" -c 'echo TEST_STARTED; echo "$*"; read -r _ < "$FIXTURE_RELEASE"; exit 42' fixture "$@"
''');
    final fifo = await Process.run('mkfifo', [release.path]);
    expect(fifo.exitCode, 0);
    final process = await Process.start('bash', [
      '-euc',
      (job['script'] as YamlList).cast<String>().join('\n'),
    ],
      workingDirectory: fixture.path, environment: {
        ...environment(),
        'PATH': '${localBin.path}:${bin.path}:${Platform.environment['PATH']}',
        'FIXTURE_RELEASE': release.path,
        'MSX_TEST_CONCURRENCY': '3',
      });
    final output = <String>[];
    final started = Completer<void>();
    final stdoutDone = process.stdout.transform(utf8.decoder).forEach((chunk) {
      output.add(chunk);
      if (output.join().contains('TEST_STARTED') && !started.isCompleted) {
        started.complete();
      }
    });
    final stderrDone = process.stderr.drain<void>();
    try {
      await started.future.timeout(const Duration(seconds: 10));
      await release.writeAsString('continue\n');
      expect(await process.exitCode, 42);
      await Future.wait([stdoutDone, stderrDone]);
      expect(output.join(), contains('--concurrency=3'));
      expect(File('${fixture.path}/build/ci/flutter-test.log').readAsStringSync(),
          contains('TEST_STARTED'));
    } finally {
      process.kill();
    }
  });

  // 执行 CI 的真实预检和测试命令，确保 Bundler 环境传给 Ruby 子进程，预检失败会阻断测试。
  for (final jobName in ['flutter-test', 'flutter-coverage']) {
    final currentJob = ci[jobName] as YamlMap;
    for (final scenario in [
      {'dependencyFailure': false, 'testFailure': false},
      {'dependencyFailure': true, 'testFailure': false},
      {'dependencyFailure': false, 'testFailure': true},
      {'dependencyFailure': false, 'testFailure': false, 'versionFailure': true},
    ]) {
      final dependencyFailure = scenario['dependencyFailure']!;
      final testFailure = scenario['testFailure']!;
      final versionFailure = scenario['versionFailure'] ?? false;
      test(
          '$jobName Bundler preflight and test command, dependencyFailure=$dependencyFailure, testFailure=$testFailure, versionFailure=$versionFailure',
          () async {
        final commands =
            [
              'source "$rubySetupPath"',
              if (jobName == 'flutter-coverage')
                (currentJob['before_script'] as YamlList)[1],
              ...(currentJob['script'] as YamlList),
            ].cast<String>().join('\n');
        const plainTest =
            'flutter test --no-pub --concurrency=12 --no-dds --reporter expanded';
        const coverageTest = 'flutter test --no-pub --coverage --coverage-path=coverage/lcov.raw.info --concurrency=12 --no-dds --reporter expanded --file-reporter=json:coverage/flutter-tests.json';
        final expectedTest = jobName == 'flutter-test' ? plainTest : coverageTest;
        final result = await Process.run('bash', [
          '-euc',
          commands
        ], workingDirectory: fixture.path, environment: {
          ...environment(),
          'FIXTURE_EXPECTED_TEST_COMMAND': expectedTest,
          'FIXTURE_RUBY_EXIT': dependencyFailure ? '37' : '0',
          'FIXTURE_TEST_EXIT': testFailure ? '42' : '0',
          'FIXTURE_VERSION_EXIT': versionFailure ? '41' : '0',
          'FIXTURE_REPORT_CALLS': '${fixture.path}/report-calls',
        });
        expect(result.exitCode, versionFailure ? 1 : (dependencyFailure ? 37 : (testFailure ? 42 : 0)),
            reason: '${result.stderr}');
        expect(result.stdout.toString().contains('TEST_STARTED'),
            !dependencyFailure && !versionFailure);
        final testLog = File('${fixture.path}/build/ci/flutter-test.log');
        if (jobName == 'flutter-test') {
          // 环境预检失败时尚未进入测试命令，不应创建测试日志。
          expect(testLog.existsSync(), !dependencyFailure && !versionFailure);
          if (!dependencyFailure && !versionFailure) {
            expect(testLog.readAsStringSync(), contains('TEST_STARTED'));
          }
        }
        if (versionFailure) {
          expect(File('${fixture.path}/report-calls').existsSync(), isFalse);
          return;
        }
        final allCalls = await File('${fixture.path}/calls').readAsLines();
        final calls = allCalls.where((line) => line.contains(' exec ')).toList();
        expect(allCalls.any((line) => line.contains(' install ')), isFalse);
        expect(calls, hasLength(dependencyFailure ? 1 : 2));
        expect(
            calls.first,
            contains(
                'exec ruby -e require "xcodeproj"; require "cfpropertylist"'));
        if (!dependencyFailure) {
          expect(calls.last, endsWith('exec fvm $expectedTest'));
        }
        final reports = File('${fixture.path}/report-calls');
        expect(reports.existsSync(),
            !dependencyFailure && (jobName == 'flutter-coverage' || !testFailure));
        if (!dependencyFailure && !testFailure && jobName == 'flutter-test') {
          expect(reports.readAsLinesSync(),
              ['tool/ci_mr_flutter_test.py --record-success']);
        }
        if (!dependencyFailure && jobName == 'flutter-coverage') {
          expect(reports.readAsLinesSync(), [
            'tool/ci_test_cache.py restore',
            'tool/coverage_report.py --clean',
            'tool/flutter_test_junit.py coverage/flutter-tests.json coverage/junit.xml',
            if (!testFailure) 'tool/ci_test_cache.py save',
            if (!testFailure) 'tool/coverage_report.py --exclusions=tool/coverage_exclusions.txt',
            if (!testFailure) 'tool/ci_coverage_baseline.py save',
          ]);
        }
      });
    }
  }
}
