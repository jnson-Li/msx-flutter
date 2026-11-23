import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 直接运行 Fastfile 中的 ios_store lane，以 stub 隔离 Xcode、签名和 App Store Connect。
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
module MSXIOSStoreArtifacts
  def self.prepare(**options); $prepared = options; '/fixture/ios symbols'; end
  def self.finish(**options)
    $archived = options
    raise 'fixture archive failure' if ENV['FIXTURE_ARCHIVE_FAILURE'] == 'true'
    '/fixture/ios symbols/MSXPro.ipa'
  end
end
def load_local_fastlane_env; end
def sync_store_source!
  $sync_calls += 1
  raise 'fixture sync failure' if ENV['FIXTURE_SYNC_FAILURE'] == 'true'
end
def local_display_build_sequence; $sequence_calls += 1; '77'; end
def resolve_ios_build_number(**options)
  $build_number_options = options
  '1234567890'
end
def app_store_connect_api_key(**); {key: 'fixture'}; end
def latest_testflight_build_number(**); 0; end
def write_xcode_build_number(*); end
def with_ios_store_build_number(build_number, restore:)
  $restore_project = restore
  write_xcode_build_number(build_number)
  yield
end
def fvm_flutter(*); end
def ensure_l10n_generated; end
def fvm_flutter_build(args, **options)
  $signing_mode = options[:signing_mode]; $build_args = args
  raise 'fixture build failure' if ENV['FIXTURE_BUILD_FAILURE'] == 'true'
end
def latest_artifact(*); '/tmp/mock-store.ipa'; end
def sh(*args)
  $privacy_checks << args
  raise 'fixture privacy check failure' if ENV['FIXTURE_PRIVACY_FAILURE'] == 'true'
end
def upload_to_testflight(**options); $uploads += 1; $uploaded_ipa = options[:ipa]; end
def notify_local_build(**); $notifications += 1; end
def system(*args); $opened << args; true; end
class << Dir
  def glob(*); []; end
end
$uploads = 0
$notifications = 0
$sync_calls = 0
$sequence_calls = 0
$opened = []
$privacy_checks = []
options = JSON.parse(ARGV[1], symbolize_names: true)
error = nil
begin
  $lanes.fetch('ios_store').call(options)
rescue => e
  error = e.message
end
puts JSON.generate(error: error, uploads: $uploads,
                   notifications: $notifications,
                   sync_calls: $sync_calls, sequence_calls: $sequence_calls,
                   restore_project: $restore_project,
                   build_number_options: $build_number_options,
                   prepared: $prepared, archived: $archived, uploaded_ipa: $uploaded_ipa,
                   privacy_checks: $privacy_checks, opened: $opened, signing_mode: $signing_mode, build_args: $build_args)
