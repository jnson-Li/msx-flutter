# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'json'
require 'tmpdir'

# Store 产物和符号按构建隔离保留，避免重复打包覆盖后无法还原线上崩溃。
module MSXAndroidStoreArtifacts
  def self.variant_directories(root, category, flavor)
    expected = "#{flavor}Release".downcase
    Dir.glob(File.join(root, 'build/app/outputs', category, '*')).select do |path|
      File.directory?(path) && File.basename(path).downcase == expected
    end
  end

  def self.prepare(root:, flavor:, build_number:)
    base = File.join(root, 'artifacts/android-store', flavor)
    FileUtils.mkdir_p(base)
    directory = Dir.mktmpdir("#{build_number}-", base)
    FileUtils.mkdir_p(File.join(directory, 'dart'))
    # 只清理本渠道旧 AAB 和旧 mapping，失败构建不得被误认成新的成功产物。
    variant_directories(root, 'bundle', flavor).each do |path|
      Dir.glob(File.join(path, '*.aab')).each { |file| FileUtils.rm_f(file) }
    end
    variant_directories(root, 'mapping', flavor).each { |path| FileUtils.rm_rf(path) }
    directory
  end

  # 只有 AAB 与两类还原符号都存在才交付成功，并记录校验值以关联准确的发布包。
  def self.finish(root:, flavor:, build_number:, directory:)
    bundles = variant_directories(root, 'bundle', flavor).flat_map { |path| Dir.glob(File.join(path, '*.aab')) }
    bundle = bundles.max_by { |path| File.mtime(path) }
    raise 'Store 构建未生成 AAB' unless bundle
    raise 'Store 构建未生成 Dart SYMBOLS，不能完成符号归档' if Dir.glob(File.join(directory, 'dart/*.symbols')).empty?

    mapping = variant_directories(root, 'mapping', flavor).find { |path| File.file?(File.join(path, 'mapping.txt')) }
    raise 'Store 构建未生成 R8 mapping.txt，请检查压缩是否启用' unless mapping
    # AAB、Dart 符号、Java/Kotlin mapping 和构建信息放在同一目录，必须成套备份。
    FileUtils.cp_r(mapping, File.join(directory, 'r8'))
    archived_bundle = File.join(directory, File.basename(bundle))
    FileUtils.cp(bundle, archived_bundle)
    metadata = {
      flavor: flavor, version_code: build_number, format: 'aab',
      abis: ['arm64-v8a'], dart_obfuscation: true, r8: true, resource_shrinking: true,
      bundle: File.basename(bundle), aab_sha256: Digest::SHA256.file(bundle).hexdigest,
      dart_symbols: 'dart', r8_mapping: 'r8/mapping.txt'
    }
    File.write(File.join(directory, 'build-info.json'), JSON.pretty_generate(metadata))
    archived_bundle
  end
end
