# frozen_string_literal: true

require 'digest'
require 'cfpropertylist'
require 'fileutils'
require 'open3'
require 'openssl'
require 'tmpdir'
require_relative 'configure_ci_ios_signing'

# 本地从描述文件内容与钥匙串中的有效签名身份配对，不依赖下载文件的名称。
# CI 已安装当前任务专属材料，禁止回退使用开发机的其他描述文件或钥匙串。
module MSXLocalIosSigning
  class SigningError < StandardError; end

  UUID_PATTERN = /\A[0-9a-f]{8}(?:-[0-9a-f]{4}){3}-[0-9a-f]{12}\z/i
  ADHOC_METHODS = %w[ad-hoc release-testing].freeze
  STORE_METHODS = %w[app-store app-store-connect].freeze
  DEVELOPMENT_METHODS = %w[development debugging].freeze

  def self.search_directories(project_root, home = Dir.home)
    [File.join(project_root, 'ios/signing'),
     File.join(home, 'Library/MobileDevice/Provisioning Profiles'),
     File.join(home, 'Library/Developer/Xcode/UserData/Provisioning Profiles')]
  end

  def self.decode_profile(path)
    # security 在部分系统不能解码已有 CMS 文件，OpenSSL 作为只读解析兜底。
    # 不打印工具输出，避免把设备列表、证书内容等完整描述文件写入构建日志。
    commands = [['security', 'cms', '-D', '-i', path],
                ['openssl', 'cms', '-verify', '-noverify', '-inform', 'DER', '-in', path]]
    commands.each do |command|
      output, _, status = Open3.capture3(*command)
      next unless status.success?

      return CFPropertyList.native_types(CFPropertyList::List.new(data: output).value)
    end
    raise SigningError, '描述文件无法解码'
  end

  def self.identity_sha1s(method: 'app-store')
    output, _, status = Open3.capture3('security', 'find-identity', '-v', '-p', 'codesigning')
    raise SigningError, '无法查询钥匙串中的签名身份，请检查钥匙串访问权限' unless status.success?

    # find-identity -v 仅返回带私钥的有效身份，开发与分发证书按用途严格隔离。
    names = DEVELOPMENT_METHODS.include?(method) ? 'Apple Development|iPhone Developer' : 'Apple Distribution|iPhone Distribution'
    output.scan(/\b([a-f0-9]{40})\s+"(?:#{names}):[^"\n]+"/i)
          .flatten.map(&:upcase).uniq
  end

  def self.valid_profile?(profile, bundle_id:, team:, method:, now:)
    return false unless profile['UUID'].is_a?(String) && UUID_PATTERN.match?(profile['UUID'])
    return false unless profile['Name'].is_a?(String) && !profile['Name'].empty?
    return false unless Array(profile['TeamIdentifier']).include?(team)
    return false unless profile['ExpirationDate'].is_a?(Time) && profile['ExpirationDate'] > now
    return false if profile['CreationDate'].is_a?(Time) && profile['CreationDate'] > now

    entitlements = profile['Entitlements']
    return false unless entitlements.is_a?(Hash)
    development = DEVELOPMENT_METHODS.include?(method)
    return false unless development ? entitlements['get-task-allow'] == true : !entitlements['get-task-allow']
    return false if entitlements['com.apple.developer.team-identifier'] &&
                    entitlements['com.apple.developer.team-identifier'] != team
    return false unless Array(profile['ApplicationIdentifierPrefix']).any? do |prefix|
      entitlements['application-identifier'] == "#{prefix}.#{bundle_id}"
    end
    return false if profile['ProvisionsAllDevices']

    if (ADHOC_METHODS + DEVELOPMENT_METHODS).include?(method)
      profile['ProvisionedDevices'].is_a?(Array) && !profile['ProvisionedDevices'].empty?
    else
      !profile.key?('ProvisionedDevices')
    end
  end

  def self.matching_certificates(profile, identities, team, now)
    Array(profile['DeveloperCertificates']).filter_map do |data|
      certificate = OpenSSL::X509::Certificate.new(data)
      sha1 = Digest::SHA1.hexdigest(certificate.to_der).upcase
      next unless identities.include?(sha1)
      next unless certificate.not_before <= now && certificate.not_after > now
      next unless certificate.subject.to_a.any? { |key, value, _| key == 'OU' && value == team }

      [sha1, certificate.not_after]
    end
  end

  def self.select_profile(profiles:, identities:, bundle_id:, team:, method:, now: Time.now)
    unless (ADHOC_METHODS + STORE_METHODS + DEVELOPMENT_METHODS).include?(method)
      raise SigningError, "不支持本地动态签名的导出类型：#{method}"
    end

    # 先过滤身份、用途和有效期，再与本机可用的证书/私钥取交集。
    # 多项均可用时按描述文件有效期、创建时间、UUID、证书有效期和摘要稳定选择。
    candidates = profiles.flat_map do |entry|
      profile = entry.fetch(:profile)
      next [] unless valid_profile?(profile, bundle_id: bundle_id, team: team, method: method, now: now)

      matching_certificates(profile, identities, team, now).map do |sha1, expiry|
        entry.merge(certificate_sha1: sha1, certificate_expiry: expiry)
      end
    end
    selected = candidates.sort_by do |entry|
      profile = entry.fetch(:profile)
      [-profile.fetch('ExpirationDate').to_i, -(profile['CreationDate'] || Time.at(0)).to_i,
       profile.fetch('UUID'), -entry.fetch(:certificate_expiry).to_i,
       entry.fetch(:certificate_sha1), entry.fetch(:path)]
    end.first
    return selected if selected

    certificate_kind = DEVELOPMENT_METHODS.include?(method) ? '开发' : '分发'
    raise SigningError, "未找到可用的 #{method} 签名材料（App ID：#{bundle_id}，Team：#{team}）。" \
      "请确认有未过期的对应描述文件，以及已解锁钥匙串中配套的#{certificate_kind}证书和私钥（.p12）。"
  end

  def self.discover(project_root:, export:, directories: nil, identities: nil, decoder: method(:decode_profile), now: Time.now)
    mappings = export.fetch('provisioningProfiles')
    raise SigningError, '本地签名要求导出配置包含唯一的 App ID' unless mappings.is_a?(Hash) && mappings.size == 1

    directories ||= search_directories(project_root)
    paths = directories.flat_map { |directory| Dir.glob(File.join(directory, '*.mobileprovision')) }.uniq.sort
    rejected = 0
    profiles = paths.filter_map do |path|
      begin
        profile = decoder.call(path)
        # 畸形文件只影响自身候选资格，其他候选仍可使用；不输出其原始内容。
        raise SigningError, '描述文件结构无效' unless profile.is_a?(Hash)
        matching_certificates(profile, [], export.fetch('teamID'), now)
        { path: path, profile: profile }
      rescue SigningError, OpenSSL::OpenSSLError, CFFormatError, TypeError, ArgumentError => error
        rejected += 1
        warn "[iOS 签名] 忽略无法解析的候选（#{error.class}，累计 #{rejected} 个）"
        nil
      end
    end
    select_profile(profiles: profiles, identities: identities || identity_sha1s(method: export.fetch('method')),
                   bundle_id: mappings.keys.first, team: export.fetch('teamID'),
                   method: export.fetch('method'), now: now)
  end

  def self.install_profile(selected)
    uuid = selected.fetch(:profile).fetch('UUID')
    search_directories('', Dir.home).drop(1).each do |directory|
      FileUtils.mkdir_p(directory)
      destination = File.join(directory, "#{uuid}.mobileprovision")
      FileUtils.cp(selected.fetch(:path), destination) unless File.expand_path(selected.fetch(:path)) == destination
    end
  end

  def self.with_signing(project_root:, export_options:, signing_mode: nil, build_configuration: nil, env: ENV, installer: method(:install_profile), **discovery_options)
    development = signing_mode == 'development'
    ci = env['CI'].to_s == 'true' || env['GITLAB_CI'].to_s == 'true'
    raise SigningError, '开发签名验证仅支持本机运行，禁止用于 CI 上传' if development && ci
    return yield(export_options) if ci

    export = Xcodeproj::Plist.read_from_path(export_options)
    # 开发验证仅覆盖内存中的导出设置；原 Store 配置、Team 和 App ID 不变。
    # 不自动降级签名或切换 Bundle ID，缺失对应开发材料时明确失败。
    if development
      raise SigningError, '开发验证只能用于 Store 导出配置' unless STORE_METHODS.include?(export['method'])
      export['method'] = 'debugging'
      export['signingCertificate'] = 'Apple Development'
    end
    selected = discover(project_root: project_root, export: export, **discovery_options)
    installer.call(selected)
    puts "[iOS 签名] 已匹配 #{export.fetch('provisioningProfiles').keys.first} / " \
      "#{export.fetch('method')} / #{selected.fetch(:profile).fetch('Name')}"

    # 归档与导出固定为同一个 UUID 和证书摘要；不修改仓库中的导出配置。
    # 构建成功、失败或中断都会恢复原工程设置，避免下一种包型继承本机临时配置。
    project_path = File.join(project_root, 'ios/MSX.xcodeproj')
    project_file = File.join(project_path, 'project.pbxproj')
    original = File.binread(project_file)
    Dir.mktmpdir('msx-local-signing-') do |temporary|
      profile_path = File.join(temporary, 'profile.plist')
      temporary_export = File.join(temporary, 'ExportOptions.plist')
      # 描述文件含 NSData 证书，必须保留其类型并以 base64 写入 XML。
      profile_plist = CFPropertyList::List.new
      profile_plist.value = CFPropertyList.guess(selected.fetch(:profile))
      profile_plist.save(profile_path, CFPropertyList::List::FORMAT_XML)
      Xcodeproj::Plist.write_to_path(export, temporary_export)
      begin
        MSXCiIosSigning.configure(project_path, profile_path, temporary_export,
                                 certificate_sha1: selected.fetch(:certificate_sha1),
                                 build_configuration: build_configuration)
        yield temporary_export
      ensure
        File.binwrite(project_file, original)
      end
    end
  end
end
