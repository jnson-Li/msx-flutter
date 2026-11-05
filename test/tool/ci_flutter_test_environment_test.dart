import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  final job = ci['flutter-test'] as YamlMap;
  final setup = job['before_script'] as YamlList;
  final javaSetup = File('scripts/prepare_ci_test_java.sh').absolute.path;
  final rubySetupPath = File('scripts/prepare_ci_test_ruby.sh').absolute.path;
  late Directory fixture;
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
  setUp(() async {
    fixture = await Directory.systemTemp.createTemp('ci-flutter-env-');
    bin = await Directory('${fixture.path}/bin').create();
    java17 = Directory('${fixture.path}/jdk 17');
    java25 = Directory('${fixture.path}/jdk 25');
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
    expect(setup[3], 'python3 tool/ci_test_cache.py restore');
    expect(rubySetup, contains('require "xcodeproj"; require "cfpropertylist"'));
    expect(rubySetup, isNot(contains('CI_PROJECT_DIR/build')));
    // 打包任务仍保持原来的清理流程，单测只复用 Flutter 准备。
    expect((ci['.flutter_job']['before_script'] as YamlList).join('\n'),
        contains(r'rm -rf -- "$CI_PROJECT_DIR/build"'));
    expect((job['script'] as YamlList)[0],
        r'bundle _${MSX_BUNDLER_VERSION}_ exec fvm flutter test --no-pub --concurrency="${MSX_TEST_CONCURRENCY:-12}" --no-dds --reporter expanded');
    expect(job['allow_failure'], isNot(true));
    expect(job['extends'], '.flutter_check');
    expect(ci['flutter-analyze']['before_script'], isNull);
    expect(ci['.flutter_check']['before_script'].toString(),
        isNot(contains('bundle')));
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
        await executable('${bin.path}/bundle', r'''
  echo "bundle:$*" >> "$FIXTURE_CALLS"
  if [[ "$1" == config || "$2" == check ]]; then exit 0; fi
  [[ "$1" == "_${MSX_BUNDLER_VERSION}_" && "$2" == exec ]]
  shift 2
  export FIXTURE_BUNDLE_ACTIVE=true
  exec "$@"
  ''');
        final rbenvRoot = '${fixture.path}/.rbenv';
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
        final commands =
            ['source "$rubySetupPath"', ...(currentJob['script'] as YamlList)].cast<String>().join('\n');
        final result = await Process.run('bash', [
          '-euc',
          commands
        ], environment: {
          ...environment(),
          'FIXTURE_EXPECTED_TEST_COMMAND': jobName == 'flutter-coverage'
              ? 'flutter test --no-pub --coverage --coverage-path=coverage/lcov.raw.info --concurrency=12 --no-dds --reporter expanded'
              : 'flutter test --no-pub --concurrency=12 --no-dds --reporter expanded',
          'FIXTURE_RUBY_EXIT': dependencyFailure ? '37' : '0',
          'FIXTURE_TEST_EXIT': testFailure ? '42' : '0',
          'FIXTURE_VERSION_EXIT': versionFailure ? '41' : '0',
          'FIXTURE_REPORT_CALLS': '${fixture.path}/report-calls',
        });
        expect(result.exitCode, versionFailure ? 1 : (dependencyFailure ? 37 : (testFailure ? 42 : 0)),
            reason: '${result.stderr}');
        expect(result.stdout.toString().contains('TEST_STARTED'),
            !dependencyFailure && !versionFailure);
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
          expect(calls.last, endsWith(jobName == 'flutter-coverage'
              ? 'exec fvm flutter test --no-pub --coverage --coverage-path=coverage/lcov.raw.info --concurrency=12 --no-dds --reporter expanded'
              : 'exec fvm flutter test --no-pub --concurrency=12 --no-dds --reporter expanded'));
        }
        final reports = File('${fixture.path}/report-calls');
        expect(reports.existsSync(), !dependencyFailure && (!testFailure || jobName == 'flutter-coverage'));
        if (!dependencyFailure && (!testFailure || jobName == 'flutter-coverage')) {
          expect(reports.readAsLinesSync(), [
            if (jobName == 'flutter-coverage') 'tool/coverage_report.py --clean',
            if (!testFailure) 'tool/ci_test_cache.py save',
            if (!testFailure && jobName == 'flutter-coverage') 'tool/coverage_report.py --print-only --exclusions=tool/coverage_exclusions.txt',
          ]);
        }
      });
    }
  }
}
