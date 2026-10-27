#!/usr/bin/env ruby
# Prepare the compile-time display sequence consumed by VS Code Flutter launches.
require "fileutils"
require "json"
require "open3"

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
  File.write(output_path, JSON.generate("MSX_LOCAL_BUILD_SEQUENCE" => sequence.strip))
end
