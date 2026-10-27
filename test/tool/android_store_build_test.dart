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
module UI
  def self.message(*); end
  def self.success(*); end
  def self.user_error!(message); raise message; end
end
module MSXAndroidStoreArtifacts
  def self.prepare(**options); $prepared = options; '/fixture/symbols'; end
  def self.finish(**options); $archived = options; '/fixture/store.aab'; end
end
def load_local_fastlane_env; end
def sync_store_source!; $sync_calls += 1; end
def local_display_build_sequence; '42'; end
def write_build_number_file(*); end
def ensure_l10n_generated; end
def fvm_flutter(args); $flutter << args; end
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
  notifications: $notifications, sync_calls: $sync_calls)
''';

  Future<Map<String, dynamic>> runLane(Map<String, dynamic> options,
      {bool ci = false, String lane = 'android'}) async {
    final result = await Process.run('ruby', [
      '-e',
      laneHarness,
      Directory.current.path,
      jsonEncode({'build_number': '1800000000', ...options}),
      lane,
    ], environment: {
      'CI': ci ? 'true' : '',
      'GITLAB_CI': ci ? 'true' : '',
      'CI_ANDROID_OPTIMIZE': 'false',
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
            'JuProGp',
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
      expect(data['archived']['flavor'], 'JuProGp');
      expect(data['notifications'], 0);
    });
  }

  test('android_store 快捷入口沿用同一 Store 构建分支', () async {
    final data = await runLane({}, lane: 'android_store');
    expect(data['error'], isNull);
    expect(data['optimize'], 'true');
    expect(data['archived']['flavor'], 'JuProGp');
  });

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
    expect((data['gradle'] as List).single, contains('assembleJuTestInternal'));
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
    {'netenv': 'prd', 'flavor': 'JuTest'},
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
    for (final flavor in ['JuPro', 'JuProGp']) {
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

  for (final flavor in ['JuTest', 'JuTestGp']) {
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

  // 产物与符号归档使用临时目录中的假文件；验证陈旧产物隔离和缺失文件的失败路径。
  const artifactsHarness = r'''
require File.join(ARGV[0], 'fastlane/android_store_artifacts')
scenario = ARGV[1]
Dir.mktmpdir('android-store-fixture-') do |root|
  flavor = 'JuProGp'
  bundle_dir = File.join(root, 'build/app/outputs/bundle/juProGpRelease')
  mapping_dir = File.join(root, 'build/app/outputs/mapping/JuProGpRelease')
  unrelated = File.join(root, 'build/app/outputs/mapping/JuTestRelease')
  [bundle_dir, mapping_dir, unrelated].each { |path| FileUtils.mkdir_p(path) }
  bundle = File.join(bundle_dir, 'app.aab')
  File.write(bundle, 'stale')
  File.write(File.join(mapping_dir, 'mapping.txt'), 'stale')
  File.write(File.join(unrelated, 'mapping.txt'), 'preserved')
  directory = MSXAndroidStoreArtifacts.prepare(root: root, flavor: flavor, build_number: '1800000000')
  another = MSXAndroidStoreArtifacts.prepare(root: root, flavor: flavor, build_number: '1800000000')
  raise 'Symbols directory overwritten' if directory == another
  raise 'Stale AAB retained' if File.exist?(bundle)
  raise 'Stale mapping retained' if File.exist?(mapping_dir)
  raise 'Other flavor touched' unless File.read(File.join(unrelated, 'mapping.txt')) == 'preserved'
  File.write(bundle, 'fresh') unless scenario == 'missing aab'
  File.write(File.join(directory, 'dart/app.android-arm64.symbols'), 'symbols') unless scenario == 'missing dart'
  unless scenario == 'missing r8'
    FileUtils.mkdir_p(mapping_dir)
    File.write(File.join(mapping_dir, 'mapping.txt'), 'fresh mapping')
  end
  error = nil
  begin
    result = MSXAndroidStoreArtifacts.finish(root: root, flavor: flavor,
      build_number: '1800000000', directory: directory)
  rescue => e
    error = e.message
  end
  if scenario == 'success'
    raise error if error
    raise 'Bundle not copied' unless File.read(result) == 'fresh'
    raise 'Mapping not copied' unless File.read(File.join(directory, 'r8/mapping.txt')) == 'fresh mapping'
    metadata = JSON.parse(File.read(File.join(directory, 'build-info.json')))
    raise 'Wrong build metadata' unless metadata['version_code'] == '1800000000' && metadata['dart_obfuscation']
  else
    expected = {'missing aab' => 'AAB', 'missing dart' => 'SYMBOLS', 'missing r8' => 'mapping.txt'}
    raise 'Missing artifact accepted' unless error && error.include?(expected.fetch(scenario))
  end
end
''';
  for (final scenario in [
    'success',
    'missing aab',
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
