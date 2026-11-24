import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final policy = File('fastlane/devtool_config.rb').absolute.path;
  late Directory temporary;

  setUp(() => temporary = Directory.systemTemp.createTempSync('msx-devtool-'));
  tearDown(() => temporary.deleteSync(recursive: true));

  // 执行真实 Ruby 决策代码，不运行 Fastlane、Flutter 打包、签名或上传。
  Future<ProcessResult> resolve(Map<String, Object?> input) => Process.run(
        'ruby',
        [
          '-r',
          'json',
          '-r',
          policy,
          '-e',
          'data = JSON.parse(ARGV[0], symbolize_names: true); '
              'platform = data.delete(:platform); '
              'puts MSXDevtoolConfig.public_send(platform, **data)',
          jsonEncode(input),
        ],
      );

  Future<void> expectValue(Map<String, Object?> input, String expected) async {
    final result = await resolve(input);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout.toString().trim(), expected);
  }

  String plist(String method) {
    final file = File('${temporary.path}/ExportOptions.plist');
    file.writeAsStringSync(
        '<plist><dict><key>method</key><string>$method</string></dict></plist>');
    return file.path;
  }

  test('platform build numbers use the requested timestamp precision', () async {
    const harness = r"""
def desc(*); end
def lane(name, &block); ($lanes ||= {})[name.to_s] = block; end
alias private_lane lane
load ARGV[0]
time = Time.new(2026, 10, 13, 14, 5, 6)
puts JSON.generate([default_ios_build_number(time), default_android_build_number(time), time.to_i.to_s])
""";
    final result = await Process.run('ruby', [
      '-r',
      'json',
      '-e',
      harness,
      File('fastlane/Fastfile').absolute.path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final buildNumbers = jsonDecode(result.stdout.toString()) as List<dynamic>;
    expect(buildNumbers[0], buildNumbers[2]);
    expect(buildNumbers[1], buildNumbers[2]);
    expect((buildNumbers[1] as String), matches(RegExp(r'^\d{10}$')));
  });

  test('local display build sequence starts at 10001 and increments', () async {
    final counter = File('${temporary.path}/local-build-sequence');
    final script = File('scripts/next_local_build_sequence.rb').absolute.path;

    Future<String> allocate() async {
      final result = await Process.run(
        'ruby',
        [script],
        environment: {'MSX_BUILD_SEQUENCE_FILE': counter.path},
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      return result.stdout.toString().trim();
    }

    expect(await allocate(), '10001');
    expect(await allocate(), '10002');
  });

  test('concurrent local builds receive distinct display sequences', () async {
    final counter = File('${temporary.path}/concurrent-local-build-sequence');
    final script = File('scripts/next_local_build_sequence.rb').absolute.path;
    final results = await Future.wait(
      List.generate(
        6,
        (_) => Process.run(
          'ruby',
          [script],
          environment: {'MSX_BUILD_SEQUENCE_FILE': counter.path},
        ),
      ),
    );

    for (final result in results) {
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }
    final sequences = results
        .map((result) => result.stdout.toString().trim())
        .toList()
      ..sort();
    expect(sequences, ['10001', '10002', '10003', '10004', '10005', '10006']);
  });

  test('iOS build number helper writes the 10-digit number to Xcode settings',
      () async {
    final project = File('${temporary.path}/project.pbxproj')
      ..writeAsStringSync('CURRENT_PROJECT_VERSION = 123;\n');
    final result = await Process.run('ruby', [
      File('scripts/set_xcode_build_number.rb').absolute.path,
      '1791871506',
      project.path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(project.readAsStringSync(), 'CURRENT_PROJECT_VERSION = 1791871506;\n');
  });

  test('iOS enables DevTool outside the App Store package', () async {
    for (final method in [
      'development',
      'debugging',
      'ad-hoc',
      'release-testing',
      'enterprise'
    ]) {
      await expectValue(
          {'platform': 'ios', 'export_options': plist(method)}, 'true');
    }
    for (final method in ['app-store', 'app-store-connect', 'unknown']) {
      await expectValue(
          {'platform': 'ios', 'export_options': plist(method)}, 'false');
    }
    await expectValue(
        {'platform': 'ios', 'export_options': 'ios/ExportOptionsDev.plist'},
        'true');
    await expectValue({
      'platform': 'ios',
      'export_options': 'ios/ExportOptionsDev.plist',
      'value': 'false',
    }, 'false');
    await expectValue({
      'platform': 'ios',
      'export_options': 'ios/ExportOptionsAppStore.plist'
    }, 'false');
    await expectValue({
      'platform': 'ios',
      'export_options': 'ios/ExportOptionsAppStore.plist',
      'value': 'true',
    }, 'false');
    await expectValue({
      'platform': 'ios',
      'export_options': 'ios/ExportOptionsTestFlight.plist',
      'package_purpose': 'internal',
    }, 'true');
    await expectValue({
      'platform': 'ios',
      'export_options': 'ios/ExportOptionsTestFlight.plist',
      'package_purpose': 'internal',
      'value': 'false',
    }, 'false');
  });

  // 两种 Store 导出方式都不能通过字符串或布尔参数开启调试代理；内部包仍可覆盖。
  test('iOS Store exports always disable DevTool despite explicit enablement',
      () async {
    for (final method in ['app-store', 'app-store-connect']) {
      final exportOptions = plist(method);
      for (final value in [null, '', 'true', true, 'false', false]) {
        await expectValue({
          'platform': 'ios',
          'export_options': exportOptions,
          'value': value,
        }, 'false');
      }
      final invalid = await resolve({
        'platform': 'ios',
        'export_options': exportOptions,
        'value': 'yes',
      });
      expect(invalid.exitCode, isNot(0));
      expect(invalid.stderr, contains('enable_devtool 必须为 true 或 false'));
    }
    await expectValue({
      'platform': 'ios',
      'export_options': plist('release-testing'),
      'value': true,
    }, 'true');
  });

  test('iOS declares local network usage for Release proxy connections',
      () async {
    // Release 不会由 Flutter 补权限说明，原生 plist 必须包含连接 Charles 所需的声明。
    final result = await Process.run('ruby', [
      '-r', 'rexml/document', '-e',
      'document = REXML::Document.new(File.read(ARGV[0])); '
          'key = REXML::XPath.first(document, '
          '"/plist/dict/key[text()=\'NSLocalNetworkUsageDescription\']"); '
          'abort "Missing local network usage description" unless key; '
          'puts key.next_element.text',
      'ios/MSX/Info.plist',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout.toString().trim(), isNotEmpty);
  });

  test('iOS uses the internal plist only for Debug, Profile and Release', () {
    final project = File('ios/MSX.xcodeproj/project.pbxproj').readAsStringSync();
    final plistsByConfiguration = {
      for (final match in RegExp(
        r'^\s*INFOPLIST_FILE = ([^;]+);(?:(?!^\t\t\};).)*?^\t\t\tname = "?([^";]+)"?;',
        multiLine: true,
        dotAll: true,
      ).allMatches(project))
        match[2]!: match[1]!.replaceAll('"', ''),
    };
    expect(plistsByConfiguration, {
      'Debug': 'MSX/Info.plist',
      'Profile': 'MSX/Info.plist',
      'Release': 'MSX/Info.plist',
      'Release-Store': 'MSX/Info-Store.plist',
    });
  });

  test('iOS Store plist and exported IPA checks pass', () async {
    final result = await Process.run('python3', [
      '-B',
      '-m',
      'unittest',
      'discover',
      '-s',
      'test/scripts',
      '-p',
      'test_check_store_ipa_privacy.py',
    ], workingDirectory: File('pubspec.yaml').absolute.parent.path);
    expect(result.exitCode, 0, reason: '${result.stdout}\n${result.stderr}');
  });

  test('发布包依赖不含已退役的归因和客服 SDK', () {
    final removed = RegExp(
      r'^\s*(?:-\s+)?(?:adjust_sdk|Adjust|AdjustSignature|Zendesk[\w_-]*)(?=[: /\(])',
      caseSensitive: false,
      multiLine: true,
    );
    for (final path in ['pubspec.yaml', 'pubspec.lock', 'ios/Podfile.lock']) {
      expect(removed.hasMatch(File(path).readAsStringSync()), isFalse,
          reason: path);
    }
  });

  test('Android 清单移除广告 ID 权限并禁用 Firebase 广告 ID 采集', () async {
    final result = await Process.run('ruby', [
      '-r', 'rexml/document', '-e',
      r"""
doc = REXML::Document.new(File.read(ARGV[0]))
permission = REXML::XPath.first(doc, "//uses-permission[@android:name='com.google.android.gms.permission.AD_ID']")
analytics = REXML::XPath.first(doc, "//application/meta-data[@android:name='google_analytics_adid_collection_enabled']")
abort "AD_ID permission is not removed" unless permission&.attributes&.[]('tools:node') == 'remove'
abort "Firebase ad ID collection is enabled" unless analytics&.attributes&.[]('android:value') == 'false'
""",
      'android/app/src/main/AndroidManifest.xml',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('Android enables DevTool outside the formal store package', () async {
    for (final env in ['develop', 'test', 'pre']) {
      for (final type in ['debug', 'internal', 'release']) {
        await expectValue(
            {'platform': 'android', 'netenv': env, 'build_type': type}, 'true');
      }
    }
    await expectValue(
        {'platform': 'android', 'netenv': 'prd', 'build_type': 'release'},
        'false');
    await expectValue(
      {'platform': 'android', 'netenv': 'prd', 'build_type': 'internal'},
      'true');
    await expectValue({
      'platform': 'android',
      'netenv': 'prd',
      'build_type': 'release',
      'distribution': 'internal'
    }, 'true');
    await expectValue({
      'platform': 'android',
      'netenv': 'pre',
      'build_type': 'release',
      'distribution': 'store'
    }, 'true');
    await expectValue({
      'platform': 'android',
      'netenv': 'prd',
      'build_type': 'release',
      'distribution': 'store'
    }, 'false');
  });

  test('Android DevTool build trusts user CAs for Charles', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final security =
        File('android/app/src/main/res/xml/network_security_devtool.xml')
            .readAsStringSync();
    final proxy = File('lib/msx_common/msx_request/msx_debug_proxy.dart')
        .readAsStringSync();

    expect(gradle, contains('NETWORK_SECURITY" to networkSecurityResource'));
    expect(manifest,
        contains(r'android:networkSecurityConfig="${NETWORK_SECURITY}"'));
    expect(security, contains('<certificates src="user" />'));
    expect(proxy, contains("bool.fromEnvironment('ENABLE_DEVTOOL'"));
  });

  test('Android policy is locked; iOS overrides and invalid options are checked',
      () async {
    await expectValue({
      'platform': 'ios',
      'export_options': plist('release-testing'),
      'value': false
    }, 'false');
    await expectValue({
      'platform': 'ios',
      'export_options': plist('app-store'),
      'value': true
    }, 'false');
    await expectValue({
      'platform': 'android',
      'netenv': 'test',
      'build_type': 'release',
      'value': 'false'
    }, 'true');
    await expectValue({
      'platform': 'android',
      'netenv': 'pre',
      'build_type': 'release',
      'value': 'false'
    }, 'true');
    await expectValue({
      'platform': 'android',
      'netenv': 'prd',
      'build_type': 'release',
      'value': 'true'
    }, 'false');
    for (final extra in [
      {'value': 'yes'},
      {'distribution': 'typo'}
    ]) {
      final result = await resolve({
        'platform': 'android',
        'netenv': 'prd',
        'build_type': 'release',
        ...extra
      });
      expect(result.exitCode, isNot(0));
    }
  });

  test('iOS policy helper supports explicit DevTool overrides',
      () async {
    for (final method in ['release-testing', 'app-store']) {
      final result =
          await Process.run('ruby', [policy, 'ios', plist(method), '']);
      expect(result.exitCode, 0);
      expect(result.stdout.toString().trim(),
          method == 'release-testing' ? 'true' : 'false');
    }
    final result = await Process.run(
        'ruby', [policy, 'ios', plist('release-testing'), 'false']);
    expect(result.exitCode, 0);
    expect(result.stdout.toString().trim(), 'false');
  });

  test('FIR wrapper lanes preserve internal intent and explicit overrides',
      () async {
    for (final platform in ['ios', 'android']) {
      for (final value in [null, 'false']) {
        const script = r"""
def desc(*); end
def lane(name, &block); ($lanes ||= {})[name.to_s] = block; end
alias private_lane lane
load ARGV[0]
def load_local_fastlane_env; end
def ios(options); throw :captured, options; end
def android(options); throw :captured, options; end
options = JSON.parse(ARGV[2], symbolize_names: true)
result = catch(:captured) { $lanes.fetch(ARGV[1]).call(options) }
puts JSON.generate(result)
""";
        final result = await Process.run('ruby', [
          '-r',
          'json',
          '-e',
          script,
          File('fastlane/Fastfile').absolute.path,
          '${platform}_test_release_fir',
          jsonEncode({
            'netenv': 'prd',
            'build_type': 'release',
            'enable_devtool': value
          }),
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final options =
            jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
        expect(options['enable_devtool'], value);
        if (platform == 'android') {
          expect(options['distribution'], 'internal');
        }
      }
    }
  });

  test('build lanes pass package purpose and proxy policy to native config', () async {
    // 执行真实 lane，截获构建命令；隔离包体生成、签名、上传和历史产物清理。
    const harness = r"""
def desc(*); end
def lane(name, &block); ($lanes ||= {})[name.to_s] = block; end
alias private_lane lane
load ARGV[0]
module UI
  def self.message(*); end
  def self.user_error!(value); raise value; end
end
def load_local_fastlane_env; end
def write_build_number_file(*); end
def write_xcode_build_number(*); end
def resolve_ios_build_number(**); '123'; end
def testflight_api_key; {key: 'fixture'}; end
def ensure_l10n_generated; end
def fvm_flutter(args)
  return if args.first == 'pub'
  throw :captured, args
end
def fvm_flutter_build(args); throw :captured, args; end
class << Dir
  def glob(*); []; end
end
options = JSON.parse(ARGV[2], symbolize_names: true)
result = catch(:captured) { $lanes.fetch(ARGV[1]).call(options) }
puts JSON.generate(result)
""";
    for (final scenario in [
      {
        'lane': 'android', 'netenv': 'pre', 'distribution': 'internal',
        'purpose': 'internal', 'devtool': 'true',
      },
      {
        'lane': 'android', 'netenv': 'prd', 'distribution': 'internal',
        'purpose': 'internal', 'devtool': 'true',
      },
      {
        'lane': 'android', 'netenv': 'prd', 'distribution': 'store',
        'purpose': 'store', 'devtool': 'false',
      },
      {
        'lane': 'android', 'netenv': 'prd', 'purpose': 'store',
        'devtool': 'false',
      },
      {
        'lane': 'ios', 'netenv': 'prd', 'purpose': 'internal',
        'devtool': 'true',
      },
      {
        'lane': 'ios', 'netenv': 'test', 'purpose': 'internal',
        'devtool': 'true', 'upload_testflight': 'true',
      },
      {
        'lane': 'ios', 'netenv': 'pre', 'purpose': 'internal',
        'devtool': 'false', 'explicit_devtool': 'false',
        'upload_testflight': 'true',
      },
    ]) {
      final result = await Process.run('ruby', ['-r', 'json', '-e', harness,
        File('fastlane/Fastfile').absolute.path, scenario['lane']!, jsonEncode({
          'netenv': scenario['netenv'], 'build_type': 'release', 'build_config': 'release',
          'build_number': '1791871506',
          'split_per_abi': 'false',
          if (scenario['explicit_devtool'] != null)
            'enable_devtool': scenario['explicit_devtool'],
          if (scenario['upload_testflight'] != null) 'upload_testflight': scenario['upload_testflight'],
          if (scenario['distribution'] != null) 'distribution': scenario['distribution'],
        })], environment: {
          'CI': '',
          'GITLAB_CI': '',
          'MSX_BUILD_SEQUENCE_FILE': '${temporary.path}/lane-local-sequence',
        });
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final command = jsonDecode(result.stdout.toString()) as List;
      final isStoreLane = scenario['lane'] == 'ios_store';
      expect(command, contains('--dart-define=MSX_PACKAGE_PURPOSE=${isStoreLane ? 'store' : scenario['purpose']}'));
      expect(command, contains('--dart-define=ENABLE_DEVTOOL=${isStoreLane ? 'false' : scenario['devtool']}'));
      expect(command, contains('--dart-define=MSXEnv=${scenario['netenv']}'));
      if (scenario['upload_testflight'] == 'true') {
        expect(command, contains('--release'));
        expect(command, isNot(contains('--flavor=store')));
        expect(command.any((arg) => arg.toString().endsWith('/ios/ExportOptionsTestFlight.plist')), isTrue);
      }
    }
  });

  test('local buildIos shortcut enables DevTool for Ad Hoc package',
      () async {
    final result = await Process.run('ruby', [
      '-r',
      'yaml',
      '-e',
      'puts YAML.load_file(ARGV[0]).fetch("scripts").fetch("buildIos")',
      'pubspec.yaml',
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    final command = result.stdout.toString();
    expect(command, contains('fvm flutter build ipa'));
    expect(command, contains("BUILD_NUMBER=\"\$(date '+%s')\""));
    expect(command, contains('scripts/set_xcode_build_number.rb'));
    expect(command, contains(r'--build-number="$BUILD_NUMBER"'));
    expect(command, contains('scripts/next_local_build_sequence.rb'));
    expect(command, contains(r'--dart-define=MSX_LOCAL_BUILD_SEQUENCE="$DISPLAY_BUILD_SEQUENCE"'));
    expect(
        command, contains('--export-options-plist=ios/ExportOptionsDev.plist'));
    expect(command, contains('--dart-define=ENABLE_DEVTOOL=true'));
    expect(command, contains('--dart-define=MSX_PACKAGE_PURPOSE=internal'));
  });

  test('TestFlight Release is internal while Release-Store is the store package',
      () async {
    final fastfile = File('fastlane/Fastfile').readAsStringSync();
    expect(fastfile, contains('IOS_APPSTORE_EXPORT_OPTIONS = "ios/ExportOptionsAppStore.plist"'));
    expect(fastfile, contains('upload_testflight ? IOS_TESTFLIGHT_EXPORT_OPTIONS : IOS_EXPORT_OPTIONS'));
    expect(fastfile, contains('--dart-define=MSX_PACKAGE_PURPOSE=internal'));

    final ci = File('.gitlab-ci.yml').readAsStringSync();
    expect(ci,
        contains('fastlane ios netenv:test export_options:ios/ExportOptionsTestFlight.plist upload_testflight:true'));
    expect(ci,
        contains('fastlane ios netenv:pre export_options:ios/ExportOptionsTestFlight.plist upload_testflight:true'));
    expect(ci,
        contains('fastlane ios_test_release_fir netenv:"\$FIR_NETENV" export_options:ios/ExportOptionsDev.plist'));
  });

  test('bundle version follows Flutter build name for store and internal builds', () {
    final fastfile = File('fastlane/Fastfile').readAsStringSync();
    final pubspec = File('pubspec.yaml').readAsStringSync();
    final androidConfig = File('android/config.gradle').readAsStringSync();
    final xcodeProject =
        File('ios/MSX.xcodeproj/project.pbxproj').readAsStringSync();

    expect(fastfile, contains('def resolve_ios_build_name(explicit:)'));
    expect(fastfile,
        contains('build_name     = resolve_ios_build_name(explicit: options[:build_name])'));
    expect(
      fastfile,
      contains('cmd << "--build-name=#{build_name}" if build_name'),
    );
    for (final name in ['Info.plist', 'Info-Store.plist']) {
      final infoPlist = File('ios/MSX/$name').readAsStringSync();
      expect(infoPlist, contains(r'<string>$(FLUTTER_BUILD_NAME)</string>'),
          reason: name);
      expect(infoPlist, contains(r'<string>$(CURRENT_PROJECT_VERSION)</string>'),
          reason: name);
    }
    expect(pubspec, contains('version: 1.10.2+1'));
    expect(androidConfig, contains("versionName         : '1.10.2'"));
    expect(
        xcodeProject.split('MARKETING_VERSION = 1.10.2;').length - 1, 4);
  });

  test('GitLab Release jobs keep TestFlight internal and do not disable DevTool',
      () async {
    // CI 通过 YAML 锚点共享测试命令与报告；解析时允许别名，保持原有发布参数断言。
    final parsed = await Process.run('ruby', [
      '-r',
      'yaml',
      '-r',
      'json',
      '-e',
      'puts JSON.generate(YAML.load_file(ARGV[0], aliases: true))',
      '.gitlab-ci.yml',
    ]);
    expect(parsed.exitCode, 0, reason: '${parsed.stderr}');
    final yaml = jsonDecode(parsed.stdout.toString()) as Map<String, dynamic>;
    var internalJobs = 0;
    var storeJobs = 0;
    for (final entry in yaml.entries) {
      if (entry.value is! Map || entry.value['script'] is! List) {
        continue;
      }
      for (final script in entry.value['script'] as List) {
        if (script is! String || !script.contains('bundle exec fastlane ')) {
          continue;
        }
        final command =
            script.substring(script.indexOf('bundle exec fastlane '));
        final store = command.contains('fastlane ios_store ') ||
            (command.contains('fastlane android ') &&
                command.contains('distribution:store'));
        if (store) {
          storeJobs++;
        } else {
          internalJobs++;
        }
        // 用 shell 函数截获参数，验证实际变量展开，不启动构建或访问外部服务。
        for (final override in ['', 'false', 'true']) {
          final result = await Process.run(
              'bash',
              [
                '-c',
                'bundle() { printf "%s\\n" "\$@"; }; $command',
              ],
              environment: {'ENABLE_DEVTOOL': override},
              includeParentEnvironment: false);
          expect(result.exitCode, 0, reason: '${result.stderr}');
          final arguments = result.stdout.toString().split('\n');
          if (store) {
            expect(arguments, isNot(contains('enable_devtool:true')));
            expect(arguments, contains('enable_devtool:false'));
          } else if (command.contains('upload_testflight:true')) {
            expect(arguments, isNot(contains('enable_devtool:false')));
          } else {
            expect(arguments, contains('enable_devtool:true'),
                reason: entry.key);
          }
          if (command.contains('fastlane android ')) {
            expect(arguments, contains('distribution:internal'));
          }
        }
      }
    }
    expect(internalJobs, 6);
    expect(storeJobs, 0);
  });
}
