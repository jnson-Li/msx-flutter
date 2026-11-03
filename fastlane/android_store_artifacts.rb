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

  def self.package_files(root:, flavor:, format:)
    case format
    when 'aab'
      variant_directories(root, 'bundle', flavor).flat_map { |path| Dir.glob(File.join(path, '*.aab')) }
    when 'apk'
      Dir.glob(File.join(root, 'build/app/outputs/flutter-apk', "app-#{flavor.downcase}-release.apk"))
    else
      raise '正式包格式仅支持 aab / apk'
    end
  end

  def self.prepare(root:, flavor:, build_number:, format: 'aab')
    base = File.join(root, format == 'aab' ? 'artifacts/android-store' : 'artifacts/android-apk', flavor)
    FileUtils.mkdir_p(base)
    directory = Dir.mktmpdir("#{build_number}-", base)
    FileUtils.mkdir_p(File.join(directory, 'dart'))
    # 只清理本渠道同格式的旧包体和 mapping，失败构建不得被误认成新的成功产物。
    package_files(root: root, flavor: flavor, format: format).each { |file| FileUtils.rm_f(file) }
    variant_directories(root, 'mapping', flavor).each { |path| FileUtils.rm_rf(path) }
    directory
  end

  # 包体与两类还原符号必须成套交付；格式和签名标记不能与正式打包策略冲突。
  def self.finish(root:, flavor:, build_number:, directory:, unsigned: true, format: 'aab')
    raise '正式 AAB 必须无签名，正式 APK 必须签名' unless unsigned == (format == 'aab')
    bundles = package_files(root: root, flavor: flavor, format: format)
    bundle = bundles.max_by { |path| File.mtime(path) }
    raise "Store 构建未生成 #{format.upcase}" unless bundle
    raise 'Store 构建未生成 Dart SYMBOLS，不能完成符号归档' if Dir.glob(File.join(directory, 'dart/*.symbols')).empty?

    mapping = variant_directories(root, 'mapping', flavor).find { |path| File.file?(File.join(path, 'mapping.txt')) }
    raise 'Store 构建未生成 R8 mapping.txt，请检查压缩是否启用' unless mapping
    # 包体、Dart 符号、Java/Kotlin mapping 和构建信息放在同一目录，必须成套备份。
    FileUtils.cp_r(mapping, File.join(directory, 'r8'))
    # 待签名文件与普通产物使用不同名称，元数据同步标记，避免交接时误当可上传包。
    bundle_name = File.basename(bundle).sub(/\.(aab|apk)\z/, unsigned ? '.unsigned.aab' : '.signed.apk')
    archived_bundle = File.join(directory, bundle_name)
    FileUtils.cp(bundle, archived_bundle)
    metadata = {
      flavor: flavor, version_code: build_number, format: format,
      abis: ['arm64-v8a'], dart_obfuscation: true, r8: true, resource_shrinking: true,
      bundle: bundle_name, signed: !unsigned, "#{format}_sha256" => Digest::SHA256.file(bundle).hexdigest,
      dart_symbols: 'dart', r8_mapping: 'r8/mapping.txt'
    }
    File.write(File.join(directory, 'build-info.json'), JSON.pretty_generate(metadata))
    archived_bundle
  end
end
