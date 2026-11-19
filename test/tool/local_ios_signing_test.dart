import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 执行真实 Ruby 选择和工程配置逻辑，签名材料全部为内存生成的测试数据。
  // 钥匙串查询、描述文件安装和打包均通过注入隔离，不访问 Apple 或本机私钥。
  const harness = r'''
require 'tmpdir'
require 'fileutils'
require File.join(ARGV[0], 'scripts/configure_local_ios_signing')
scenario = ARGV[1]
# 被测脚本最终会用真实 Time.now 校验描述文件有效期，固定日期会随时间过期导致用例失败，
# 因此以当前时间为基准，夹具里的描述文件（30 天）和证书（60 天）有效期都相对它计算。
now = Time.now.utc.floor
team = '36QCPL8SQX'
key = OpenSSL::PKey::RSA.new(1024)
cert = OpenSSL::X509::Certificate.new
cert.version = 2
cert.serial = 1
cert.subject = OpenSSL::X509::Name.parse("/CN=Apple Distribution: Fixture/OU=#{team}")
cert.issuer = cert.subject
cert.public_key = key.public_key
cert.not_before = now - 86400
cert.not_after = now + 86400 * 60
cert.sign(key, OpenSSL::Digest::SHA256.new)
sha1 = Digest::SHA1.hexdigest(cert.to_der).upcase
profile = {
  'Name' => 'arbitrary profile name', 'UUID' => 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
  'TeamIdentifier' => [team], 'ApplicationIdentifierPrefix' => [team],
  'CreationDate' => now - 86400, 'ExpirationDate' => now + 86400 * 30,
  'Entitlements' => {'application-identifier' => "#{team}.com.dac.msx", 'get-task-allow' => false},
  'ProvisionedDevices' => ['fixture-device'],
  'DeveloperCertificates' => [CFPropertyList::Blob.new(cert.to_der)]
}
export = {'teamID' => team, 'method' => 'release-testing',
          'provisioningProfiles' => {'com.dac.msx' => 'outdated name'}}
identities = [sha1]
case scenario
when 'wrong team'; profile['TeamIdentifier'] = ['OTHER']
when 'wrong app'; profile['Entitlements']['application-identifier'] = "#{team}.other.app"
when 'wildcard'; profile['Entitlements']['application-identifier'] = "#{team}.*"
when 'expired profile'; profile['ExpirationDate'] = now
when 'future profile'; profile['CreationDate'] = now + 60
when 'development'; profile['Entitlements']['get-task-allow'] = true
when 'enterprise'; profile['ProvisionsAllDevices'] = true
when 'wrong distribution'; profile.delete('ProvisionedDevices')
when 'missing private key'; identities = []
when 'different certificate'; identities = ['F' * 40]
when 'missing certificate'; profile['DeveloperCertificates'] = []
when 'invalid certificate'; profile['DeveloperCertificates'] = ['invalid certificate fixture']
when 'expired certificate', 'future certificate'
  cert.not_after = now - 1 if scenario == 'expired certificate'
  cert.not_before = now + 60 if scenario == 'future certificate'
  cert.sign(key, OpenSSL::Digest::SHA256.new)
  identities = [Digest::SHA1.hexdigest(cert.to_der).upcase]
  profile['DeveloperCertificates'] = [cert.to_der]
when 'testflight'
  export['method'] = 'app-store'
  profile.delete('ProvisionedDevices')
when 'appstore', 'appstore rejects adhoc'
  export['method'] = 'app-store'
  export['provisioningProfiles'] = {'com.msxfintech.msxex' => 'outdated name'}
  profile['Entitlements']['application-identifier'] = "#{team}.com.msxfintech.msxex"
  profile.delete('ProvisionedDevices') if scenario == 'appstore'
when 'dev export', 'dev restore failure', 'dev rejects distribution', 'dev missing devices'
  export['method'] = 'debugging'
  profile['Entitlements']['get-task-allow'] = scenario != 'dev rejects distribution'
  profile.delete('ProvisionedDevices') if scenario == 'dev missing devices'
when 'invalid uuid'; profile['UUID'] = '../outside'
end

Dir.mktmpdir('local-signing-test-') do |dir|
  project_root = File.join(dir, 'project')
  FileUtils.mkdir_p(File.join(project_root, 'ios'))
  FileUtils.cp_r(File.join(ARGV[0], 'ios/MSX.xcodeproj'), File.join(project_root, 'ios'))
  directories = MSXLocalIosSigning.search_directories(project_root, File.join(dir, 'home'))
  directories.each { |path| FileUtils.mkdir_p(path) }
  # 同一个合法描述文件放进项目、新版 Xcode 或旧版 Xcode 目录，名称始终与配置无关。
  folder_index = {'old xcode directory' => 1, 'new xcode directory' => 2}.fetch(scenario, 0)
  path = File.join(directories[folder_index], 'not-the-configured-name.mobileprovision')
  File.write(path, 'fixture-cms-placeholder')
  entries = {path => profile}
  decoder = ->(file) { entries.fetch(file) }
  if scenario == 'invalid candidate'
    broken = File.join(directories.first, 'broken.mobileprovision')
    File.write(broken, 'broken')
    decoder = ->(file) do
      raise MSXLocalIosSigning::SigningError, 'invalid fixture' if file == broken
      entries.fetch(file)
    end
  end
  if scenario == 'deterministic selection'
    newest = Marshal.load(Marshal.dump(profile))
    newest['UUID'] = 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb'
    newest['ExpirationDate'] = profile['ExpirationDate'] + 86400
    newest['CreationDate'] = now - 60
    selected_path = File.join(directories.last, 'newest.mobileprovision')
    File.write(selected_path, 'fixture')
    entries[selected_path] = newest
    tie = Marshal.load(Marshal.dump(newest))
    tie['UUID'] = 'cccccccc-cccc-cccc-cccc-cccccccccccc'
    tie_path = File.join(directories.first, 'tie.mobileprovision')
    File.write(tie_path, 'fixture')
    entries[tie_path] = tie
  end
  options = {project_root: project_root, export: export, directories: directories,
             identities: identities, decoder: decoder, now: now}
  rejected = ['wrong team', 'wrong app', 'wildcard', 'expired profile', 'future profile',
              'development', 'enterprise', 'wrong distribution', 'missing private key',
              'different certificate', 'missing certificate', 'invalid certificate',
              'expired certificate', 'future certificate', 'invalid uuid', 'appstore rejects adhoc',
              'dev rejects distribution', 'dev missing devices']
  if rejected.include?(scenario)
    begin
      MSXLocalIosSigning.discover(**options)
      raise 'Expected selection rejection'
    rescue MSXLocalIosSigning::SigningError => error
      raise 'Missing actionable error' unless error.message.include?('.p12')
    end
    next
  end
  selected = MSXLocalIosSigning.discover(**options)
  expected_uuid = scenario == 'deterministic selection' ? 'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb' : profile['UUID']
  raise 'Wrong profile selected' unless selected[:profile]['UUID'] == expected_uuid
  raise 'Certificate not pinned' unless selected[:certificate_sha1] == sha1
  next unless ['restore success', 'restore failure', 'appstore', 'testflight', 'ci', 'gitlab ci', 'dev export', 'dev restore failure'].include?(scenario)

  project_file = File.join(project_root, 'ios/MSX.xcodeproj/project.pbxproj')
  export_path = File.join(dir, 'ExportOptions.plist')
  development = scenario.start_with?('dev ')
  source_export = development ? export.merge('method' => 'app-store') : export
  Xcodeproj::Plist.write_to_path(source_export, export_path)
  original = File.binread(project_file)
  original_export = File.binread(export_path)
  installed = 0
  yielded_path = nil
  env = scenario == 'ci' ? {'CI' => 'true'} : scenario == 'gitlab ci' ? {'GITLAB_CI' => 'true'} : {}
  installer = ->(choice) { installed += 1; raise 'Wrong install' unless choice[:path] == path }
  project = Xcodeproj::Project.open(File.dirname(project_file))
  names = scenario == 'testflight' ? %w[Release] : development || scenario == 'appstore' ? %w[Release-Store] : %w[Release Profile]
  preserved = project.targets.flat_map { |t| t.build_configurations.reject { |c| t.name == 'MSX' && names.include?(c.name) }.map { |c| [t.name, c.name, c.build_settings] } }
  begin
    MSXLocalIosSigning.with_signing(project_root: project_root, export_options: export_path,
                                   env: env, build_configuration: scenario == 'testflight' ? 'Release' : nil, signing_mode: development ? 'development' : nil,
                                   installer: installer, directories: directories,
                                   identities: identities, decoder: decoder, now: now) do |temporary_export|
      yielded_path = temporary_export
      if env.empty?
        raise 'Original export used' if temporary_export == export_path
        signing = Xcodeproj::Plist.read_from_path(temporary_export)
        raise 'Development method missing' if development && signing['method'] != 'debugging'
        raise 'Export UUID mismatch' unless signing['provisioningProfiles'].values == [profile['UUID']]
        raise 'Export certificate mismatch' unless signing['signingCertificate'] == sha1
        updated = Xcodeproj::Project.open(File.dirname(project_file))
        preserved.each do |target, name, settings|
          actual = updated.targets.find { |t| t.name == target }.build_configurations.find { |c| c.name == name }.build_settings
          raise 'Unrelated configuration modified' unless actual == settings
        end
        updated.targets.find { |t| t.name == 'MSX' }.build_configurations.select { |c| names.include?(c.name) }.each do |config|
          raise 'Local archive must use temporary manual signing' unless config.build_settings['CODE_SIGN_STYLE'] == 'Manual'
          raise 'Archive UUID mismatch' unless config.build_settings['PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]'] == profile['UUID']
          raise 'Archive certificate mismatch' unless config.build_settings['CODE_SIGN_IDENTITY[sdk=iphoneos*]'] == sha1
        end
      else
        raise 'CI export replaced' unless temporary_export == export_path
      end
      raise 'simulated build failure' if ['restore failure', 'dev restore failure'].include?(scenario)
    end
  rescue RuntimeError => error
    raise unless ['restore failure', 'dev restore failure'].include?(scenario) && error.message == 'simulated build failure'
  end
  raise 'Profile installation count wrong' unless installed == (env.empty? ? 1 : 0)
  raise 'Project not restored' unless File.binread(project_file) == original
  raise 'Source export changed' unless File.binread(export_path) == original_export
  raise 'Temporary export leaked' if env.empty? && File.exist?(yielded_path)
end
''';

  for (final scenario in [
    'arbitrary filename',
    'old xcode directory',
    'new xcode directory',
    'invalid candidate',
    'deterministic selection',
    'wrong team',
    'wrong app',
    'wildcard',
    'expired profile',
    'future profile',
    'development',
    'enterprise',
    'wrong distribution',
    'missing private key',
    'different certificate',
    'missing certificate',
    'invalid certificate',
    'expired certificate',
    'future certificate',
    'invalid uuid',
    'appstore rejects adhoc',
    'restore success',
    'restore failure',
    'appstore',
    'testflight',
    'ci',
    'gitlab ci',
    'dev export',
    'dev restore failure',
    'dev rejects distribution',
    'dev missing devices',
  ]) {
    test('本地动态 iOS 签名：$scenario', () async {
      final result = await Process.run('ruby', [
        '-e',
        harness,
        Directory.current.path,
        scenario,
      ]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    });
  }

  test('Fastlane 仅为 iOS 构建动态配置签名并传递实际导出文件', () async {
    const integration = r'''
def desc(*); end
def lane(*); end
load File.join(ARGV[0], 'fastlane/Fastfile')
require File.join(ARGV[0], 'scripts/configure_local_ios_signing')
module MSXLocalIosSigning
  def self.with_signing(project_root:, export_options:, signing_mode: nil, build_configuration: nil)
    raise 'Wrong source export' unless export_options == '/source.plist'
    raise 'Internal Release not selected' unless build_configuration == 'Release'
    yield '/temporary.plist'
  end
end
def run_flutter_build(args); args; end
args = fvm_flutter_build(['build', 'ipa', '--release', '--export-options-plist=/source.plist'])
raise 'Temporary export not forwarded' unless args.include?('--export-options-plist=/temporary.plist')
raise 'Original export retained' if args.include?('--export-options-plist=/source.plist')
module MSXLocalIosSigning
  def self.with_signing(project_root:, export_options:, signing_mode: nil, build_configuration: nil)
    raise 'Development mode missing' unless signing_mode == 'development'
    raise 'Store configuration not selected' unless build_configuration == 'Release-Store'
    yield '/development.plist'
  end
end
development = fvm_flutter_build(['build', 'ipa', '--release', '--flavor=store', '--export-options-plist=/source.plist'], signing_mode: 'development')
raise 'Development export not forwarded' unless development.include?('--export-options-plist=/development.plist')
android = ['build', 'apk', '--release']
raise 'Android path changed' unless fvm_flutter_build(android) == android
''';
    final result =
        await Process.run('ruby', ['-e', integration, Directory.current.path]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

  test('开发与分发身份严格隔离，开发模式禁止 CI', () async {
    // 模拟钥匙串输出并验证用途筛选；CI 开发验证必须在读取任何文件之前失败。
    const identityHarness = r'''
require File.join(ARGV[0], 'scripts/configure_local_ios_signing')
module Open3
  def self.capture3(*)
    output = "1) #{'A' * 40} \"Apple Development: Fixture\"\n2) #{'B' * 40} \"Apple Distribution: Fixture\""
    [output, '', Struct.new(:success?).new(true)]
  end
end
raise 'Wrong development identities' unless MSXLocalIosSigning.identity_sha1s(method: 'debugging') == ['A' * 40]
raise 'Wrong distribution identities' unless MSXLocalIosSigning.identity_sha1s == ['B' * 40]
%w[CI GITLAB_CI].each do |key|
  begin
    MSXLocalIosSigning.with_signing(project_root: '/missing', export_options: '/missing', signing_mode: 'development', env: {key => 'true'}) { raise 'Unexpected build' }
    raise 'Expected CI rejection'
  rescue MSXLocalIosSigning::SigningError => error
    raise unless error.message.include?('CI')
  end
end
''';
    final result = await Process.run('ruby', [
      '-e',
      identityHarness,
      Directory.current.path,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
  });

}
