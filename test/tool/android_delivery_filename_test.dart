import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 命名版本必须与构建来源一致，缺失或非法值应失败，不能退回无版本文件名。
  test('正式版本来源与非法版本校验', () async {
    final result = await Process.run('ruby', [
      '-e',
      r'''
require File.join(ARGV[0], 'fastlane/android_store_artifacts')
Dir.mktmpdir('android-version-') do |root|
  FileUtils.mkdir_p(File.join(root, 'android'))
  config = File.join(root, 'android/config.gradle')
  File.write(config, "versionName : '1.10.1'")
  raise 'Wrong default version' unless MSXAndroidStoreArtifacts.version_name(root: root) == '1.10.1'
  raise 'Override ignored' unless MSXAndroidStoreArtifacts.version_name(root: root, explicit: '2.0.0-rc.1') == '2.0.0-rc.1'
  File.write(config, 'android = [:]')
  [nil, '', '../2.0.0', '2/0', "2\n", '2 0'].each do |value|
    begin
      MSXAndroidStoreArtifacts.version_name(root: root, explicit: value)
      raise 'Invalid version accepted'
    rescue => error
      raise unless error.message == 'Android 版本号无效，无法命名正式包'
    end
  end
end
''',
      Directory.current.path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  // 使用临时包体验证真实归档逻辑，不运行构建或连接分发服务。
  for (final buildType in ['internal', 'release', 'debug']) {
    test('$buildType 内部分发使用固定名称且保留原始包体', () async {
      final result = await Process.run('ruby', [
        '-e',
        r'''
require File.join(ARGV[0], 'fastlane/android_store_artifacts')
Dir.mktmpdir('android-delivery-') do |root|
  source = File.join(root, 'app-MSXTest-arm64-v8a.apk')
  File.write(source, 'first build')
  options = {root: root, source: source, flavor: 'MSXTest', build_type: ARGV[1]}
  path = MSXAndroidStoreArtifacts.test_apk(**options)
  expected = File.join(root, 'ci-artifacts/android/MSXTest', ARGV[1], 'MSXPro-test.apk')
  raise 'Wrong filename' unless path == expected
  raise 'Package changed' unless File.read(path) == 'first build'
  raise 'Original removed' unless File.read(source) == 'first build'
  File.write(source, 'next build')
  MSXAndroidStoreArtifacts.test_apk(**options)
  raise 'Stale delivery' unless File.read(path) == 'next build'
  other = MSXAndroidStoreArtifacts.test_apk(**options.merge(flavor: 'MSXTestPlay'))
  raise 'Flavors overwrite each other' if other == path
  File.delete(source)
  begin
    MSXAndroidStoreArtifacts.test_apk(**options)
    raise 'Missing source accepted'
  rescue => error
    raise unless error.message == '测试 APK 不存在'
  end
  raise 'Existing delivery changed on failure' unless File.read(path) == 'next build'
end
''',
        Directory.current.path,
        buildType,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });
  }

  // 执行真实 lane 和真实归档，仅替换编译与通知；验证本地/CI 最终交付路径。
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
  def self.success(message); $success = message; end
  def self.user_error!(message); raise message; end
end
def load_local_fastlane_env; end
def local_display_build_sequence; nil; end
def write_build_number_file(*); end
def ensure_l10n_generated; end
def notify_local_build(**); end
def system(*args); $opened = args.last; true; end
def fixture_build
  options = $options
  store = options[:netenv] == 'prd'
  flavor = store ? 'MSXProPlay' : 'MSXTest'
  format = options[:format] || 'apk'
  type = options[:build_type]
  relative = if store && format == 'aab'
    "build/app/outputs/bundle/#{flavor}Release/app-#{flavor}-release.aab"
  elsif type == 'internal'
    "build/app/outputs/apk/#{flavor}/internal/app-#{flavor}-arm64-v8a-internal.apk"
  else
    "build/app/outputs/flutter-apk/app-#{flavor.downcase}-release.apk"
  end
  $source = File.join(PROJECT_ROOT, relative)
  FileUtils.mkdir_p(File.dirname($source))
  File.write($source, 'fixture package')
  return unless store
  symbols = Dir.glob(File.join(PROJECT_ROOT, 'artifacts/**/dart')).first
  File.write(File.join(symbols, 'app.android-arm64.symbols'), 'fixture symbols')
  mapping = File.join(PROJECT_ROOT, "build/app/outputs/mapping/#{flavor}Release")
  FileUtils.mkdir_p(mapping)
  File.write(File.join(mapping, 'mapping.txt'), 'fixture mapping')
end
# 保留真实 Sentry 参数注入，确认命名测试使用的临时项目与正式构建输入一致。
def verify_sentry_build(args, gradle: false)
  defines = if gradle
    encoded = args.find { |arg| arg.start_with?('-Pdart-defines=') }
    raise 'Missing Gradle defines' unless encoded
    encoded.delete_prefix('-Pdart-defines=').split(',').map { |value| Base64.strict_decode64(value) }
  else
    args.filter_map { |arg| arg.delete_prefix('--dart-define=') if arg.start_with?('--dart-define=') }
  end
  environment = {'test' => 'qa', 'pre' => 'preproduction', 'prd' => 'production'}.fetch($options[:netenv])
  version = $options[:build_name] || '3.2.1'
  expected = [
    $options[:netenv] == 'test' ? 'SENTRY_DSN=' : 'SENTRY_DSN=https://public@example.invalid/1',
    "SENTRY_ENVIRONMENT=#{environment}",
    "SENTRY_RELEASE=msx@#{version}+1800000000",
    $options[:netenv] == 'test' ? 'SENTRY_TRACES_SAMPLE_RATE=0.0' : 'SENTRY_TRACES_SAMPLE_RATE=1.0'
  ]
  raise 'Missing Sentry build defines' unless (expected - defines).empty?
end
def fvm_flutter(args)
  return unless args.first == 'build'
  verify_sentry_build(args)
  if $options[:netenv] == 'prd'
    expected = $options[:build_name] || '3.2.1'
    raise 'Build version mismatch' unless args.include?("--build-name=#{expected}") && ENV['ORG_GRADLE_PROJECT_build-name'] == expected
  end
  fixture_build
end
def sh(*args)
  verify_sentry_build(args, gradle: true)
  fixture_build
end
$options = JSON.parse(ARGV[1], symbolize_names: true)
Dir.mktmpdir('android-lane-delivery-') do |root|
  Object.send(:remove_const, :PROJECT_ROOT)
  Object.const_set(:PROJECT_ROOT, root)
  FileUtils.mkdir_p(File.join(root, 'android'))
  File.write(File.join(root, 'android/config.gradle'), "ext { android = [versionName : '3.2.1'] }")
  # 真实 lane 也会读取 Flutter 版本及 Sentry 配置；仅补齐夹具，不跳过生产校验。
  File.write(File.join(root, 'pubspec.yaml'), "name: fixture\nversion: 3.2.1+56\n")
  FileUtils.mkdir_p(File.join(root, 'config'))
  sentry_config = JSON.parse(File.read(File.join(ARGV[0], 'config/sentry.build.json')))
  sentry_config['SENTRY_DSN'] = 'https://public@example.invalid/1'
  File.write(File.join(root, 'config/sentry.build.json'), JSON.generate(sentry_config))
  $lanes.fetch('android').call($options.merge(build_number: '1800000000'))
  paths = Dir.glob(File.join(root, '**/MSXPro*')).select { |p| File.file?(p) }
  raise 'Expected one delivery file' unless paths.length == 1
  artifact = paths.first
  raise 'Delivery differs from original' unless File.read(artifact) == File.read($source)
  raise 'Success message uses original path' unless $success.include?(artifact)
  if ENV['CI'].to_s.empty?
    raise 'Local directory not opened' unless $opened == File.dirname(artifact)
  else
    raise 'CI opened local directory' if $opened
  end
  puts JSON.generate(name: File.basename(artifact), relative: artifact.delete_prefix(root + '/'))
end
''';
  for (final ci in [false, true]) {
    for (final scenario in [
      {'netenv': 'test', 'build_type': 'internal'},
      {'netenv': 'pre', 'build_type': 'release'},
      {'netenv': 'prd', 'build_type': 'release', 'format': 'apk'},
      {'netenv': 'prd', 'build_type': 'release', 'format': 'aab'},
      {
        'netenv': 'prd',
        'build_type': 'release',
        'format': 'apk',
        'build_name': '4.5.6'
      },
      {
        'netenv': 'prd',
        'build_type': 'release',
        'format': 'aab',
        'build_name': '4.5.6'
      },
    ]) {
      test('真实交付命名 $scenario CI=$ci', () async {
        final result = await Process.run('ruby', [
          '-e',
          laneHarness,
          Directory.current.path,
          jsonEncode(scenario),
        ], environment: {
          'CI': ci ? 'true' : '',
          'GITLAB_CI': ci ? 'true' : '',
          'CI_COMMIT_REF_PROTECTED': 'true',
          'SENTRY_DSN': 'https://public@example.invalid/1',
          'SENTRY_ENABLED': 'true',
          'SENTRY_TRACES_SAMPLE_RATE': '1',
          'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
        });
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final data = jsonDecode(result.stdout as String) as Map;
        final store = scenario['netenv'] == 'prd';
        final expected = store
            ? 'MSXPro-${scenario['build_name'] ?? '3.2.1'}.${scenario['format']}'
            : 'MSXPro-test.apk';
        expect(data['name'], expected);
        if (!store) {
          expect(data['relative'],
              'ci-artifacts/android/MSXTest/${scenario['build_type']}/$expected');
        }
      });
    }
  }
}
