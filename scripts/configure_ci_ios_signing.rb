# frozen_string_literal: true

require 'xcodeproj'

# 配置主应用签名；CI 修改工作副本，本地调用方负责在构建后恢复。
# 先完整校验，再保存，避免错误的 profile 将归档引导到其他团队或应用。
module MSXCiIosSigning
  def self.configure(project_path, profile_path, export_path, certificate_sha1: nil, build_configuration: nil)
    profile = Xcodeproj::Plist.read_from_path(profile_path)
    export = Xcodeproj::Plist.read_from_path(export_path)
    team = export.fetch('teamID')
    bundle_ids = export.fetch('provisioningProfiles').keys
    raise 'Expected exactly one app in export options' unless bundle_ids.length == 1
    bundle_id = bundle_ids.first
    uuid = profile.fetch('UUID')
    name = profile.fetch('Name')
    raise 'Missing profile identity' if [uuid, name].any? { |v| !v.is_a?(String) || v.empty? }
    # 仅显示公开的签名身份字段，便于定位 CI 注入了另一团队的 profile；不输出描述文件内容。
    profile_teams = profile.fetch('TeamIdentifier')
    unless profile_teams.include?(team)
      raise "Profile team mismatch: expected #{team}, got #{profile_teams.join(', ')}; " \
        'check the provisioning profile CI variable and ExportOptions teamID'
    end
    entitlements = profile.fetch('Entitlements')
    prefixes = profile.fetch('ApplicationIdentifierPrefix')
    unless prefixes.any? { |prefix| entitlements['application-identifier'] == "#{prefix}.#{bundle_id}" }
      raise "Profile app identifier mismatch: expected #{bundle_id}; " \
        'check the provisioning profile CI variable and ExportOptions provisioningProfiles'
    end
    development = %w[development debugging].include?(export['method'])
    if development
      raise 'Development export requires a development profile' unless entitlements['get-task-allow'] == true
    else
      raise 'Development profile cannot sign distribution archive' if entitlements['get-task-allow']
    end
    raise 'Expired provisioning profile' unless profile.fetch('ExpirationDate') > Time.now
    method = export.fetch('method')
    case method
    when 'ad-hoc', 'release-testing'
      raise 'Ad Hoc profile requires registered devices' unless profile['ProvisionedDevices'].is_a?(Array) && !profile['ProvisionedDevices'].empty?
    when 'development', 'debugging'
      raise 'Development profile requires registered devices' unless profile['ProvisionedDevices'].is_a?(Array) && !profile['ProvisionedDevices'].empty?
      raise 'Enterprise profile cannot sign development archive' if profile['ProvisionsAllDevices']
    when 'app-store', 'app-store-connect'
      raise 'App Store profile cannot contain devices' if profile.key?('ProvisionedDevices') || profile['ProvisionsAllDevices']
    else
      raise 'Unsupported distribution method'
    end

    project = Xcodeproj::Project.open(project_path)
    target = project.targets.find { |item| item.name == 'MSX' }
    raise 'MSX app target not found' unless target
    # TestFlight 使用 App Store Connect 导出方式，但仍构建内测 Release；独立商店包使用 Release-Store。
    # CI 显式指定 Release，仅覆盖内测归档，保留 Release-Store 的团队、包名和签名。
    if build_configuration && !%w[Profile Release Release-Store].include?(build_configuration)
      raise 'Unsupported signing build configuration'
    end
    config_names = if build_configuration
      [build_configuration]
    else
      development || method == 'app-store' || method == 'app-store-connect' ? %w[Release-Store] : %w[Profile Release]
    end
    configs = config_names.map do |name|
      target.build_configurations.find { |config| config.name == name } || raise('Missing distribution build configuration')
    end
    # SDK 条件设置优先级更高，必须清除旧的条件值，不能只改通用 profile 名称。
    configs.each do |config|
      settings = config.build_settings
      keys = %w[PROVISIONING_PROFILE PROVISIONING_PROFILE_SPECIFIER CODE_SIGN_IDENTITY CODE_SIGN_STYLE DEVELOPMENT_TEAM]
      settings.delete_if { |key, _| keys.any? { |base| key == base || key.start_with?("#{base}[") } }
      settings['CODE_SIGN_STYLE'] = 'Manual'
      settings['DEVELOPMENT_TEAM'] = team
      settings['PRODUCT_BUNDLE_IDENTIFIER'] = bundle_id
      settings['CODE_SIGN_IDENTITY[sdk=iphoneos*]'] = certificate_sha1 || (development ? 'Apple Development' : 'Apple Distribution')
      settings['PROVISIONING_PROFILE_SPECIFIER[sdk=iphoneos*]'] = uuid
    end
    export['provisioningProfiles'][bundle_id] = uuid
    export['signingCertificate'] = certificate_sha1 if certificate_sha1
    project.save
    Xcodeproj::Plist.write_to_path(export, export_path)
    puts "Archive and export signing configured for MSX #{config_names.join('/')}"
  end
end

if $PROGRAM_NAME == __FILE__
  abort 'Usage: configure_ci_ios_signing.rb project decoded-profile export-options [build-configuration]' unless (3..4).cover?(ARGV.length)
  MSXCiIosSigning.configure(*ARGV.first(3), build_configuration: ARGV[3])
end
