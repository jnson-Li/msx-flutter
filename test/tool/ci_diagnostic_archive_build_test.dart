import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  const variable = 'USER_BEHAVIOR_LOG_AES_KEY';
  // Synthetic fixture, unrelated to any configured key.
  final fixture = List.filled(32, 'a7').join();
  final env = {
    'GITLAB_CI': 'true',
    'CI_COMMIT_REF_PROTECTED': 'true',
    'CI_DEBUG_TRACE': 'false',
    variable: fixture,
  };
  final helper = File('fastlane/diagnostic_archive_build.rb').absolute.path;
  late Directory root;

  setUp(() => root = Directory.systemTemp.createTempSync('diagnostic-build-'));
  tearDown(() => root.deleteSync(recursive: true));

  Future<ProcessResult> ruby(String source, Map<String, String> overrides) =>
      Process.run(
        'ruby',
        ['-r', helper, '-e', source, root.path],
        environment: {...env, ...overrides},
      );

  for (final protected in ['true']) {
    test(
      'GitLab accepts valid key with protected ref status: $protected',
      () async {
        final result = await ruby(
          r'''
MSXDiagnosticArchiveBuild.check_ci_configuration
abort unless MSXDiagnosticArchiveBuild.ci_key == ENV.fetch("USER_BEHAVIOR_LOG_AES_KEY")
''',
          {'CI_COMMIT_REF_PROTECTED': protected},
        );
        expect(result.exitCode, 0, reason: '${result.stderr}');
        expect(result.stdout.toString(), isEmpty);
        expect(result.stderr.toString(), isEmpty);
      },
    );
  }

  for (final protected in ['false', '']) {
    test(
      'GitLab rejects nonempty key outside protected refs: $protected',
      () async {
        final result = await ruby(
          'MSXDiagnosticArchiveBuild.check_ci_configuration',
          {'CI_COMMIT_REF_PROTECTED': protected},
        );
        expect(result.exitCode, isNonZero);
        expect(result.stderr.toString(), contains('只允许在 GitLab 受保护引用上打包'));
        expect(result.stderr.toString(), isNot(contains(fixture)));
      },
    );
  }

  test(
    'GitLab rejects trace and invalid configuration on protected refs',
    () async {
      for (final overrides in [
        {'CI_DEBUG_TRACE': 'true'},
        {'CI_DEBUG_TRACE': 'TRUE'},
        {variable: 'invalid'},
        {variable: List.filled(63, 'a').join()},
        {variable: List.filled(65, 'a').join()},
      ]) {
        final result = await ruby(
          'MSXDiagnosticArchiveBuild.ci_key',
          overrides,
        );
        expect(result.exitCode, isNonZero);
        expect(result.stderr.toString().contains(fixture), isFalse);
      }
      final result = await ruby(
        'abort unless MSXDiagnosticArchiveBuild.ci_key.nil?',
        {'GITLAB_CI': 'false'},
      );
      expect(result.exitCode, 0);
    },
  );

  // 空值和未配置均先于保护引用/调试追踪校验跳过密钥注入，普通分支继续内存模式打包。
  for (final missing in [false, true]) {
    test(
      'empty or missing key continues both build paths: missing=$missing',
      () async {
        for (final protected in ['true', 'false', '']) {
          for (final trace in ['false', 'true']) {
            final result = await ruby(
              (missing ? 'ENV.delete("USER_BEHAVIOR_LOG_AES_KEY")\n' : '') +
                  r'''
MSXDiagnosticArchiveBuild.check_ci_configuration
abort unless MSXDiagnosticArchiveBuild.ci_key.nil?
definition = "MSX_DIAGNOSTIC_LOGS_MEMORY_ONLY=true"
flutter = ["build", "ipa", "--dart-define=MSXEnv=test"]
abort unless MSXDiagnosticArchiveBuild.without_key(flutter) ==
  [*flutter, "--dart-define=#{definition}"]
previous = Base64.strict_encode64("MSXEnv=test")
gradle = ["assemble", "-Pdart-defines=#{previous}"]
abort unless MSXDiagnosticArchiveBuild.without_key(gradle, gradle: true) ==
  ["assemble", "-Pdart-defines=#{previous},#{Base64.strict_encode64(definition)}"]
''',
              {
                variable: '',
                'CI_COMMIT_REF_PROTECTED': protected,
                'CI_DEBUG_TRACE': trace,
              },
            );
            expect(result.exitCode, 0, reason: '${result.stderr}');
            expect(result.stderr.toString(), contains('继续打包'));
            expect(result.stderr.toString(), contains('仅保存在内存'));
          }
        }
      },
    );
  }

  for (final platform in ['ipa', 'apk', 'appbundle']) {
    test('$platform gets private define file and only logs redacted output',
        () async {
      final result = await ruby('''
require "rbconfig"
root = ARGV.fetch(0)
child = <<~'RUBY'
  require "base64"
  require "json"
  abort if ENV.key?("USER_BEHAVIOR_LOG_AES_KEY")
  abort unless ARGV.include?("--dart-define=MSXEnv=test")
  path = ARGV.find { |arg| arg.start_with?("--dart-define-from-file=") }.split("=", 2).last
  abort unless File.stat(path).mode & 0777 == 0600
  abort if File.expand_path(path).start_with?(Dir.pwd + "/")
  File.write("temp-path", path)
  key = JSON.parse(File.read(path)).fetch("USER_BEHAVIOR_LOG_AES_KEY")
  puts key
  warn Base64.strict_encode64("USER_BEHAVIOR_LOG_AES_KEY=#{key}")
  if ARGV.include?("ipa")
    require "fileutils"
    FileUtils.mkdir_p("ios/Flutter")
    File.write("ios/Flutter/Generated.xcconfig", key)
    File.write("ios/Flutter/flutter_export_environment.sh", key)
  end
  exit 23
RUBY
key = MSXDiagnosticArchiveBuild.ci_key
MSXDiagnosticArchiveBuild.flutter(
  [RbConfig.ruby, "-e", child, "--"],
  ["build", "$platform", "--dart-define=MSXEnv=test"], root: root, key: key
)
''', {});
      expect(result.exitCode, isNonZero);
      expect(result.stderr.toString(), contains('23'));
      expect(result.stdout.toString().contains(fixture), isFalse);
      final encoded = base64Encode(utf8.encode('$variable=$fixture'));
      expect(result.stdout.toString().contains(encoded), isFalse);
      expect('[REDACTED]'.allMatches(result.stdout.toString()).length, 2);
      final path = File('${root.path}/temp-path').readAsStringSync();
      expect(File(path).existsSync(), isFalse);
      expect(
        File('${root.path}/ios/Flutter/Generated.xcconfig').existsSync(),
        isFalse,
      );
      expect(
        File('${root.path}/ios/Flutter/flutter_export_environment.sh')
            .existsSync(),
        isFalse,
      );
    });
  }

  test(
      'direct Gradle uses private init and define files without secrets in its arguments',
      () async {
    final gradlew = File('${root.path}/android/gradlew')
      ..createSync(recursive: true)
      ..writeAsStringSync(r'''#!/usr/bin/env ruby
require "base64"
abort if ENV.key?("USER_BEHAVIOR_LOG_AES_KEY")
abort unless ARGV.include?("--no-build-cache") && ARGV.include?("--no-daemon")
abort if ARGV.any? { |item| item.start_with?("-Pdart-defines=") }
init = ARGV.fetch(ARGV.index("--init-script") + 1)
data = File.join(File.dirname(init), "defines")
abort unless File.stat(File.dirname(init)).mode & 0777 == 0700
abort unless [init, data].all? { |file| File.stat(file).mode & 0777 == 0600 }
abort unless File.read(init).include?(data)
File.write("defines-path", File.dirname(init))
values = File.read(data).split(",")
options = ENV.fetch("GRADLE_OPTS").split
path = options.find { |item| item.start_with?("-Dorg.gradle.daemon.registry.base=") }.split("=", 2).last
abort unless File.stat(path).mode & 0777 == 0700
File.write("daemon-path", path)
abort unless Base64.strict_decode64(values.first) == "MSXEnv=pre"
abort unless Base64.strict_decode64(values.last).match?(/\AUSER_BEHAVIOR_LOG_AES_KEY=[a-f0-9]{64}\z/)
puts values.last
''');
    expect((await Process.run('chmod', ['700', gradlew.path])).exitCode, 0);

    final result = await ruby('''
key = MSXDiagnosticArchiveBuild.ci_key
define = Base64.strict_encode64("MSXEnv=pre")
MSXDiagnosticArchiveBuild.gradle(["-Pdart-defines=#{define}"], root: ARGV[0], key: key)
''', {});
    expect(result.exitCode, 0);
    expect(result.stdout.toString().trim(), '[REDACTED]');
    final daemonPath = File('${root.path}/daemon-path').readAsStringSync();
    expect(Directory(daemonPath).existsSync(), isFalse);
    final definesPath = File('${root.path}/defines-path').readAsStringSync();
    expect(Directory(definesPath).existsSync(), isFalse);
  });

  test('packaging jobs exclude project state from caches and raw reports', () {
    final raw = File('.gitlab-ci.yml').readAsStringSync();
    final config = loadYaml(raw) as YamlMap;
    for (final job in ['android_test_fir', 'android_pre_fir', '.ios_job']) {
      expect(config[job]['cache']['paths'], ['.pub-cache/']);
    }
    expect(raw, isNot(contains('cp -R build/reports ci-failure-logs')));
  });
}
