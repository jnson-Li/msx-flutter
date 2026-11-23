# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'json'
require 'open3'
require 'tmpdir'

# 每次 Store 构建独立保存包体与符号；只有完整归档才能作为交付件。
module MSXIOSStoreArtifacts
  def self.prepare(root:, build_number:)
    raise 'iOS 构建号无效，不能创建符号目录' unless build_number.to_s.match?(/\A\d+\z/)

    base = File.join(root, 'artifacts/ios-store')
    FileUtils.mkdir_p(base)
    directory = Dir.mktmpdir("#{build_number}-", base)
    FileUtils.mkdir_p(File.join(directory, 'dart'))
    # Flutter 的归档路径固定；清除旧归档，避免失败构建复用上次的符号。
    FileUtils.rm_rf(File.join(root, 'build/ios/archive/MSX.xcarchive'))
    directory
  end

  def self.finish(root:, directory:, ipa:, build_number:, version_name:, signing_mode:)
    archive = File.join(root, 'build/ios/archive/MSX.xcarchive')
    required = {
      'IPA' => ipa,
      'Dart arm64 SYMBOLS' => File.join(directory, 'dart/app.ios-arm64.symbols'),
      '原生 dSYM' => File.join(archive, 'dSYMs/MSX.app.dSYM/Contents/Resources/DWARF/MSX'),
      'Flutter dSYM' => File.join(archive, 'dSYMs/App.framework.dSYM/Contents/Resources/DWARF/App'),
      'App' => File.join(archive, 'Products/Applications/MSX.app/MSX'),
      '归档信息' => File.join(archive, 'Info.plist')
    }
    required.each do |name, path|
      raise "iOS Store 缺少有效的 #{name}，不能完成符号归档" unless path && File.file?(path) && File.size?(path)
    end
    revision, _, status = Open3.capture3('git', '-C', root, 'rev-parse', 'HEAD')
    raise '无法记录 iOS Store 源码提交，不能完成符号归档' unless status.success?

    # 完成标记最后写入；复制失败的目录保留排查，但不会被视为成功交付。
    archived_ipa = File.join(directory, 'MSXPro.ipa')
    FileUtils.cp(ipa, archived_ipa)
    FileUtils.cp_r(archive, File.join(directory, 'MSX.xcarchive'))
    metadata = {
      version_name: version_name, build_number: build_number.to_s,
      source_revision: revision.strip, signing_mode: signing_mode,
      dart_obfuscation: true, ipa: 'MSXPro.ipa',
      ipa_sha256: Digest::SHA256.file(archived_ipa).hexdigest,
      dart_symbols: 'dart', archive: 'MSX.xcarchive'
    }
    File.write(File.join(directory, 'build-info.json'), JSON.pretty_generate(metadata))
    archived_ipa
  end
end