''';

  for (final scenario in ['local', 'ci', 'local devtool', 'ci devtool', 'development', 'ci development',
    'invalid', 'sync failure', 'ci build failure', 'ci archive failure', 'ci privacy failure']) {
    test('ios_store lane $scenario behavior', () async {
      final isCi = scenario == 'ci' || scenario.startsWith('ci ');
      final development = scenario.contains('development');
      final rejected = scenario == 'ci development' || scenario == 'invalid';
      final result = await Process.run(
        'ruby',
        [
          '-e',
          harness,
          File('fastlane/Fastfile').absolute.path,
          jsonEncode({
            'netenv': 'prd',
            if (scenario.endsWith('devtool')) 'enable_devtool': 'true',
            if (development) 'signing_mode': 'development',
            if (scenario == 'invalid') 'signing_mode': 'invalid',
          }),
        ],
        environment: {
          'CI': isCi ? 'true' : '',
          'GITLAB_CI': isCi ? 'true' : '',
          'CI_COMMIT_REF_PROTECTED': 'true',
          'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
          'FIXTURE_SYNC_FAILURE': scenario == 'sync failure' ? 'true' : '',
          'FIXTURE_BUILD_FAILURE': scenario == 'ci build failure' ? 'true' : '',
          'FIXTURE_PRIVACY_FAILURE': scenario == 'ci privacy failure' ? 'true' : '',
          'FIXTURE_ARCHIVE_FAILURE': scenario == 'ci archive failure' ? 'true' : '',
          ...{
            'APP_STORE_CONNECT_KEY_ID': 'fixture',
            'APP_STORE_CONNECT_ISSUER_ID': 'fixture',
            'APP_STORE_CONNECT_API_KEY_BASE64':
                base64Encode(utf8.encode('fixture')),
          },
        },
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final data = jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      expect(data['notifications'], 0);
      // 同步失败必须在分配序号、构建及上传前停止，避免打出未同步代码的 Store 包。
      if (scenario == 'sync failure') {
        expect(data['error'], 'fixture sync failure');
        expect(data['sync_calls'], 1);
        expect(data['sequence_calls'], 0);
        expect(data['build_args'], isNull);
        expect(data['uploads'], 0);
        return;
      }
      if (rejected) {
        expect(data['error'], contains(scenario == 'invalid' ? '仅支持' : '禁止'));
        expect(data['uploads'], 0);
        expect(data['build_args'], isNull);
        expect(data['sequence_calls'], 0);
        expect(data['sync_calls'], 0);
        return;
      }
      if (scenario == 'ci build failure') {
        expect(data['privacy_checks'], isEmpty);
      } else {
        expect(data['privacy_checks'], [[
          'python3',
          File('scripts/check_store_ipa_privacy.py').absolute.path,
          '/tmp/mock-store.ipa',
        ]]);
      }
      if (scenario == 'ci privacy failure') {
        expect(data['error'], 'fixture privacy check failure');
        expect(data['uploads'], 0);
        expect(data['opened'], isEmpty);
        expect(data['archived'], isNull);
        return;
      }
      // 编译或归档失败不得上传，也不能打开目录让失败包被当成交付件。
      if (scenario.endsWith('build failure') ||
          scenario.endsWith('archive failure')) {
        expect(data['error'], 'fixture ${scenario.substring(3)}');
        expect(data['uploads'], 0);
        expect(data['opened'], isEmpty);
        if (scenario.endsWith('build failure')) expect(data['archived'], isNull);
        return;
      }
      expect(data['error'], isNull);
      expect(data['sync_calls'], 1);
      expect(data['signing_mode'], development ? 'development' : isNull);
      expect(data['build_args'], contains('--flavor=store'));
      expect(data['build_args'], contains('--obfuscate'));
      expect(data['build_args'],
          contains('--split-debug-info=/fixture/ios symbols/dart'));
      expect(data['prepared']['build_number'], '1234567890');
      expect(data['archived']['directory'], '/fixture/ios symbols');
      expect(data['archived']['ipa'], '/tmp/mock-store.ipa');
      expect(data['archived']['signing_mode'],
          development ? 'development' : 'distribution');
      expect(data['build_args'], contains('--dart-define=MSXEnv=prd'));
      expect(data['build_args'], contains('--dart-define=MSX_PACKAGE_PURPOSE=store'));
      expect(data['build_args'], contains('--dart-define=ENABLE_DEVTOOL=false'));
      expect(data['build_args'], isNot(contains('--dart-define=ENABLE_DEVTOOL=true')));
      expect(data['uploads'], isCi ? 1 : 0);
      expect(data['uploaded_ipa'],
          isCi ? '/fixture/ios symbols/MSXPro.ipa' : isNull);
      expect(data['build_number_options'], {'explicit': null});
      expect(data['sequence_calls'], isCi ? 1 : 0);
      expect(data['restore_project'], !isCi);
      final buildArgs = (data['build_args'] as List).cast<String>();
      expect(
        buildArgs.where((argument) =>
            argument.startsWith('--dart-define=MSX_LOCAL_BUILD_SEQUENCE=')),
        isCi ? ['--dart-define=MSX_LOCAL_BUILD_SEQUENCE=77'] : isEmpty,
      );
      if (!isCi && Platform.isMacOS) {
        final opened = (data['opened'] as List).cast<List<dynamic>>();
        expect(
          opened.any((command) =>
              command.first == 'open' &&
              command.last == '/fixture/ios symbols'),
          isTrue,
        );
      }
    });
  }

  // 用临时工程运行真实构建号写入脚本，验证构建完成和异常退出后的恢复行为。
  const restoreHarness = r'''
require 'json'
def desc(*); end
def lane(*); end
alias private_lane lane
load ARGV[0]
Object.send(:remove_const, :PROJECT_ROOT)
Object.const_set(:PROJECT_ROOT, ARGV[1])
module UI
  def self.user_error!(message); raise message; end
end
if ARGV[2] == 'write failure'
  def write_xcode_build_number(*)
    File.write(File.join(PROJECT_ROOT, 'ios/MSX.xcodeproj/project.pbxproj'), 'partial write')
    raise 'fixture write failure'
  end
end
error = nil
during = nil
path = File.join(PROJECT_ROOT, 'ios/MSX.xcodeproj/project.pbxproj')
begin
  with_ios_store_build_number('1234567890', restore: ARGV[3] == 'local') do
    during = File.read(path)
    raise 'fixture build failure' if ARGV[2] == 'build failure'
  end
rescue => exception
  error = exception.message
end
puts JSON.generate(error: error, during: during, after: File.read(path))
''';

  for (final mode in ['local', 'ci']) {
    for (final scenario in ['success', 'build failure', 'write failure']) {
      test('Store 工程构建号 $mode $scenario', () async {
        final directory = Directory.systemTemp.createTempSync('store-number-');
        addTearDown(() => directory.deleteSync(recursive: true));
        Directory('${directory.path}/ios/MSX.xcodeproj')
            .createSync(recursive: true);
        Directory('${directory.path}/scripts').createSync();
        File('scripts/set_xcode_build_number.rb')
            .copySync('${directory.path}/scripts/set_xcode_build_number.rb');
        const original = '// 工程配置\nCURRENT_PROJECT_VERSION = 100;\n'
            'CURRENT_PROJECT_VERSION = 200;\n';
        File('${directory.path}/ios/MSX.xcodeproj/project.pbxproj')
            .writeAsStringSync(original);
        final result = await Process.run('ruby', [
          '-e', restoreHarness, File('fastlane/Fastfile').absolute.path,
          directory.path, scenario, mode,
        ]);
        expect(result.exitCode, 0, reason: '${result.stderr}');
        final data = jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
        expect(data['error'], scenario == 'success'
            ? isNull : 'fixture $scenario');
        if (scenario != 'write failure') {
          expect(data['during'],
              '// 工程配置\nCURRENT_PROJECT_VERSION = 1234567890;\n'
              'CURRENT_PROJECT_VERSION = 1234567890;\n');
        }
        expect(data['after'], mode == 'local' ? original :
            scenario == 'write failure' ? 'partial write' : data['during']);
      });
    }
  }
}
