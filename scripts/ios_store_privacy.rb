# frozen_string_literal: true

module MSXIOSStorePrivacy
  def self.normalize_copied_pod_resources(frameworks, resources)
    framework_hook = <<~'SH'
      if [[ "${CONFIGURATION}" == "Release-Store" ]]; then
        python3 "${SRCROOT}/../scripts/normalize_store_privacy_manifests.py" "${destination}/$(basename "$1")"
      fi
    SH
    source = frameworks.read
    unless source.include?(framework_hook)
      signing = '  code_sign_if_enabled "${destination}/$(basename "$1")"'
      unless source.lines.count { |line| line.chomp == signing } == 1
        raise 'CocoaPods framework signing step changed; review Store privacy manifest normalization'
      end
      frameworks.write(source.sub(signing, framework_hook + signing))
    end

    resource_hook = <<~'SH'
      if [[ "${CONFIGURATION}" == "Release-Store" ]]; then
        python3 "${SRCROOT}/../scripts/normalize_store_privacy_manifests.py" "${TARGET_BUILD_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}" --app-resources
      fi
    SH
    source = resources.read
    resources.write(source + "\n" + resource_hook) unless source.include?(resource_hook)
  end
end
