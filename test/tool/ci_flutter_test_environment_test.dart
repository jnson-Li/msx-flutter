import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  final job = ci['flutter-test'] as YamlMap;
  final setup = job['before_script'] as YamlList;
  final javaSetup = File('scripts/prepare_ci_test_java.sh').absolute.path;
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
      };

  test('test job prepares locked Ruby gems while analyze stays Flutter-only',
      () {
    expect(setup.first, ['.flutter_job', 'before_script']);
    final rubySetup = (ci['.flutter_job']['before_script'] as YamlList)
        .whereType<String>()
        .join('\n');
    expect(rubySetup, contains(r'rbenv install -s "$MSX_RUBY_VERSION"'));
    expect(rubySetup, contains(r'export RBENV_VERSION="$MSX_RUBY_VERSION"'));
    expect(rubySetup, contains(r'bundle _${MSX_BUNDLER_VERSION}_ check'));
    expect(rubySetup, contains(r'bundle _${MSX_BUNDLER_VERSION}_ install'));
    expect(setup[1], 'source scripts/prepare_ci_test_java.sh');
    expect(setup[2], contains('require "xcodeproj"; require "cfpropertylist"'));
    expect(job['script'],
        [r'bundle _${MSX_BUNDLER_VERSION}_ exec fvm flutter test']);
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
  for (final dependencyFailure in [false, true]) {
    test(
        'Bundler preflight and test command, dependencyFailure=$dependencyFailure',
        () async {
      await executable('${bin.path}/bundle', r'''
echo "bundle:$*" >> "$FIXTURE_CALLS"
[[ "$1" == "_${MSX_BUNDLER_VERSION}_" && "$2" == exec ]]
shift 2
export FIXTURE_BUNDLE_ACTIVE=true
exec "$@"
''');
      await executable('${bin.path}/ruby', r'''
[[ "$FIXTURE_BUNDLE_ACTIVE" == true ]]
exit "$FIXTURE_RUBY_EXIT"
''');
      await executable('${bin.path}/fvm', r'''
[[ "$FIXTURE_BUNDLE_ACTIVE" == true ]]
[[ "$*" == 'flutter test' ]]
echo TEST_STARTED
''');
      final commands =
          [setup[2], ...(job['script'] as YamlList)].cast<String>().join('\n');
      final result = await Process.run('bash', [
        '-euc',
        commands
      ], environment: {
        ...environment(),
        'FIXTURE_RUBY_EXIT': dependencyFailure ? '37' : '0',
      });
      expect(result.exitCode, dependencyFailure ? 37 : 0,
          reason: '${result.stderr}');
      expect(result.stdout.toString().contains('TEST_STARTED'),
          !dependencyFailure);
      final calls = await File('${fixture.path}/calls').readAsLines();
      expect(calls, hasLength(dependencyFailure ? 1 : 2));
      expect(
          calls.first,
          contains(
              'exec ruby -e require "xcodeproj"; require "cfpropertylist"'));
      if (!dependencyFailure) {
        expect(calls.last, endsWith('exec fvm flutter test'));
      }
    });
  }
}
