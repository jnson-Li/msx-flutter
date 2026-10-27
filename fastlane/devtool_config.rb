# frozen_string_literal: true

require "rexml/document"

# 本地、CI 和旧 Jenkins 共用策略；iOS 商店包强制关闭 DevTool。
module MSXDevtoolConfig
  def self.resolve(value, default:)
    return default.to_s if value.nil? || value.to_s.empty?
    result = value.to_s
    raise ArgumentError, "enable_devtool 必须为 true 或 false" unless %w[true false].include?(result)
    result
  end

  def self.ios(export_options:, value: nil, package_purpose: nil)
    document = REXML::Document.new(File.read(export_options))
    key = REXML::XPath.first(document, "/plist/dict/key[text()='method']")
    method = key&.next_element&.text
    purpose = package_purpose ||
      (%w[development debugging ad-hoc release-testing enterprise].include?(method) ? "internal" : "store")
    raise ArgumentError, "package_purpose 必须为 internal 或 store" unless %w[internal store].include?(purpose)
    # 包用途决定 DevTool 策略；TestFlight 可使用 App Store Connect 导出方式，
    # 但其 Release 仍是可切环境的内测包，默认开启并允许显式覆盖。
    default = purpose == "internal"
    result = resolve(value, default: default)
    purpose == "store" ? "false" : result
  end

  def self.android(netenv:, build_type:, distribution: nil, value: nil)
    unless distribution.nil? || %w[internal store].include?(distribution)
      raise ArgumentError, "distribution 必须为 internal 或 store"
    end
    formal_store = netenv.to_s == "prd" && build_type.to_s == "release" &&
      (distribution.nil? || distribution == "store")
    # 校验覆盖参数格式，但抓包策略由包用途决定：只有正式商店包始终关闭。
    resolve(value, default: !formal_store)
    formal_store ? "false" : "true"
  end
end

# Shell 入口只返回布尔值，不触发打包或访问凭据。
if $PROGRAM_NAME == __FILE__
  abort "用法: devtool_config.rb ios <ExportOptions.plist> [true|false]" unless ARGV[0] == "ios" && ARGV[1]
  puts MSXDevtoolConfig.ios(export_options: ARGV[1], value: ARGV[2])
end
