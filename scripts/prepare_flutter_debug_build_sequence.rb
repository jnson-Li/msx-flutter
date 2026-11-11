#!/usr/bin/env ruby
# Prepare the compile-time display sequence consumed by VS Code Flutter launches.
require "fileutils"
require "json"
require "open3"
require "tempfile"

root = File.expand_path("..", __dir__)
platform = ARGV.fetch(0, "ios")
abort("platform must be ios or android") unless %w[ios android].include?(platform)

# Debug 启动只生成本地展示序号，不改 Xcode 原生构建号或覆盖最近打包的产物信息。
# CURRENT_PROJECT_VERSION 由本地打包及 CI 打包入口更新。

sequence_script = File.join(root, "scripts/next_local_build_sequence.rb")
debug_counter_path = File.join(root, ".dart_tool/msx_debug_build_sequence")
output_path = File.join(root, ".dart_tool/msx_local_build_sequence.json")
FileUtils.mkdir_p(File.dirname(output_path))
# 分配序号和写入启动参数需串行完成，防止较早的并发启动覆盖最新的参数文件。
# Debug 计数与安装包计数独立，都保存在已忽略的本地文件中。
File.open("#{output_path}.lock", File::RDWR | File::CREAT, 0o600) do |lock|
  lock.flock(File::LOCK_EX)
  sequence, status = Open3.capture2(
    { "MSX_BUILD_SEQUENCE_FILE" => debug_counter_path },
    "ruby",
    sequence_script
  )
  abort("failed to allocate local build sequence") unless status.success?
  defines = { "MSX_LOCAL_BUILD_SEQUENCE" => sequence.strip }
  key_name = "USER_BEHAVIOR_LOG_AES_KEY"
  key_path = File.join(Dir.home, ".config", "msx-fastlane", "#{key_name}.txt")
  begin
    key = File.binread(key_path).strip
    if key.match?(/\A[0-9a-fA-F]{64}\z/)
      defines[key_name] = key
    else
      warn "[MSX Debug] 诊断归档密钥格式无效，诊断日志仅保存在内存，设置页隐藏诊断日志入口。"
    end
  rescue SystemCallError, IOError
    warn "[MSX Debug] 无法读取本机诊断归档密钥，诊断日志仅保存在内存，设置页隐藏诊断日志入口。"
  end

  # 启动配置仅传文件路径。原子替换也会收紧旧参数文件的权限并清除失效的密钥。
  begin
    Tempfile.create(["msx-debug-defines-", ".json"], File.dirname(output_path)) do |file|
      file.write(JSON.generate(defines))
      file.close
      File.rename(file.path, output_path)
    end
  rescue SystemCallError, IOError => error
    # 不能继续使用旧参数文件：旧文件可能仍包含上一把有效密钥。
    # 只输出异常类型，不输出文件内容、构建参数或可能含秘密的异常消息。
    abort("[MSX Debug] 无法更新启动参数（#{error.class}），已停止启动，请检查目录权限后重试。")
  end
end
