import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 用真实 Fastfile 解析参数；构建、归档、FIR 和通知全部替身，默认测试不访问外部服务。
  const laneHarness = r'''
require 'json'
def desc(*); end
def lane(name, &block); ($lanes ||= {})[name.to_s] = block; end
alias private_lane lane
load File.join(ARGV[0], 'fastlane/Fastfile')
# Keep the real CI validation and lane dispatch, but replace the compiler.
module MSXDiagnosticArchiveBuild
  def self.flutter(_prefix, args, root:, key:)
    raise 'Missing fixture key' unless key == ENV[KEY_NAME]
    fvm_flutter(args)
  end
  def self.gradle(args, root:, key:)
    raise 'Missing fixture key' unless key == ENV[KEY_NAME]
    sh("android/gradlew", *args)
  end
end
module UI
  def self.message(*); end
  def self.success(*); end
  def self.user_error!(message); raise message; end
end
module MSXAndroidStoreArtifacts
  def self.test_apk(**options); $test_apk = options; "/fixture/MSXPro-test.apk"; end
  def self.prepare(**options); $prepared = options; '/fixture/symbols'; end
  def self.finish(**options); $archived = options; "/fixture/store.#{options.fetch(:format)}"; end
end
def load_local_fastlane_env; end
def sync_store_source!; $sync_calls += 1; end
def local_display_build_sequence; '42'; end
def write_build_number_file(*); end
def ensure_l10n_generated; end
def fvm_flutter(args)
  $flutter << args
  if args.first == 'build'
    $build_signing = ENV['MSX_ANDROID_UNSIGNED_AAB']
    $build_number_property = ENV['ORG_GRADLE_PROJECT_build-number']
    $build_name_property = ENV['ORG_GRADLE_PROJECT_build-name']
    raise 'fixture build failure' if ENV['FIXTURE_BUILD_FAILURE'] == 'true'
  end
end
def latest_artifact(*); '/fixture/internal.apk'; end
def sh(*args); $gradle << args; end
def system(*); true; end
def notify_local_build(**); $notifications += 1; end
def android(options); $lanes.fetch('android').call(options); end
$flutter = []; $gradle = []; $notifications = 0; $sync_calls = 0
options = JSON.parse(ARGV[1], symbolize_names: true)
error = nil
begin
  $lanes.fetch(ARGV[2]).call(options)
rescue => e
  error = e.message
end
puts JSON.generate(error: error, flutter: $flutter, gradle: $gradle,
  optimize: ENV['CI_ANDROID_OPTIMIZE'], prepared: $prepared, archived: $archived,
  build_signing: $build_signing, restored_signing: ENV['MSX_ANDROID_UNSIGNED_AAB'],
  build_number_property: $build_number_property, build_name_property: $build_name_property,
  restored_build_number: ENV['ORG_GRADLE_PROJECT_build-number'],
  restored_build_name: ENV['ORG_GRADLE_PROJECT_build-name'],
  notifications: $notifications, sync_calls: $sync_calls, test_apk: $test_apk)
''';

  Future<Map<String, dynamic>> runLane(Map<String, dynamic> options,
      {bool ci = false, String lane = 'android', bool failBuild = false,
      String ambientUnsigned = 'false'}) async {
    final result = await Process.run('ruby', [
      '-e',
      laneHarness,
      Directory.current.path,
      jsonEncode({'build_number': '1800000000', ...options}),
      lane,
    ], environment: {
      'CI': ci ? 'true' : '',
      'GITLAB_CI': ci ? 'true' : '',
      'CI_COMMIT_REF_PROTECTED': 'true',
      'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
      'CI_ANDROID_OPTIMIZE': 'false',
      'MSX_ANDROID_UNSIGNED_AAB': ambientUnsigned,
      'FIXTURE_BUILD_FAILURE': failBuild.toString(),
      'ORG_GRADLE_PROJECT_build-number': 'fixture-previous-number',
      'ORG_GRADLE_PROJECT_build-name': 'fixture-previous-name',
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout as String) as Map<String, dynamic>;
  }

  for (final ci in [false, true]) {
    test('Store AAB 强制 R8 和 Dart 混淆，CI=$ci', () async {
      final data = await runLane({
        'netenv': 'prd',
        'optimize': 'false',
        'split_per_abi': 'true',
        'enable_devtool': 'true',
        'build_name': '2.0.0',
      }, ci: ci);
      expect(data['error'], isNull);
      expect(data['optimize'], 'true');
      final commands = (data['flutter'] as List).cast<List<dynamic>>();
      final build = commands.singleWhere((args) => args.first == 'build');
      expect(build.take(2), ['build', 'appbundle']);
      expect(
          build,
          containsAll([
            '--release',
            'MSXProPlay',
            '--obfuscate',
            '--split-debug-info=/fixture/symbols/dart',
            '--target-platform=android-arm64',
            '--dart-define=MSXEnv=prd',
            '--dart-define=ENABLE_DEVTOOL=false',
            '--dart-define=MSX_PACKAGE_PURPOSE=store',
            '--build-number=1800000000',
            '--build-name=2.0.0',
          ]));
      expect(data['gradle'], isEmpty);
      expect(data['archived']['flavor'], 'MSXProPlay');
      expect(data['notifications'], 0);
      expect(data['build_signing'], 'true');
      expect(data['archived']['unsigned'], true);
      expect(data['archived']['version_name'], '2.0.0');
      expect(data['build_number_property'], '1800000000');
      expect(data['build_name_property'], '2.0.0');
      expect(data['restored_build_number'], 'fixture-previous-number');
      expect(data['restored_build_name'], 'fixture-previous-name');
    });
  }

  test('android_store 快捷入口沿用同一 Store 构建分支', () async {
    final data = await runLane({}, lane: 'android_store');
    expect(data['error'], isNull);
    expect(data['optimize'], 'true');
    expect(data['archived']['flavor'], 'MSXProPlay');
    expect(data['build_signing'], 'true');
  });

  // 默认版本跟随 Android 配置，避免升级版本时误报；构建参数与归档仍须一致。
  final androidVersion = RegExp(r"\bversionName\s*:\s*'([^']+)'")
      .firstMatch(File('android/config.gradle').readAsStringSync())
      ?.group(1);

  // 正式 APK 与正式 AAB 共用生产配置，但文件格式和签名策略必须分开固定。
  for (final lane in ['android', 'android_apk']) {
    test('$lane 正式 APK 使用签名且保留正式包用途', () async {
      final data = await runLane({
        'netenv': 'prd',
        'format': 'apk',
        'enable_devtool': 'true',
      }, lane: lane);
      expect(data['error'], isNull);
      final build = (data['flutter'] as List)
          .cast<List<dynamic>>()
          .singleWhere((args) => args.first == 'build');
      expect(build.take(2), ['build', 'apk']);
      expect(build, containsAll([
        '--release',
        'MSXProPlay',
        '--dart-define=MSXEnv=prd',
        '--dart-define=ENABLE_DEVTOOL=false',
        '--dart-define=MSX_PACKAGE_PURPOSE=store',
        '--obfuscate',
      ]));
      expect(data['build_signing'], 'false');
      expect(data['build_number_property'], '1800000000');
      expect(androidVersion, isNotNull, reason: 'Android 配置必须声明默认版本');
      expect(build, contains('--build-name=$androidVersion'));
      expect(data['build_name_property'], androidVersion);
      expect(data['archived']['unsigned'], false);
      expect(data['archived']['format'], 'apk');
      expect(data['archived']['version_name'], androidVersion);
      expect(data['notifications'], 0);
    });
  }

  test('android_apk 默认固定为生产签名 APK', () async {
    final data = await runLane({}, lane: 'android_apk');
    expect(data['error'], isNull);
    expect(data['build_signing'], 'false');
    expect(data['archived']['format'], 'apk');
  });

  for (final failBuild in [false, true]) {
    test('正式 APK 隔离外部无签名变量，失败=$failBuild', () async {
      final data = await runLane({}, lane: 'android_apk',
          ambientUnsigned: 'true', failBuild: failBuild);
      expect(data['build_signing'], 'false');
      expect(data['restored_signing'], 'true');
      expect(data['restored_build_number'], 'fixture-previous-number');
      expect(data['restored_build_name'], 'fixture-previous-name');
      expect(data['error'], failBuild ? 'fixture build failure' : isNull);
      if (failBuild) expect(data['archived'], isNull);
    });
  }

  for (final scenario in [
    {'lane': 'android', 'netenv': 'prd', 'unsigned': 'false'},
    {'lane': 'android_store', 'unsigned': 'false'},
    {'lane': 'android_store', 'format': 'apk'},
    {'lane': 'android_store', 'build_type': 'debug'},
    {'lane': 'android_apk', 'unsigned': 'true'},
    {'lane': 'android_apk', 'format': 'aab'},
    {'lane': 'android_apk', 'netenv': 'test'},
    {'lane': 'android_apk', 'distribution': 'internal'},
    {'lane': 'android_apk', 'build_type': 'debug'},
    {'lane': 'android', 'netenv': 'prd', 'format': 'zip'},
  ]) {
    test('正式打包入口拒绝混淆格式或签名 $scenario', () async {
      final options = Map<String, dynamic>.from(scenario);
      final lane = options.remove('lane') as String;
      final data = await runLane(options, lane: lane);
      expect(data['error'], isNotNull);
      expect(data['flutter'], isEmpty);
      expect(data['gradle'], isEmpty);
      expect(data['archived'], isNull);
      expect(data['sync_calls'], 0);
    });
  }

  // 实际执行 lane 参数分支，确保配置只传给 AAB 构建，成功或失败后均恢复环境。
  for (final lane in ['android', 'android_store']) {
    test('$lane 显式无签名 AAB 传递配置并标记产物', () async {
      final data =
          await runLane({'netenv': 'prd', 'unsigned': 'true'}, lane: lane);
      expect(data['error'], isNull);
      expect(data['build_signing'], 'true');
      expect(data['restored_signing'], 'false');
      expect(data['archived']['unsigned'], true);
      expect(data['optimize'], 'true');
    });
  }

  test('无签名 AAB 构建失败后恢复签名环境', () async {
    final data =
        await runLane({'netenv': 'prd', 'unsigned': 'true'}, failBuild: true);
    expect(data['error'], 'fixture build failure');
    expect(data['restored_signing'], 'false');
    expect(data['archived'], isNull);
  });

  for (final options in [
    {'netenv': 'prd', 'distribution': 'internal', 'unsigned': 'true'},
    {'netenv': 'test', 'unsigned': 'true'},
    {'netenv': 'prd', 'unsigned': 'tru'},
  ]) {
    test('无签名参数拒绝不适用的组合 $options', () async {
      final data = await runLane(options);
      expect(data['error'], isNotNull);
      expect(data['flutter'], isEmpty);
      expect(data['gradle'], isEmpty);
    });
  }

  test('生产环境 internal 包仍输出 APK，保留显式 optimize 参数', () async {
    final data = await runLane({
      'netenv': 'prd',
      'distribution': 'internal',
      'optimize': 'true',
      'split_per_abi': 'false',
    });
    expect(data['error'], isNull);
    final build = (data['flutter'] as List)
        .cast<List<dynamic>>()
        .singleWhere((args) => args.first == 'build');
    expect(build.take(2), ['build', 'apk']);
    expect(build, isNot(contains('--obfuscate')));
    expect(data['archived'], isNull);
    expect(data['notifications'], 1);
  });

  test('测试 internal 包保留 arm64 Gradle APK 流程，默认关闭优化', () async {
    final data = await runLane({'netenv': 'test', 'build_type': 'internal'});
    expect(data['error'], isNull);
    expect(data['optimize'], 'false');
    expect((data['gradle'] as List).single, contains('assembleMSXTestInternal'));
    expect(data['archived'], isNull);
    expect(data['sync_calls'], 0);
  });

  test('android_store 在构建前同步源码', () async {
    final data = await runLane({}, lane: 'android_store');
    expect(data['error'], isNull);
    expect(data['sync_calls'], 1);
    expect(data['archived'], isNotNull);
  });

  for (final options in [
    {'netenv': 'test', 'distribution': 'store'},
    {'netenv': 'prd', 'distribution': 'store', 'build_type': 'debug'},
    {'netenv': 'prd', 'flavor': 'MSXTest'},
    {'netenv': 'prd', 'upload_fir': 'true'},
  ]) {
    test('Store 拒绝不适用的参数 $options', () async {
      final data = await runLane(options);
      expect(data['error'], isNotNull);
      expect(data['flutter'], isEmpty);
      expect(data['gradle'], isEmpty);
      expect(data['archived'], isNull);
    });
  }

  // 执行实际 lane 的参数校验，错误环境组合必须在任何 Flutter/Gradle 命令之前被拒绝。
  for (final netenv in ['develop', 'test', 'pre']) {
    for (final flavor in ['MSXPro', 'MSXProPlay']) {
      test('$netenv 环境禁止使用 $flavor 正式包身份', () async {
        final data = await runLane({
          'netenv': netenv,
          'flavor': flavor,
          'build_type': 'internal',
          'distribution': 'internal',
        }, ci: true);
        expect(data['error'], contains('禁止使用正式 flavor'));
        expect(data['flutter'], isEmpty);
        expect(data['gradle'], isEmpty);
      });
    }
  }

  for (final flavor in ['MSXTest', 'MSXTestPlay']) {
    test('测试环境显式选择 $flavor 时仍构建测试 Internal APK', () async {
      final data = await runLane({
        'netenv': 'test',
        'flavor': flavor,
        'build_type': 'internal',
        'distribution': 'internal',
      }, ci: true);
      expect(data['error'], isNull);
      expect((data['gradle'] as List).single, contains('assemble${flavor}Internal'));
    });
  }

  // 本地与 CI 共用交付入口，测试、预发和开发构建均采用测试名称。
  for (final ci in [false, true]) {
    for (final config in [
      {'netenv': 'test', 'build_type': 'internal'},
      {'netenv': 'pre', 'build_type': 'release'},
      {'netenv': 'develop', 'build_type': 'debug'},
    ]) {
      test('内部分发交付测试文件名 $config CI=$ci', () async {
        final data = await runLane(config, ci: ci);
        expect(data['error'], isNull);
        expect(data['test_apk']['source'], '/fixture/internal.apk');
        expect(data['test_apk']['flavor'], 'MSXTest');
        expect(data['test_apk']['build_type'], config['build_type']);
      });
    }
  }

  // 正式渠道改名后仍使用原有发布策略；旧 flavor 参数在任何构建前被拒绝。
  for (final flavor in ['MSXPro', 'MSXProPlay']) {
    test('正式 MSX flavor $flavor 保留无签名 AAB 流程', () async {
      final data = await runLane({'netenv': 'prd', 'flavor': flavor});
      expect(data['error'], isNull);
      final build = (data['flutter'] as List)
          .cast<List<dynamic>>()
          .singleWhere((args) => args.first == 'build');
      expect(build.take(2), ['build', 'appbundle']);
      expect(build, containsAll(['--flavor', flavor]));
      expect(data['build_signing'], 'true');
      expect(data['archived']['unsigned'], isTrue);
    });
  }

  // 产物与符号归档使用临时目录中的假文件；验证陈旧产物隔离和缺失文件的失败路径。
  const artifactsHarness = r'''
require File.join(ARGV[0], 'fastlane/android_store_artifacts')
scenario = ARGV[1]
Dir.mktmpdir('android-store-fixture-') do |root|
  flavor = 'MSXProPlay'
  format = scenario.include?('apk') ? 'apk' : 'aab'
  bundle_dir = File.join(root, 'build/app/outputs/bundle/msxProPlayRelease')
  apk_dir = File.join(root, 'build/app/outputs/flutter-apk')
  mapping_dir = File.join(root, 'build/app/outputs/mapping/MSXProPlayRelease')
  unrelated = File.join(root, 'build/app/outputs/mapping/MSXTestRelease')
  [bundle_dir, apk_dir, mapping_dir, unrelated].each { |path| FileUtils.mkdir_p(path) }
  bundle = format == 'aab' ? File.join(bundle_dir, 'app.aab') : File.join(apk_dir, 'app-msxproplay-release.apk')
  other_package = format == 'aab' ? File.join(apk_dir, 'app-msxproplay-release.apk') : File.join(bundle_dir, 'app.aab')
  File.write(other_package, 'other format')
  File.write(File.join(apk_dir, 'app-msxtest-release.apk'), 'test apk')
  File.write(bundle, 'stale')
  File.write(File.join(mapping_dir, 'mapping.txt'), 'stale')
  File.write(File.join(unrelated, 'mapping.txt'), 'preserved')
  directory = MSXAndroidStoreArtifacts.prepare(root: root, flavor: flavor, build_number: '1800000000', format: format)
  another = MSXAndroidStoreArtifacts.prepare(root: root, flavor: flavor, build_number: '1800000000', format: format)
  raise 'Symbols directory overwritten' if directory == another
  raise 'Stale AAB retained' if File.exist?(bundle)
  raise 'Stale mapping retained' if File.exist?(mapping_dir)
  raise 'Other flavor touched' unless File.read(File.join(unrelated, 'mapping.txt')) == 'preserved'
  raise 'Other format touched' unless File.read(other_package) == 'other format'
  raise 'Test APK touched' unless File.read(File.join(apk_dir, 'app-msxtest-release.apk')) == 'test apk'
  File.write(bundle, 'fresh') unless ['missing aab', 'missing apk'].include?(scenario)
  File.write(File.join(directory, 'dart/app.android-arm64.symbols'), 'symbols') unless scenario == 'missing dart'
  unless scenario == 'missing r8'
    FileUtils.mkdir_p(mapping_dir)
    File.write(File.join(mapping_dir, 'mapping.txt'), 'fresh mapping')
  end
  error = nil
  begin
    result = MSXAndroidStoreArtifacts.finish(root: root, flavor: flavor,
      build_number: '1800000000', directory: directory, version_name: '2.3.4', unsigned: format == 'aab', format: format)
  rescue => e
    error = e.message
  end
  if ['success', 'unsigned', 'signed apk'].include?(scenario)
    raise error if error
    raise 'Bundle not copied' unless File.read(result) == 'fresh'
    raise 'Mapping not copied' unless File.read(File.join(directory, 'r8/mapping.txt')) == 'fresh mapping'
    metadata = JSON.parse(File.read(File.join(directory, 'build-info.json')))
    raise 'Wrong build metadata' unless metadata['version_code'] == '1800000000' && metadata['dart_obfuscation']
    raise 'Wrong signing metadata' unless metadata['signed'] == (format == 'apk')
    raise 'Wrong format metadata' unless metadata['format'] == format
    raise 'Wrong artifact checksum' unless metadata["#{format}_sha256"] == Digest::SHA256.file(result).hexdigest
    expected_name = "MSXPro-2.3.4.#{format}"
    raise 'Wrong delivery filename' unless File.basename(result) == expected_name
    raise 'Wrong metadata filename' unless metadata['bundle'] == expected_name
    raise 'Wrong version name' unless metadata['version_name'] == '2.3.4'
  else
    expected = {'missing aab' => 'AAB', 'missing apk' => 'APK', 'missing dart' => 'SYMBOLS', 'missing r8' => 'mapping.txt'}
    raise 'Missing artifact accepted' unless error && error.include?(expected.fetch(scenario))
  end
end
''';
  for (final scenario in [
    'success',
    'unsigned',
    'signed apk',
    'missing aab',
    'missing apk',
    'missing dart',
    'missing r8'
  ]) {
    test('Store 产物与符号归档 $scenario', () async {
      final result = await Process.run('ruby', [
        '-e',
        artifactsHarness,
        Directory.current.path,
        scenario,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });
  }

  test('Release 资源压缩在本地与 CI 都跟随强制优化标志', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(gradle, contains('isShrinkResources = ciAndroidOptimize'));
    expect(
        gradle, contains('isMinifyEnabled = !isCiBuild || ciAndroidOptimize'));
    expect(gradle, contains('ndk.debugSymbolLevel = "SYMBOL_TABLE"'));
  });
}
