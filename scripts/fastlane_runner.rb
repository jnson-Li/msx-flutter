# frozen_string_literal: true

# 用法：bundle exec ruby scripts/fastlane_runner.rb ios_store netenv:prd
# Fastlane 在读取 Fastfile 前加载全部内置 actions；本地 Store lane 只用 sh，
# 因此提前加载 sh 并跳过全量扫描，避免启动时加载无关的 AWS/Google SDK。
# 该入口随仓库分发，使用项目锁定的 gem，不修改已安装的 Fastlane 文件。
require "bundler/setup"
require "fastlane"

ci_run = %w[CI GITLAB_CI].any? do |key|
  %w[true 1].include?(ENV[key].to_s.downcase)
end

if ARGV.first == "ios_store" && !ci_run
  require "fastlane/actions/sh"
  require "fastlane/helper/sh_helper"

  # 仅本地 ios_store 使用精简加载；其他 lane 和 CI 保留 Fastlane 默认加载流程。
  module Fastlane
    module Actions
      def self.load_default_actions; end
      def self.load_helpers; end
    end
  end
end

load Gem.bin_path("fastlane", "fastlane")
