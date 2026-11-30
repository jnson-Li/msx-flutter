import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  // 对真实工程的临时副本运行签名配置，不读取证书、不修改源工程、不执行 Xcode。
  const harness = r'''
require 'tmpdir'
require 'time'
require 'fileutils'
require File.join(ARGV[0], 'scripts/configure_ci_ios_signing')
scenario = ARGV[1]
Dir.mktmpdir('ci-signing-') do |dir|
  project_path = File.join(dir, 'MSX.xcodeproj')
  FileUtils.cp_r(File.join(ARGV[0], 'ios/MSX.xcodeproj'), project_path)
  store = scenario == 'appstore'
  testflight = scenario == 'testflight'
  export_file = store ? 'ios/ExportOptionsAppStore.plist' : testflight ? 'ios/ExportOptionsTestFlight.plist' : 'ios/ExportOptionsDev.plist'
  export_path = File.join(dir, 'export.plist')
  FileUtils.cp(File.join(ARGV[0], export_file), export_path)
  export_identity = Xcodeproj::Plist.read_from_path(export_path)
  team = export_identity.fetch('teamID')
  bundle_id = export_identity.fetch('provisioningProfiles').keys.first
  profile = {
    'Name' => 'CI fixture profile', 'UUID' => 'fixture-uuid',
    'TeamIdentifier' => [team], 'ApplicationIdentifierPrefix' => [team],
    'ExpirationDate' => Time.now.utc + 86400,
    'Entitlements' => {'application-identifier' => "#{team}.#{bundle_id}", 'get-task-allow' => false}
  }
  profile['ProvisionedDevices'] = ['fixture-device'] unless store || testflight
  case scenario
  when 'wrong team'; profile['TeamIdentifier'] = ['wrong']
  when 'wrong app'; profile['Entitlements']['application-identifier'] = "#{team}.other"
  when 'expired'; profile['ExpirationDate'] = Time.now.utc - 86400
  when 'development'; profile['Entitlements']['get-task-allow'] = true
  when 'wrong method'; profile.delete('ProvisionedDevices')
  end
  profile_path = File.join(dir, 'profile.plist')
  Xcodeproj::Plist.write_to_path(profile, profile_path)
  original = File.binread(File.join(project_path, 'project.pbxproj'))
  original_export = File.binread(export_path)
  project = Xcodeproj::Project.open(project_path)
  configured_names = store ? %w[Release-Store] : testflight ? %w[Release] : %w[Profile Release]
  preserved = project.targets.flat_map { |t| t.build_configurations.reject { |c| t.name == 'MSX' && configured_names.include?(c.name) }.map { |c| [t.name, c.name, c.build_settings] } }
  error = nil
  begin
    MSXCiIosSigning.configure(project_path, profile_path, export_path, build_configuration: testflight ? 'Release' : nil)
  rescue => e
    error = e
  end
  if %w[adhoc appstore testflight].include?(scenario)
    raise error if error
    updated = Xcodeproj::Project.open(project_path)
    preserved.each do |target, name, settings|
      actual = updated.targets.find { |t| t.name == target }.build_configurations.find { |c| c.name == name }.build_settings
      raise 'Unrelated configuration modified' unless actual == settings
    end
    updated.targets.find { |t| t.name == 'MSX' }.build_configurations.each do |config|
      next unless (store ? %w[Release-Store] : testflight ? %w[Release] : %w[Profile Release]).include?(config.name)
      settings = config.build_settings
      raise 'Wrong app identifier' unless settings['PRODUCT_BUNDLE_IDENTIFIER'] == bundle_id
      raise 'Wrong profile' unless settings['PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]'] == 'fixture-uuid'
      raise 'Legacy profile remains' if settings.key?('PROVISIONING_PROFILE') || settings.key?('PROVISIONING_PROFILE_SPECIFIER')
      raise 'Wrong signing identity' unless settings['CODE_SIGN_IDENTITY[sdk=iphoneos*]'] == 'Apple Distribution'
      raise 'CI signing must remain manual' unless settings['CODE_SIGN_STYLE'] == 'Manual'
    end
    export_bundle_id = bundle_id
    raise 'Export profile mismatch' unless Xcodeproj::Plist.read_from_path(export_path)['provisioningProfiles'][export_bundle_id] == 'fixture-uuid'
  else
    expected_errors = {
      'wrong team' => 'Profile team mismatch',
      'wrong app' => 'Profile app identifier mismatch',
      'expired' => 'Expired provisioning profile',
      'development' => 'Development profile cannot sign distribution archive',
      'wrong method' => 'Ad Hoc profile requires registered devices'
    }
    raise 'Expected profile validation failure' unless error && error.message.start_with?(expected_errors.fetch(scenario))
    if scenario == 'wrong team'
      raise 'Missing expected team diagnostic' unless error.message.include?("expected #{team}, got wrong")
      raise 'Missing CI configuration guidance' unless error.message.include?('provisioning profile CI variable')
    elsif scenario == 'wrong app'
      raise 'Missing expected app diagnostic' unless error.message.include?('expected com.dac.msx')
    end
    raise 'Project modified on failure' unless File.binread(File.join(project_path, 'project.pbxproj')) == original
    raise 'Export modified on failure' unless File.binread(export_path) == original_export
  end
end
''';
  for (final scenario in [
    'adhoc',
    'appstore',
    'testflight',
    'wrong team',
    'wrong app',
    'expired',
    'development',
    'wrong method',
  ]) {
    test('CI signing: $scenario', () async {
      final result = await Process.run('ruby', [
        '-e',
        harness,
        Directory.current.path,
        scenario,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });
  }

  test('every iOS build configures signing after profile install', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    for (final job in [
      '.ios_store_testflight_base',
      'ios_pre_store_testflight_public',
      '.ios_fir_adhoc',
      'ios_store_testflight',
    ]) {
      final steps = (ci[job]['script'] as YamlList).cast<String>();
      final signing = steps.indexWhere(
        (s) =>
            s.contains('bundle exec ruby scripts/configure_ci_ios_signing.rb'),
      );
      final build = steps.indexWhere((s) => s.contains('bundle exec fastlane'));
      final profile = job == '.ios_fir_adhoc' ? 'adhoc' : 'testflight';
      expect(
          signing,
          greaterThan(steps.lastIndexWhere(
              (s) => s.startsWith('    cp ') || s.startsWith('cp '))));
      expect(signing, lessThan(build));
      expect(steps[signing], contains('$profile-profile.plist'));
      expect(
        steps[signing],
        contains(profile == 'testflight'
            ? 'ExportOptionsTestFlight.plist Release'
            : 'ExportOptionsDev.plist'),
      );
    }
  });

  test('TestFlight jobs decode the dedicated TestFlight profile', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    for (final job in [
      '.ios_store_testflight_base',
      'ios_pre_store_testflight_public',
      'ios_store_testflight',
    ]) {
      final steps = (ci[job]['script'] as YamlList).cast<String>();
      expect(steps.join('\n'), contains('IOS_TESTFLIGHT_PROFILE_BASE64'));
      expect(steps.join('\n'), contains('testflight-profile.plist'));
      expect(steps.join('\n'), isNot(contains('appstore-profile.plist')));
      expect(steps.join('\n'), contains('ExportOptionsTestFlight.plist Release'));
    }
  });

  test('Store TestFlight job is last and internal only', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    final stages = (ci['stages'] as YamlList).cast<String>();
    final store = ci['ios_store_testflight'] as YamlMap;
    final script = (store['script'] as YamlList).cast<String>();
    expect(store['stage'], stages.last);
    expect(stages.indexOf('ios_store_testflight'),
        greaterThan(stages.indexOf('pre_ios_testflight_public')));
    expect(script.any((step) => step.contains('fastlane ios netenv:prd export_options:ios/ExportOptionsTestFlight.plist upload_testflight:true')),
        isTrue);
    expect(script.any((step) => step.contains('FIR_API_TOKEN')), isFalse);
    expect(script.where((step) => step.contains('notify_lark')), isEmpty);
    expect(script.any((step) => step.contains('IOS_ADHOC_PROFILE_BASE64')),
        isFalse);
    expect(store['variables'], isNull);
    final rules = store['rules'] as YamlList;
    // 每日覆盖率流水线不提供打包入口；普通 main/tag 的手动打包保持不变。
    expect(rules[0]['if'], r'$CI_PIPELINE_SOURCE == "schedule"');
    expect(rules[0]['when'], 'never');
    expect(rules[1]['if'], r'$CI_COMMIT_BRANCH == "main"');
    expect(rules[1]['when'], 'manual');
    expect(rules[2]['if'], r'$CI_COMMIT_TAG');
    expect(rules[2]['when'], 'manual');
    expect(rules[3]['when'], 'never');
  });

  // Store 身份由导出配置和签名脚本注入；上面的临时工程测试验证最终 AppID 和 Profile。
  test('iOS Store configuration uses the requested export identity',
      () async {
    const harness = r'''
require 'xcodeproj'
project = Xcodeproj::Project.open(File.join(ARGV[0], 'ios/MSX.xcodeproj'))
raise 'Store build mode must be visible to Flutter' unless project.build_configurations.any? { |item| item.name == 'Release-Store' }
target = project.targets.find { |item| item.name == 'MSX' }
release = target.build_configurations.find { |item| item.name == 'Release' }
store = target.build_configurations.find { |item| item.name == 'Release-Store' }
raise 'Default Release must use the internal app identity' unless release.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] == 'com.dac.msx'
# Debug 真机单独覆盖签名；默认签名仍用于模拟器，Release 沿用自动开发签名。
%w[Debug Release].each do |name|
  settings = target.build_configurations.find { |item| item.name == name }.build_settings
  raise 'Default Xcode development signing must be automatic' unless settings['CODE_SIGN_STYLE'] == 'Automatic'
  raise 'Automatic signing needs a team' unless settings['DEVELOPMENT_TEAM'] == '36QCPL8SQX'
  raise 'Conditional team must not override Xcode selection' if settings.keys.any? { |key| key.start_with?('DEVELOPMENT_TEAM[') }
  raise 'Development identity must override project distribution identity' unless settings['CODE_SIGN_IDENTITY'] == 'Apple Development' && settings['CODE_SIGN_IDENTITY[sdk=iphoneos*]'] == 'Apple Development'
  profile_keys = settings.keys.grep(/\APROVISIONING_PROFILE/)
  conditional_styles = settings.keys.grep(/\ACODE_SIGN_STYLE\[/)
  if name == 'Debug'
    device_profile = 'PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]'
    device_style = 'CODE_SIGN_STYLE[sdk=iphoneos*]'
    raise 'Debug device signing must be manual only on iphoneos' unless conditional_styles == [device_style] && settings[device_style] == 'Manual'
    raise 'Debug device signing must use a profile UUID' unless settings[device_profile].to_s.match?(/\A[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\z/i)
    raise 'Debug may pin a profile only on iphoneos' unless (profile_keys - [device_profile, 'PROVISIONING_PROFILE_SPECIFIER']).empty? && settings['PROVISIONING_PROFILE_SPECIFIER'].to_s.empty?
    raise 'Debug device signing must use APNs entitlements' unless settings['CODE_SIGN_ENTITLEMENTS[sdk=iphoneos*]'] == 'MSX/MSX.entitlements'
  else
    raise 'Release must keep automatic signing without a pinned profile' unless conditional_styles.empty? && profile_keys.empty?
  end
end
export = Xcodeproj::Plist.read_from_path(File.join(ARGV[0], 'ios/ExportOptionsAppStore.plist'))
raise 'Store export must use the independent store identity' unless export['provisioningProfiles'].keys == ['com.msxfintech.msxex'] && export['teamID'] == 'T976SHD946'
raise 'Store project and export identity must match' unless store.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] == 'com.msxfintech.msxex' && store.build_settings['DEVELOPMENT_TEAM'] == export['teamID']
raise 'Store profile must be selected dynamically, not fixed to an internal profile' unless store.build_settings['PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]'].nil?
scheme = File.read(File.join(ARGV[0], 'ios/MSX.xcodeproj/xcshareddata/xcschemes/Store.xcscheme'))
raise 'Store scheme must archive Release-Store' unless scheme.match?(/<ArchiveAction\s+buildConfiguration\s*=\s*"Release-Store"/)
''';
    final result = await Process.run('ruby', [
      '-e',
      harness,
      Directory.current.path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');

    final podfile = File('ios/Podfile').readAsStringSync();
    expect(podfile, contains("'Release-Store' => :release"));
    final storeXcconfig =
        File('ios/Flutter/Release-Store.xcconfig').readAsStringSync();
    expect(storeXcconfig, contains('Pods-MSX.release-store.xcconfig'));
    final fastfile = File('fastlane/Fastfile').readAsStringSync();
    final storeLane = fastfile.substring(fastfile.indexOf('lane :ios_store'));
    expect(storeLane, contains('"--flavor=store"'));
  });

  // TestFlight 沿用内测团队；本地 Release-Store 始终保留独立商店身份。
  test('iOS TestFlight and local Store keep independent signing identities', () {
    final devExport = File('ios/ExportOptionsDev.plist').readAsStringSync();
    final storeExport =
        File('ios/ExportOptionsAppStore.plist').readAsStringSync();
    final fastfile = File('fastlane/Fastfile').readAsStringSync();

    expect(devExport, contains('<string>36QCPL8SQX</string>'));
    expect(storeExport, contains('<string>T976SHD946</string>'));
    final testflightExport = File('ios/ExportOptionsTestFlight.plist').readAsStringSync();
    expect(testflightExport, contains('<string>36QCPL8SQX</string>'));
    expect(testflightExport, contains('<key>com.dac.msx</key>'));
    expect(fastfile, contains('IOS_APPSTORE_TEAM_ID = "T976SHD946"'));
    expect(fastfile, contains('IOS_APPSTORE_BUNDLE_ID = "com.msxfintech.msxex"'));
  });
}
