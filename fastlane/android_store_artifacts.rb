# frozen_string_literal: true

require 'digest'
require 'fileutils'
require 'json'
require 'tmpdir'

# Store 产物和符号按构建隔离保留，避免重复打包覆盖后无法还原线上崩溃。
module MSXAndroidStoreArtifacts
  # 与 Gradle 保持相同来源：显式 build_name 优先，否则读取 Android 默认版本。
  # 构建和交付使用同一版本，拒绝空值、路径字符，避免产生错误或越界的归档文件名。
  def self.version_name(root:, explicit: nil)
    value = explicit || File.read(File.join(root, 'android/config.gradle'))[/\bversionName\s*:\s*['"]([^'"]+)['"]/, 1]
    validate_version_name(value)
  end

  def self.validate_version_name(value)
    raise 'Android 版本号无效，无法命名正式包' unless value.is_a?(String) && value.match?(/\A[0-9][0-9A-Za-z.+_-]*\z/)
    value
  end

  # 只复制构建成功的包体作为交付件，保留原始产物供 Flutter/Gradle 发现。
  # 按渠道和构建类型隔离目录，测试与预发使用相同文件名时不会互相覆盖。
  def self.test_apk(root:, source:, flavor:, build_type:)
    raise '测试 APK 不存在' unless File.file?(source)
    directory = File.join(root, 'ci-artifacts/android', flavor, build_type)
    FileUtils.mkdir_p(directory)
    artifact = File.join(directory, 'MSXPro-test.apk')
    FileUtils.cp(source, artifact)
    artifact
  end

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
  def self.finish(root:, flavor:, build_number:, directory:, version_name:, unsigned: true, format: 'aab')
    validate_version_name(version_name)
    raise '正式 AAB 必须无签名，正式 APK 必须签名' unless unsigned == (format == 'aab')
    bundles = package_files(root: root, flavor: flavor, format: format)
    bundle = bundles.max_by { |path| File.mtime(path) }
    raise "Store 构建未生成 #{format.upcase}" unless bundle
    raise 'Store 构建未生成 Dart SYMBOLS，不能完成符号归档' if Dir.glob(File.join(directory, 'dart/*.symbols')).empty?

    mapping = variant_directories(root, 'mapping', flavor).find { |path| File.file?(File.join(path, 'mapping.txt')) }
    raise 'Store 构建未生成 R8 mapping.txt，请检查压缩是否启用' unless mapping
    # 包体、Dart 符号、Java/Kotlin mapping 和构建信息放在同一目录，必须成套备份。
    FileUtils.cp_r(mapping, File.join(directory, 'r8'))
    # 正式交付名称包含本次构建版本；签名状态仍由元数据明确记录。
    bundle_name = "MSXPro-#{version_name}.#{format}"
    archived_bundle = File.join(directory, bundle_name)
    FileUtils.cp(bundle, archived_bundle)
    metadata = {
      flavor: flavor, version_code: build_number, version_name: version_name, format: format,
      abis: ['arm64-v8a'], dart_obfuscation: true, r8: true, resource_shrinking: true,
      bundle: bundle_name, signed: !unsigned, "#{format}_sha256" => Digest::SHA256.file(bundle).hexdigest,
      dart_symbols: 'dart', r8_mapping: 'r8/mapping.txt'
    }
    File.write(File.join(directory, 'build-info.json'), JSON.pretty_generate(metadata))
    archived_bundle
  end
end
