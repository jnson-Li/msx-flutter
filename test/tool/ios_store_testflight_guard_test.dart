import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 执行真实 Store lane；凭据读取、远端查询和编译用替身记录，禁止访问真实账号。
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
  def self.prepare(**); '/fixture/symbols'; end
  def self.finish(**)
    $events << 'archive IPA'
    '/fixture/archived.ipa'
  end
end
def load_local_fastlane_env; $events << 'load credentials'; end
def sync_store_source!; end
def local_display_build_sequence; '77'; end
def resolve_ios_build_name(**); '1.10.1'; end
def app_store_connect_api_key(**)
  $events << 'create api key'
  {key_id: 'fixture'}
end
def latest_testflight_build_number(**)
  $events << 'query TestFlight'
  raise 'unexpected TestFlight query'
end
def with_ios_store_build_number(number, **); $written_build_number = number; $events << 'write project'; yield; end
def fvm_flutter(*); $events << 'dependencies'; end
def ensure_l10n_generated; end
def fvm_flutter_build(*); $events << 'build'; end
def latest_artifact(*); '/fixture/store.ipa'; end
def sh(*); $events << 'verify privacy'; end
def upload_to_testflight(**options)
  $events << 'upload'
  $upload = options
end
def system(*); true; end
class << Dir
  def glob(*); $events << 'clean artifacts'; []; end
end
$events = []
error = nil
begin
  options = {netenv: 'prd'}
  options[:build_number] = ARGV[1] if ARGV[1]
  $lanes.fetch('ios_store').call(options)
rescue => e
  error = e.message
end
puts JSON.generate(error: error, upload: $upload, events: $events, written_build_number: $written_build_number)
''';

  Future<Map<String, dynamic>> run({
    String ciKey = '',
    String keyContent = '',
    String? buildNumber,
  }) async {
    final result = await Process.run('ruby', [
      '-e',
      harness,
      File('fastlane/Fastfile').absolute.path,
      if (buildNumber != null) buildNumber,
    ], environment: {
      'CI': ciKey == 'CI' ? 'true' : '',
      'GITLAB_CI': ciKey == 'GITLAB_CI' ? 'true' : '',
      'CI_COMMIT_REF_PROTECTED': 'true',
      'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
      'APP_STORE_CONNECT_KEY_ID': keyContent.isEmpty ? '' : 'fixture',
      'APP_STORE_CONNECT_ISSUER_ID': keyContent.isEmpty ? '' : 'fixture',
      'APP_STORE_CONNECT_API_KEY_BASE64': keyContent,
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout as String) as Map<String, dynamic>;
  }

  for (final missing in [true, false]) {
    test('本地凭据${missing ? '为空' : '无效'}时仍生成 IPA', () async {
      final data = await run(keyContent: missing ? '' : 'invalid base64');
      expect(data['error'], isNull);
      expect(data['events'], [
        'load credentials',
        'clean artifacts',
        'dependencies',
        'write project',
        'build',
        'verify privacy',
        'archive IPA',
      ]);
      expect(data['upload'], isNull);
    });
  }

  test('本地显式构建号透传，非法值在清理和编译前退出', () async {
    final valid = await run(buildNumber: '1800000000');
    expect(valid['error'], isNull);
    expect(valid['written_build_number'], '1800000000');
    final invalid = await run(buildNumber: '180');
    expect(invalid['error'], contains('build_number 格式错误'));
    expect(invalid['events'], ['load credentials']);
  });

  for (final ciKey in ['CI', 'GITLAB_CI']) {
    test('$ciKey 继续使用 API 凭据构建并上传归档后的 IPA', () async {
      final data = await run(ciKey: ciKey, keyContent: base64Encode([1]));
      expect(data['error'], isNull);
      expect(data['events'], containsAllInOrder([
        'load credentials',
        'create api key',
        'clean artifacts',
        'dependencies',
        'write project',
        'build',
        'verify privacy',
        'archive IPA',
        'upload',
      ]));
      expect(data['events'], isNot(contains('query TestFlight')));
      expect(data['upload'], {
        'api_key': {'key_id': 'fixture'},
        'ipa': '/fixture/archived.ipa',
        'skip_waiting_for_build_processing': true,
      });
    });

    test('$ciKey 缺少上传凭据时仍在编译前退出', () async {
      final data = await run(ciKey: ciKey);
      expect(data['error'], contains('缺少 APP_STORE_CONNECT_KEY_ID'));
      expect(data['events'], ['load credentials']);
      expect(data['upload'], isNull);
    });
  }
}
