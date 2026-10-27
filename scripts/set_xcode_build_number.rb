# Keep the build number embedded in Info.plist aligned with Flutter's iOS argument.
build_number = ARGV.fetch(0, '')
abort('build number must be a 10-digit Unix epoch-seconds value') unless build_number.match?(/\A\d{10}\z/)

project_file = ARGV[1] || File.expand_path('../ios/MSX.xcodeproj/project.pbxproj', __dir__)
source = File.read(project_file)
entries = source.scan(/CURRENT_PROJECT_VERSION = \d+;/)
abort("no CURRENT_PROJECT_VERSION entries found in #{project_file}") if entries.empty?

updated = source.gsub(/CURRENT_PROJECT_VERSION = \d+;/,
                      "CURRENT_PROJECT_VERSION = #{build_number};")
File.write(project_file, updated) unless updated == source
