# frozen_string_literal: true

require "base64"
require "json"
require "uri"
require "yaml"
require_relative "android_store_artifacts"

# DSN 是随客户端分发的采集地址；构建不读取本机 local 文件或服务端管理凭据。
# Flutter CLI 与 Gradle 共用此策略，环境来自业务包实际使用的 MSXEnv。
module MSXSentryBuildConfig
  KEYS = %w[SENTRY_DSN SENTRY_ENVIRONMENT SENTRY_RELEASE SENTRY_TRACES_SAMPLE_RATE].freeze

  def self.flutter(args, root:, env: ENV)
    defines = args.filter_map do |arg|
      arg.delete_prefix("--dart-define=") if arg.start_with?("--dart-define=")
    end
    values = resolve(
      root: root, env: env, defines: defines, android: %w[apk appbundle].include?(args[1]),
      debug: args.include?("--debug"),
      build_name: option(args, "--build-name"),
      build_number: option(args, "--build-number")
    )
    clean = args.reject { |arg| KEYS.any? { |key| arg.start_with?("--dart-define=#{key}=") } }
    [*clean, *values.map { |key, value| "--dart-define=#{key}=#{value}" }]
  end

  def self.gradle(args, root:, env: ENV)
    encoded = args.find { |arg| arg.start_with?("-Pdart-defines=") }
    raise ArgumentError, "Sentry 构建缺少 Gradle Dart define 参数" unless encoded

    defines = encoded.delete_prefix("-Pdart-defines=").split(",").map do |value|
      Base64.strict_decode64(value)
    end
    values = resolve(
      root: root, env: env, defines: defines, android: true,
      debug: args.any? { |arg| arg.match?(/(?:\A|:)(?:assemble|bundle|package)\w*Debug\z/i) },
      build_name: option(args, "-Pbuild-name"),
      build_number: option(args, "-Pbuild-number")
    )
    clean = defines.reject { |value| KEYS.include?(value.split("=", 2).first) }
    merged = [*clean, *values.map { |key, value| "#{key}=#{value}" }]
    result = "-Pdart-defines=#{merged.map { |value| Base64.strict_encode64(value) }.join(',')}"
    args.map { |arg| arg.start_with?("-Pdart-defines=") ? result : arg }
  rescue ArgumentError => error
    # 不把可能包含其他编译密钥的 Base64 输入写入异常消息。
    raise ArgumentError, "Gradle 编译参数无法解码" if error.message.include?("base64")
    raise
  end

  def self.resolve(root:, env:, defines:, build_name: nil, build_number: nil, android: false, debug: false)
    config_path = File.join(root, "config/sentry.build.json")
    raise ArgumentError, "缺少 Sentry 打包配置文件" unless File.file?(config_path)
    config = JSON.parse(File.read(config_path))
    environment = defines.map { |item| item.split("=", 2) }.to_h.fetch("MSXEnv", "")
    policy = config.fetch("environments")[environment]
    raise ArgumentError, "Sentry 构建环境必须为 develop、test、pre 或 prd" unless policy

    enabled = env.fetch("SENTRY_ENABLED", "true")
    raise ArgumentError, "SENTRY_ENABLED 必须为 true 或 false" unless %w[true false].include?(enabled)
    # 环境策略优先于 CI 开关，开发/测试包不能通过覆盖 DSN 或采样误开启。
    environment_enabled = policy.fetch("enabled") == true
    reporting = environment_enabled && enabled == "true"
    # 开发和测试 Debug 包切换环境后，由启动时的实际环境决定是否读取默认 DSN。
    defer_to_debug = debug && !environment_enabled && enabled == "true"
    dsn = reporting ? env.fetch("SENTRY_DSN", config.fetch("SENTRY_DSN")) : "" unless defer_to_debug
    validate_dsn(dsn) if reporting
    rate = Float(env.fetch("SENTRY_TRACES_SAMPLE_RATE", policy.fetch("tracesSampleRate")).to_s, exception: false)
    unless rate && rate.finite? && rate.between?(0, 1)
      raise ArgumentError, "采样率 SENTRY_TRACES_SAMPLE_RATE 必须为 0 到 1 的有限数字"
    end

    version = YAML.safe_load(File.read(File.join(root, "pubspec.yaml"))).fetch("version", "").to_s
    name, number = version.split("+", 2)
    name = build_name unless build_name.to_s.empty?
    # Android 的 Gradle 默认版本来自 config.gradle，不能误用 pubspec 名称。
    name = MSXAndroidStoreArtifacts.version_name(root: root, explicit: build_name) if android
    number = build_number unless build_number.to_s.empty?
    unless name.to_s.match?(/\A\d[0-9A-Za-z.+_-]*\z/) && number.to_s.match?(/\A\d+\z/)
      raise ArgumentError, "Sentry release 需要有效的包版本与构建号"
    end
    values = {
      "SENTRY_ENVIRONMENT" => policy.fetch("name"),
      "SENTRY_RELEASE" => "msx@#{name}+#{number}"
    }
    unless defer_to_debug
      values["SENTRY_DSN"] = dsn
      values["SENTRY_TRACES_SAMPLE_RATE"] = reporting ? rate.to_s : "0.0"
    end
    values
  end

  def self.option(args, name)
    value = nil
    args.each_with_index do |arg, index|
      value = args[index + 1] if arg == name
      value = arg.delete_prefix("#{name}=") if arg.start_with?("#{name}=")
    end
    value
  end

  def self.validate_dsn(dsn)
    uri = URI.parse(dsn)
    valid = uri.is_a?(URI::HTTPS) && !uri.host.to_s.empty? &&
      !uri.user.to_s.empty? && uri.password.nil? && uri.path.match?(/\A\/\d+\z/) &&
      uri.query.nil? && uri.fragment.nil?
    raise URI::InvalidURIError unless valid
  rescue URI::InvalidURIError
    raise ArgumentError, "SENTRY_DSN 必须为有效的 HTTPS 客户端 DSN"
  end
end
