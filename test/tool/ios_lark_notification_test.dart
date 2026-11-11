import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 执行真实 ios lane，隔离构建、签名、文件清理和上传；捕获通知参数后
  // 用脚本 dry-run 验证实际卡片，整个测试不调用外部服务或发送消息。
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
def testflight_api_key; {}; end
def local_display_build_sequence; nil; end
def resolve_ios_build_number(**); '1'; end
def write_build_number_file(*); end
def write_xcode_build_number(*); end
def fvm_flutter(*); end
def ensure_l10n_generated; end
def fvm_flutter_build(*); end
def latest_artifact(*); '/tmp/mock.ipa'; end
class << Dir
  def glob(*); []; end
end
def upload_to_testflight(**)
  raise 'mock TestFlight failure' if $fail_upload
end
def sh(*args)
  if args[1].end_with?('/scripts/notify_lark_card.sh')
    $notifications << args.drop(2)
  end
end
options = JSON.parse(ARGV[1], symbolize_names: true)
$fail_upload = ARGV[2] == 'failure'
$notifications = []
error = nil
begin
  $lanes.fetch('ios').call(options)
rescue => e
  error = e.message
end
puts JSON.generate(notifications: $notifications, error: error)
''';

  for (final scenario in ['fir', 'testflight', 'both', 'failure', 'ci', 'gitlab']) {
    test('iOS notification channel: $scenario', () async {
      final isTestFlight = scenario != 'fir';
      final result = await Process.run(
        'ruby',
        [
          '-e',
          harness,
          File('fastlane/Fastfile').absolute.path,
          jsonEncode({
            'netenv': 'test',
            'open_output': 'false',
            if (isTestFlight) 'upload_testflight': 'true',
            if (scenario == 'both') 'upload_fir': 'true',
          }),
          scenario,
        ],
        environment: {
          'FIR_API_TOKEN': 'offline-test-placeholder',
          'CI': scenario == 'ci' ? 'true' : '',
          'GITLAB_CI': scenario == 'gitlab' ? 'true' : '',
          'CI_COMMIT_REF_PROTECTED': 'true',
          'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
        },
      );
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final data = jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
      final notifications = data['notifications'] as List;
      if (scenario == 'failure') {
        expect(data['error'], 'mock TestFlight failure');
        expect(notifications, isEmpty);
        return;
      }
      expect(data['error'], isNull);
      if (scenario == 'ci' || scenario == 'gitlab') {
        expect(notifications, isEmpty);
        return;
      }
      expect(notifications, hasLength(1));
      final args = (notifications.single as List).cast<String>();
      final url = isTestFlight
          ? 'https://testflight.apple.com/join/PszZs2Np'
          : 'https://fir.xcxwo.com/cxw6tzeq';
      expect(args[args.indexOf('--download-url') + 1], url);

      // 显式提供假 webhook 与版本信息，避免读取本机凭据或构建产物。
      final card = await Process.run(
        'bash',
        [
          'scripts/notify_lark_card.sh',
          ...args,
          '--version',
          '1.0.0',
          '--build',
          '1',
          '--dry-run',
        ],
        environment: {'LARK_NOTIFY_ROBOT': 'https://example.invalid/offline'},
      );
      expect(card.exitCode, 0, reason: '${card.stderr}');
      final payload = card.stdout
          .toString()
          .split('===== dry-run payload =====')
          .last
          .split('===== end =====')
          .first;
      final content = jsonEncode(jsonDecode(payload));
      expect(content, contains('"url":"$url"'));
      expect(
          content, contains('**渠道**：${isTestFlight ? 'TestFlight' : 'FIR'}'));
      expect(
          content,
          contains(isTestFlight
              ? 'img_v3_0215o_3bf9ba0a-754e-44b1-8a19-2e31b37a24hu'
              : 'img_v3_0215o_c163f8fe-e9d7-4e0b-aacf-3ecd35cb6ahu'));
      expect(content.contains('设备 UUID 注册'), !isTestFlight);
    });
  }
}
