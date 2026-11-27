import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final helper = File('fastlane/sentry_build_config.rb').absolute.path;
  late Directory fixture;
  setUp(() {
    fixture = Directory.systemTemp.createTempSync('sentry build ');
    Directory('${fixture.path}/config').createSync();
    final config =
        jsonDecode(File('config/sentry.build.json').readAsStringSync())
            as Map<String, dynamic>;
    config['SENTRY_DSN'] = 'https://public@example.invalid/1';
    File('${fixture.path}/config/sentry.build.json')
        .writeAsStringSync(jsonEncode(config));
    // CI/正式包不得依赖开发机的 local 文件。
    File('${fixture.path}/config/sentry.local.json')
        .writeAsStringSync('{invalid-local-file');
    File('${fixture.path}/pubspec.yaml')
        .writeAsStringSync('name: fixture\nversion: 2.3.4+56\n');
    Directory('${fixture.path}/android').createSync();
    File('${fixture.path}/android/config.gradle')
        .writeAsStringSync('ext.configs = [versionName: "9.9.9"]\n');
  });
  tearDown(() => fixture.deleteSync(recursive: true));

  Future<Map<String, dynamic>> build(String kind, List<String> args,
      {Map<String, String> env = const {}}) async {
    const harness = r'''
require 'json'
require ARGV[0]
begin
  args = JSON.parse(ARGV[3])
  result = MSXSentryBuildConfig.public_send(ARGV[2], args, root: ARGV[1], env: JSON.parse(ARGV[4]))
  puts JSON.generate(args: result)
rescue => error
  puts JSON.generate(error: error.message)
end
''';
    final result = await Process.run('ruby', [
      '-e',
      harness,
      helper,
      fixture.path,
      kind,
      jsonEncode(args),
      jsonEncode(env)
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
  }

  List<String> flutterArgs(String env) =>
      ['build', 'ipa', '--release', '--dart-define=MSXEnv=$env'];

  Map<String, String> flutterDefines(Map<String, dynamic> result) => {
        for (final item in (result['args'] as List).cast<String>())
          if (item.startsWith('--dart-define='))
            item.substring(14).split('=').first:
                item.substring(14).split('=').skip(1).join('=')
      };

  test('仅预发和正式包开启上报，开发测试包关闭且不读取 local', () async {
    for (final entry in {
      'develop': 'development',
      'test': 'qa',
      'pre': 'preproduction',
      'prd': 'production'
    }.entries) {
      final result = await build('flutter', flutterArgs(entry.key));
      final defines = flutterDefines(result);
      expect(defines['SENTRY_ENVIRONMENT'], entry.value);
      final enabled = entry.key == 'pre' || entry.key == 'prd';
      expect(defines['SENTRY_DSN'],
          enabled ? 'https://public@example.invalid/1' : '');
      expect(defines['SENTRY_TRACES_SAMPLE_RATE'], enabled ? '1.0' : '0.0');
      expect(defines['SENTRY_RELEASE'], 'msx@2.3.4+56');
    }
  });

  test('开发和测试不能被 CI 开关、DSN、采样或遗留参数重新开启', () async {
    for (final environment in ['develop', 'test']) {
      final overrides = {
        'SENTRY_ENABLED': 'true',
        'SENTRY_DSN': 'https://override@example.invalid/2',
        'SENTRY_TRACES_SAMPLE_RATE': '1'
      };
      final flutter = await build('flutter', [
        ...flutterArgs(environment),
        '--dart-define=SENTRY_DSN=https://old@example.invalid/3',
        '--dart-define=SENTRY_TRACES_SAMPLE_RATE=1'
      ], env: overrides);
      expect(flutterDefines(flutter)['SENTRY_DSN'], '');
      expect(flutterDefines(flutter)['SENTRY_TRACES_SAMPLE_RATE'], '0.0');
      final encoded = [
        'MSXEnv=$environment',
        'SENTRY_DSN=https://old@example.invalid/3',
        'SENTRY_TRACES_SAMPLE_RATE=1'
      ].map((value) => base64Encode(utf8.encode(value))).join(',');
      final gradle = await build('gradle', [
        'assembleMSXTestInternal',
        '-Pdart-defines=$encoded'
      ], env: overrides);
      final args = (gradle['args'] as List).cast<String>();
      final defines = args.singleWhere((arg) => arg.startsWith('-Pdart-defines='))
          .substring(15).split(',').map((value) => utf8.decode(base64Decode(value)));
      expect(defines, containsAll(['SENTRY_DSN=', 'SENTRY_TRACES_SAMPLE_RATE=0.0']));
      expect(defines, isNot(contains('SENTRY_DSN=https://old@example.invalid/3')));
    }
  });

  test('实际版本与构建号覆盖 pubspec，保留签名、混淆和其他 define', () async {
    final result = await build('flutter', [
      ...flutterArgs('prd'),
      '--build-name',
      '3.4.5',
      '--build-number=789',
      '--obfuscate',
      '--split-debug-info=/fixture/symbols',
      '--dart-define=SENTRY_RELEASE=stale',
      '--dart-define=ENABLE_DEVTOOL=false'
    ]);
    final defines = flutterDefines(result);
    expect(defines['SENTRY_RELEASE'], 'msx@3.4.5+789');
    expect(defines['ENABLE_DEVTOOL'], 'false');
    expect(result['args'], contains('--obfuscate'));
    expect(result['args'], contains('--split-debug-info=/fixture/symbols'));
    expect(
        (result['args'] as List)
            .where((arg) => '$arg'.startsWith('--dart-define=SENTRY_RELEASE=')),
        hasLength(1));
  });

  test('Debug 开发和测试包按实际启动环境取默认 DSN，显式关闭优先', () async {
    for (final environment in ['develop', 'test', 'pre', 'prd']) {
      final args = [
        'build', 'apk', '--debug', '--dart-define=MSXEnv=$environment',
        '--dart-define=SENTRY_DSN=https://old@example.invalid/3',
      ];
      final result = flutterDefines(await build('flutter', args));
      final enabled = environment == 'pre' || environment == 'prd';
      expect(result['SENTRY_DSN'],
          enabled ? 'https://public@example.invalid/1' : isNull);
      expect(result['SENTRY_TRACES_SAMPLE_RATE'], enabled ? '1.0' : isNull);

      final disabled = flutterDefines(await build('flutter', args,
          env: {'SENTRY_ENABLED': 'false'}));
      expect(disabled['SENTRY_DSN'], '');
      expect(disabled['SENTRY_TRACES_SAMPLE_RATE'], '0.0');
    }

    final encoded = ['MSXEnv=test', 'SENTRY_DSN=https://old@example.invalid/3']
        .map((value) => base64Encode(utf8.encode(value)))
        .join(',');
    final result = await build('gradle',
        [':app:assembleMSXTestDebug', '-Pdart-defines=$encoded']);
    final args = (result['args'] as List).cast<String>();
    final defines = args.last.substring(15).split(',')
        .map((value) => utf8.decode(base64Decode(value)));
    expect(defines, contains('MSXEnv=test'));
    expect(defines.where((value) => value.startsWith('SENTRY_DSN=')), isEmpty);
  });

  test('Android 未覆盖版本时与 Gradle 默认版本一致，不误用 pubspec', () async {
    final result = await build('flutter',
        ['build', 'apk', '--dart-define=MSXEnv=test', '--build-number=123']);
    expect(flutterDefines(result)['SENTRY_RELEASE'], 'msx@9.9.9+123');
  });

  test('CI 可覆盖 DSN 和采样，错误配置明确失败且不输出配置值', () async {
    final result = await build('flutter', flutterArgs('pre'), env: {
      'SENTRY_DSN': 'https://other@example.invalid/2',
      'SENTRY_TRACES_SAMPLE_RATE': '1'
    });
    expect(flutterDefines(result)['SENTRY_DSN'],
        'https://other@example.invalid/2');
    expect(flutterDefines(result)['SENTRY_TRACES_SAMPLE_RATE'], '1.0');
    for (final rate in ['-1', '1.1', 'NaN', 'Infinity', 'invalid-rate']) {
      final invalid = await build('flutter', flutterArgs('pre'),
          env: {'SENTRY_TRACES_SAMPLE_RATE': rate});
      expect(invalid['error'], contains('采样率'));
      expect(invalid['error'], isNot(contains(rate)));
    }
    final invalidDsn = await build('flutter', flutterArgs('pre'),
        env: {'SENTRY_DSN': 'private-invalid-value'});
    expect(invalidDsn['error'], contains('SENTRY_DSN'));
    expect(invalidDsn['error'], isNot(contains('private-invalid-value')));
  });

  test('显式关闭时仍注入空 DSN，覆盖旧 define，防止误启用', () async {
    final result = await build('flutter', [
      ...flutterArgs('prd'),
      '--dart-define=SENTRY_DSN=https://old@example.invalid/3'
    ], env: {
      'SENTRY_ENABLED': 'false'
    });
    expect(flutterDefines(result)['SENTRY_DSN'], '');
  });

  test('Gradle 的 internal、拆分 APK 路径同样注入且保留全部原参数', () async {
    final encoded = [
      'MSXEnv=pre',
      'ENABLE_DEVTOOL=true',
      'SENTRY_RELEASE=stale'
    ].map((value) => base64Encode(utf8.encode(value))).join(',');
    final result = await build('gradle', [
      'assembleMSXTestInternal',
      '-Pdart-defines=$encoded',
      '-Pbuild-name=4.5.6',
      '-Pbuild-number=123',
      '-Pshrink=false'
    ]);
    final args = (result['args'] as List).cast<String>();
    final values = args
        .singleWhere((arg) => arg.startsWith('-Pdart-defines='))
        .substring(15)
        .split(',')
        .map((value) => utf8.decode(base64Decode(value)))
        .toList();
    expect(
        values,
        containsAll([
          'MSXEnv=pre',
          'ENABLE_DEVTOOL=true',
          'SENTRY_ENVIRONMENT=preproduction',
          'SENTRY_TRACES_SAMPLE_RATE=1.0',
          'SENTRY_RELEASE=msx@4.5.6+123',
          'SENTRY_DSN=https://public@example.invalid/1'
        ]));
    expect(values.where((value) => value.startsWith('SENTRY_RELEASE=')),
        hasLength(1));
    expect(args, contains('-Pshrink=false'));
    expect(args.first, 'assembleMSXTestInternal');
  });

  test('CI 可覆盖项目地址和采样率，也可显式关闭，管理令牌不进入包', () async {
    final result = await build('flutter', flutterArgs('pre'), env: {
      'SENTRY_DSN': 'https://override@example.invalid/2',
      'SENTRY_TRACES_SAMPLE_RATE': '1',
      'SENTRY_AUTH_TOKEN': 'fake-management-secret'
    });
    final defines = flutterDefines(result);
    expect(defines['SENTRY_DSN'], 'https://override@example.invalid/2');
    expect(defines['SENTRY_TRACES_SAMPLE_RATE'], '1.0');
    expect(jsonEncode(result), isNot(contains('fake-management-secret')));
    final disabled = await build('flutter', flutterArgs('prd'),
        env: {'SENTRY_ENABLED': 'false'});
    expect(flutterDefines(disabled)['SENTRY_DSN'], '');
  });

  test('非法配置明确失败，错误信息不回显 DSN 或编码原文', () async {
    for (final rate in ['-0.1', '1.1', 'NaN', 'Infinity', 'invalid']) {
      expect(
          (await build('flutter', flutterArgs('pre'),
              env: {'SENTRY_TRACES_SAMPLE_RATE': rate}))['error'],
          contains('SENTRY_TRACES_SAMPLE_RATE'));
    }
    final badDsn = await build('flutter', flutterArgs('pre'), env: {
      'SENTRY_DSN': 'https://fake-private-secret@example.invalid/no-project'
    });
    expect(badDsn['error'], contains('DSN'));
    expect(jsonEncode(badDsn), isNot(contains('fake-private-secret')));
    final badEncoding =
        await build('gradle', ['-Pdart-defines=not-base64-secret']);
    expect(badEncoding['error'], contains('解码'));
    expect(jsonEncode(badEncoding), isNot(contains('not-base64-secret')));
  });

  for (final mode in ['local', 'ci', 'ci-key']) {
    test('真实 Fastfile 的双端构建入口注入配置：$mode', () async {
      const harness = r'''
require 'json'
def desc(*); end
def lane(*); end
alias private_lane lane
load ARGV[0]
Object.send(:remove_const, :PROJECT_ROOT)
Object.const_set(:PROJECT_ROOT, ARGV[1])
ENV['GITLAB_CI'] = ARGV[2] == 'local' ? 'false' : 'true'
ENV['FASTLANE_FLUTTER_VERBOSE'] = 'true'
%w[SENTRY_ENABLED SENTRY_DSN SENTRY_TRACES_SAMPLE_RATE USER_BEHAVIOR_LOG_AES_KEY].each { |key| ENV.delete(key) }
ENV['CI_COMMIT_REF_PROTECTED'] = 'true'
ENV['CI_DEBUG_TRACE'] = 'false'
ENV['USER_BEHAVIOR_LOG_AES_KEY'] = '1' * 64 if ARGV[2] == 'ci-key'
$flutter = []
$gradle = []
def fvm_flutter(args); $flutter << args; end
def sh(*args)
  if args.first == 'bash'
    line = args.last.lines.find { |value| value.include?('fvm flutter') }
    words = Shellwords.split(line.split(' 2>&1').first.strip)
    $flutter << words.drop(words.index('flutter') + 1)
  else
    $gradle << args
  end
end
module MSXDiagnosticArchiveBuild
  def self.flutter(_prefix, args, root:, key:); fvm_flutter(args); end
  def self.gradle(args, root:, key:); sh('android/gradlew', *args); end
end
run_flutter_build(['build', 'ipa', '--profile', '--dart-define=MSXEnv=test', '--build-number=100'])
android_flutter_build(['build', 'appbundle', '--release', '--dart-define=MSXEnv=prd', '--build-name=9.8.7', '--build-number=101'])
encoded = Base64.strict_encode64('MSXEnv=pre')
android_gradle_build(['assembleMSXTestInternal', "-Pdart-defines=#{encoded}", '-Pbuild-number=102'])
puts JSON.generate(flutter: $flutter, gradle: $gradle)
''';
      final result = await Process.run('ruby', [
        '-e',
        harness,
        File('fastlane/Fastfile').absolute.path,
        fixture.path,
        mode
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final commands =
          jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      final flutter = commands['flutter'] as List;
      expect(
          flutter[0],
          containsAll([
            '--profile',
            '--dart-define=SENTRY_ENVIRONMENT=qa',
            '--dart-define=SENTRY_DSN=',
            '--dart-define=SENTRY_TRACES_SAMPLE_RATE=0.0',
            '--dart-define=SENTRY_RELEASE=msx@2.3.4+100'
          ]));
      expect(
          flutter[1],
          containsAll([
            '--release',
            '--dart-define=SENTRY_ENVIRONMENT=production',
            '--dart-define=SENTRY_DSN=https://public@example.invalid/1',
            '--dart-define=SENTRY_TRACES_SAMPLE_RATE=1.0',
            '--dart-define=SENTRY_RELEASE=msx@9.8.7+101'
          ]));
      final gradle = (commands['gradle'] as List).single as List;
      final encoded = gradle
          .cast<String>()
          .singleWhere((arg) => arg.startsWith('-Pdart-defines='))
          .substring(15);
      final defines =
          encoded.split(',').map((part) => utf8.decode(base64Decode(part)));
      expect(
          defines,
          containsAll([
            'SENTRY_ENVIRONMENT=preproduction',
            'SENTRY_DSN=https://public@example.invalid/1',
            'SENTRY_TRACES_SAMPLE_RATE=1.0',
            'SENTRY_RELEASE=msx@9.9.9+102'
          ]));
    });
  }

  test('缺失配置、非法环境和缺失版本阻止静默打出无监控包', () async {
    expect((await build('flutter', flutterArgs('unknown')))['error'],
        contains('环境'));
    File('${fixture.path}/pubspec.yaml').writeAsStringSync('name: fixture\n');
    expect(
        (await build('flutter', flutterArgs('pre')))['error'], contains('版本'));
    File('${fixture.path}/config/sentry.build.json').deleteSync();
    expect(
        (await build('flutter', flutterArgs('pre')))['error'], contains('配置'));
  });
}
