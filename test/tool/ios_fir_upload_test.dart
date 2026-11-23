import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 执行真实的包装 lane 和 ios lane，只替换构建、文件写入和外部命令，避免签名或上传。
  const harness = r'''
require 'json'
def desc(*); end
def lane(name, &block); ($lanes ||= {})[name.to_s] = block; end
alias private_lane lane
load ARGV[0]
module UI
  def self.message(*); end
  def self.success(*); end
  def self.important(*); end
  def self.user_error!(message); raise message; end
end
def load_local_fastlane_env; end
def local_display_build_sequence; nil; end
def resolve_ios_build_number(**); '1'; end
def write_build_number_file(*); end
def write_xcode_build_number(*); end
def fvm_flutter(*); end
def ensure_l10n_generated; end
def fvm_flutter_build(args, **)
  $build_args = args
  $builds += 1
  raise 'mock build failure' if $scenario == 'build failure'
end
def latest_artifact(*); '/tmp/mock.ipa'; end
# 不访问或清理真实构建产物。
class << Dir
  def glob(*); []; end
end
def ios(options); $ios_options = options; $lanes.fetch('ios').call(options); end
def sh(*args)
  if args.any? { |arg| arg.to_s.end_with?('/scripts/upload_fir.sh') }
    raise 'missing FIR environment' unless args.last == $options[:netenv]
    $uploads += 1
    raise 'mock upload failure' if $scenario == 'upload failure'
  end
end
def system(*); true; end
$options = JSON.parse(ARGV[1], symbolize_names: true)
$scenario = ARGV[2]
$uploads = 0
$builds = 0
error = nil
begin
  $lanes.fetch('ios_test_release_fir').call($options)
rescue => e
  error = e.message
end
puts JSON.generate(uploads: $uploads, builds: $builds, error: error,
  build_config: $ios_options[:build_config], export_options: $ios_options[:export_options],
  build_args: $build_args)
''';

  for (final scenario in [
    'default',
    'enabled',
    'disabled',
    'build failure',
    'upload failure',
  ]) {
    test('iOS FIR wrapper: $scenario', () async {
      final options = <String, dynamic>{'netenv': 'test'};
      if (scenario == 'enabled') options['upload_fir'] = 'true';
      if (scenario == 'disabled') options['upload_fir'] = 'false';
      final result = await Process.run(
        'ruby',
        [
          '-e',
          harness,
          File('fastlane/Fastfile').absolute.path,
          jsonEncode(options),
          scenario,
        ],
        // 固定无密钥的 CI 场景，使正常及失败路径只受本测试夹具控制。
        environment: {
          'CI': 'true',
          'GITLAB_CI': 'true',
          'CI_COMMIT_REF_PROTECTED': 'false',
          'CI_DEBUG_TRACE': 'false',
          'USER_BEHAVIOR_LOG_AES_KEY': '',
          'FIR_API_TOKEN': 'offline-test-placeholder',
        },
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final data = jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      expect(data['builds'], 1);
      expect(data['build_config'], 'release');
      expect(data['export_options'], 'ios/ExportOptionsDev.plist');
      expect(data['build_args'],
          contains('--dart-define=MSX_PACKAGE_PURPOSE=internal'));
      expect(data['build_args'],
          isNot(contains('--dart-define=MSX_IOS_TESTFLIGHT=true')));
      expect(
        data['uploads'],
        scenario == 'disabled' || scenario == 'build failure' ? 0 : 1,
      );
      expect(
        data['error'],
        scenario.endsWith('failure') ? 'mock $scenario' : isNull,
      );
    });
  }
}
