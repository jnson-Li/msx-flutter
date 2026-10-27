require 'cgi'
require 'base64'
require 'securerandom'

# 只读取客户端 SDK 配置。缺失时阻止构建，日志不输出配置值。
root = File.expand_path('..', __dir__)
# Xcode/CI 可能使用 US-ASCII locale；Dart 源码含中文注释，必须明确按 UTF-8 读取。
source = File.read(File.join(root, 'lib/msx_untils/msx_intercom_config.dart'), encoding: 'UTF-8')
# 保留字符串中的字符，只移除行/块注释，正式配置被注释后不能继续参与匹配。
active_source = source.gsub(/'(?:\\.|[^'\\])*'|\/\/[^\r\n]*|\/\*[\s\S]*?\*\//) do |fragment|
  fragment.start_with?("'") ? fragment : fragment.gsub(/[^\r\n]/, ' ')
end
values = %w[intercomWorkspaceOverride intercomTestAppId intercomTestIosApiKey intercomProductionAppId intercomProductionIosApiKey mtpushAppKey mtpushDevelopmentChannel mtpushProductionChannel].to_h do |name|
  definitions = active_source.scan(/^[ \t]*const\s+#{Regexp.escape(name)}\s*=\s*'([^']+)'\s*;/)
  raise "Missing or duplicate client push configuration: #{name}" unless definitions.length == 1
  value = definitions.first.first
  [name, value]
end
# 使用现有 Flutter 构建参数，测试 Release / 内部生产包不会混入正式渠道。
# CONFIGURATION 缺失（如 pod install）按开发包处理，实际构建时重新生成。
defines = ENV.fetch('DART_DEFINES', '').split(',').reject(&:empty?).to_h do |encoded|
  entry = Base64.strict_decode64(encoded)
  [entry.split('=', 2).first, entry.split('=', 2).last]
end
environment = (defines['MSXEnv'].to_s.empty? ? defines.fetch('MCMEnv', 'prd') : defines['MSXEnv']).downcase
purpose = defines.fetch('MSX_PACKAGE_PURPOSE', '')
formal_configuration = %w[Release Release-Store].include?(ENV['CONFIGURATION'])
formal_package = formal_configuration && environment == 'prd' && defines['ENABLE_DEVTOOL'] != 'true' && ['', 'store'].include?(purpose)
# 独立覆盖仅影响 Intercom SDK；业务 API 环境和推送渠道继续按原有规则选择。
workspace = defines['INTERCOM_WORKSPACE'].to_s.strip
workspace = values.fetch('intercomWorkspaceOverride').strip if workspace.empty?
raise 'INTERCOM_WORKSPACE must be auto, test or production' unless %w[auto test production].include?(workspace)
production_workspace = workspace == 'production' || (workspace == 'auto' && %w[pre prd].include?(environment))
values['intercomAppId'] = values.fetch(production_workspace ? 'intercomProductionAppId' : 'intercomTestAppId')
values['intercomIosApiKey'] = values.fetch(production_workspace ? 'intercomProductionIosApiKey' : 'intercomTestIosApiKey')
values['mtpushChannel'] = values.fetch(formal_package ? 'mtpushProductionChannel' : 'mtpushDevelopmentChannel')
# 冷启动按持久化环境选择客服工作区；客户端配置允许随包分发，不包含服务端密钥。
values['buildEnvironment'] = purpose == 'store' ? 'prd' : environment
# VS Code 每次 Debug 准备都会分配新序号；其他构建入口使用本次构建的独立标识。
# 标识不修改 CURRENT_PROJECT_VERSION，仅用来判定保存的环境是否属于当前构建。
values['debugBuildIdentity'] = defines['MSX_LOCAL_BUILD_SEQUENCE'].to_s.empty? ? SecureRandom.uuid : defines['MSX_LOCAL_BUILD_SEQUENCE']
values['allowEnvironmentSwitch'] = (!formal_package && purpose != 'store').to_s
values['workspaceOverride'] = workspace
entries = %w[intercomAppId intercomIosApiKey intercomTestAppId intercomTestIosApiKey intercomProductionAppId intercomProductionIosApiKey mtpushAppKey mtpushChannel buildEnvironment debugBuildIdentity allowEnvironmentSwitch workspaceOverride].map do |name|
  "<key>#{name}</key><string>#{CGI.escapeHTML(values.fetch(name))}</string>"
end
content = %(<?xml version="1.0" encoding="UTF-8"?>\n<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">\n<plist version="1.0"><dict>#{entries.join}</dict></plist>\n)
output = ARGV[0] || File.join(root, 'ios/Flutter/PushConfig.plist')
File.write(output, content, encoding: 'UTF-8') unless File.exist?(output) && File.read(output, encoding: 'UTF-8') == content
