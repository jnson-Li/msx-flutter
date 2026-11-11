# frozen_string_literal: true

require "base64"
require "fileutils"
require "json"
require "open3"
require "tempfile"
require "tmpdir"

# 发布密钥注入仅供本项目独占 Runner 的专用打包机使用：主机及 Runner 用户
# 不与不受信任的项目、任务或登录账号共用；该前提由部署配置保证，本模块不检测主机独占性。
# 私有临时文件避免在 Flutter/Gradle 入口参数中直接暴露密钥，但 SDK 后续编译子进程
# 仍可能把 Dart define 放入命令行；同机进程可见性不能靠文件权限或日志替换解决。
# Protected 引用、禁用 CI_DEBUG_TRACE、输出过滤和临时文件清理是附加措施，
# 不代表此实现适合共享 Runner，也不保证编入安装包的对称密钥无法被提取。
module MSXDiagnosticArchiveBuild
  KEY_NAME = "USER_BEHAVIOR_LOG_AES_KEY"

  MEMORY_ONLY_DEFINE = "MSX_DIAGNOSTIC_LOGS_MEMORY_ONLY=true"

  def self.check_ci_configuration
    return unless ENV["GITLAB_CI"] == "true"
    return if ci_key

    warn "警告：未配置 #{KEY_NAME}，继续打包，此安装包的用户诊断日志仅保存在内存，无法落盘、导出或上传。"
  end

  def self.without_key(args, gradle: false)
    return args unless ENV["GITLAB_CI"] == "true"

    return [*args, "--dart-define=#{MEMORY_ONLY_DEFINE}"] unless gradle

    encoded = Base64.strict_encode64(MEMORY_ONLY_DEFINE)
    args.map do |arg|
      arg.start_with?("-Pdart-defines=") ? "#{arg},#{encoded}" : arg
    end
  end

  def self.ci_key
    return unless ENV["GITLAB_CI"] == "true"

    key = ENV[KEY_NAME].to_s
    # 无密钥时继续内存模式打包，不受引用保护状态和调试追踪设置影响。
    return if key.empty?

    unless ENV["CI_COMMIT_REF_PROTECTED"] == "true"
      raise ArgumentError, "诊断归档密钥只允许在 GitLab 受保护引用上打包"
    end
    if ENV["CI_DEBUG_TRACE"].to_s.casecmp?("true")
      raise ArgumentError, "使用诊断归档密钥打包时必须关闭 CI_DEBUG_TRACE"
    end

    unless key.match?(/\A[0-9a-fA-F]{64}\z/)
      raise ArgumentError, "请设置 GitLab CI/CD 变量 #{KEY_NAME}（64 个十六进制字符）"
    end
    key
  end

  def self.flutter(prefix, args, root:, key:)
    ios = args.first(2) == ["build", "ipa"]
    Tempfile.create(["msx-diagnostic-defines-", ".json"], "/tmp") do |file|
      file.write(JSON.generate(KEY_NAME => key))
      file.close
      command = [*prefix, *args, "--dart-define-from-file=#{file.path}"]
      if ios
        run(command, root: root, key: key, env: {})
      else
        run_android(command, root: root, key: key)
      end
    end
  ensure
    if ios
      FileUtils.rm_f(%w[Generated.xcconfig flutter_export_environment.sh].map do |name|
        File.join(root, "ios", "Flutter", name)
      end)
    end
  end

  def self.gradle(args, root:, key:)
    encoded = Base64.strict_encode64("#{KEY_NAME}=#{key}")
    defines = args.find { |arg| arg.start_with?("-Pdart-defines=") }
    raise ArgumentError, "缺少 Gradle Dart define 参数" unless defines

    Dir.mktmpdir("msx-diagnostic-defines-", "/tmp") do |directory|
      data_path = File.join(directory, "defines")
      init_path = File.join(directory, "diagnostic.init.gradle")
      File.write(data_path, "#{defines.delete_prefix('-Pdart-defines=')},#{encoded}",
                 mode: "w", perm: 0600)
      File.write(init_path, <<~GROOVY, mode: "w", perm: 0600)
        gradle.beforeProject { project ->
          project.extensions.extraProperties.set("dart-defines",
              new File(#{JSON.generate(data_path)}).getText("UTF-8"))
        }
      GROOVY
      remaining_args = args.reject { |arg| arg == defines }
      run_android(["android/gradlew", *remaining_args, "--init-script", init_path,
                   "--no-daemon", "--no-build-cache", "--console=plain"],
                  root: root, key: key)
    end
  end

  def self.run_android(command, root:, key:)
    Dir.mktmpdir("msx-diagnostic-gradle-", "/tmp") do |daemon_dir|
      options = [ENV["GRADLE_OPTS"], "-Dorg.gradle.daemon=false",
                 "-Dorg.gradle.caching=false",
                 "-Dorg.gradle.daemon.registry.base=#{daemon_dir}"].compact.join(" ")
      run(command, root: root, key: key, env: { "GRADLE_OPTS" => options })
    end
  end

  def self.run(command, root:, key:, env:)
    # 只把清理后的输出交给 Fastlane/CI 的日志收集器，避免输出原值或编译参数中的 Base64。
    encoded_define = Base64.strict_encode64("#{KEY_NAME}=#{key}")
    encoded_key = Base64.strict_encode64(key)
    secrets = [encoded_define, encoded_key, key].map(&:b)
    status = nil
    Open3.popen2e({ KEY_NAME => nil }.merge(env), *command, chdir: root) do |input, output, child|
      input.close
      output.binmode
      output.each_line do |line|
        secrets.each { |secret| line = line.gsub(secret, "[REDACTED]") }
        $stdout.write(line)
        $stdout.flush
      end
      status = child.value
    end
    raise "诊断归档打包命令失败（退出状态 #{status.exitstatus || status.termsig}）" unless status.success?
  end

  private_class_method :run, :run_android
end
