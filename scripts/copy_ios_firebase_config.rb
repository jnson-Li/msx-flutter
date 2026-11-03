# frozen_string_literal: true

require 'fileutils'
require 'rexml/document'

# 以最终安装身份选择 Firebase，不随业务接口环境切换，避免内测与商店数据串入同一应用。
module MSXIosFirebaseConfig
  CONFIGURATIONS = {
    'com.dac.msx' => 'MSX/GoogleService-Info.plist',
    'com.msxfintech.msxex' => 'MSX/Firebase/Store/GoogleService-Info.plist'
  }.freeze
  REQUIRED_FIELDS = %w[BUNDLE_ID PROJECT_ID GOOGLE_APP_ID GCM_SENDER_ID API_KEY].freeze

  def self.read_configuration(path)
    document = REXML::Document.new(File.read(path))
    dictionary = document.elements['plist/dict']
    raise 'Invalid Firebase configuration structure' unless dictionary

    values = {}
    dictionary.elements.each('key') do |key|
      next unless REQUIRED_FIELDS.include?(key.text)

      value = key.next_element
      if values.key?(key.text) || value&.name != 'string' || value.text.to_s.strip.empty?
        raise 'Invalid Firebase configuration fields'
      end
      values[key.text] = value.text
    end
    raise 'Invalid Firebase configuration fields' unless REQUIRED_FIELDS.all? { |key| values.key?(key) }

    values
  rescue REXML::ParseException
    # XML 解析异常可能携带原文件片段，禁止透传配置内容到 Xcode 或测试日志。
    raise 'Invalid Firebase configuration XML'
  end

  def self.copy(srcroot:, bundle_id:, target_directory:, resources_directory:)
    relative_path = CONFIGURATIONS[bundle_id]
    raise 'Unsupported iOS bundle for Firebase configuration' unless relative_path

    source = File.join(srcroot, relative_path)
    raise 'Missing Firebase configuration for the selected iOS bundle' unless File.file?(source)

    values = read_configuration(source)
    raise 'Firebase configuration BUNDLE_ID does not match PRODUCT_BUNDLE_IDENTIFIER' unless values['BUNDLE_ID'] == bundle_id

    # 先校验再覆盖包内资源；错误时让构建失败，不能静默打入另一身份的 Firebase 配置。
    destination = File.join(target_directory, resources_directory, 'GoogleService-Info.plist')
    FileUtils.mkdir_p(File.dirname(destination))
    FileUtils.cp(source, destination)
    destination
  end
end

if $PROGRAM_NAME == __FILE__
  begin
    required = %w[SRCROOT PRODUCT_BUNDLE_IDENTIFIER TARGET_BUILD_DIR UNLOCALIZED_RESOURCES_FOLDER_PATH]
    raise 'Missing iOS Firebase build settings' if required.any? { |key| ENV[key].to_s.empty? }

    MSXIosFirebaseConfig.copy(
      srcroot: ENV.fetch('SRCROOT'), bundle_id: ENV.fetch('PRODUCT_BUNDLE_IDENTIFIER'),
      target_directory: ENV.fetch('TARGET_BUILD_DIR'),
      resources_directory: ENV.fetch('UNLOCALIZED_RESOURCES_FOLDER_PATH')
    )
    puts 'Firebase configuration validated and copied for the selected iOS bundle'
  rescue StandardError => error
    warn "error: #{error.message}"
    exit 1
  end
end
