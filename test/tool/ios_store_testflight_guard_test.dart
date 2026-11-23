import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 执行真实 Store lane；远端返回值、编译和文件清理用替身记录，禁止访问真实账号。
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
  def self.finish(**); '/fixture/archived.ipa'; end
end
def load_local_fastlane_env; end
def sync_store_source!; end
def local_display_build_sequence; '77'; end
def resolve_ios_build_name(**); '1.10.1'; end
def app_store_connect_api_key(**); {key_id: 'fixture'}; end
def latest_testflight_build_number(**options)
  $query = options
  raise 'fixture credential must not be logged' if $scenario == 'query failure'
  $latest
end
def with_ios_store_build_number(*, **); $events << 'write project'; yield; end
def fvm_flutter(*); $events << 'dependencies'; end
def ensure_l10n_generated; end
def fvm_flutter_build(*); $events << 'build'; end
def latest_artifact(*); '/fixture/store.ipa'; end
def sh(*); $events << 'verify privacy'; end
def upload_to_testflight(**); $events << 'upload'; end
def system(*); true; end
class << Dir
  def glob(*); $events << 'clean artifacts'; []; end
end
$events = []
$scenario = ARGV[1]
$latest = JSON.parse(ARGV[2])
error = nil
begin
  $lanes.fetch('ios_store').call(build_number: '1800000000')
rescue => e
  error = e.message
end
puts JSON.generate(error: error, query: $query, events: $events)
''';

  Future<Map<String, dynamic>> run(Object? latest,
      {String scenario = 'local',
      String ciKey = '',
      bool credentials = true}) async {
    final result = await Process.run('ruby', [
      '-e',
      harness,
      File('fastlane/Fastfile').absolute.path,
      scenario,
      jsonEncode(latest),
    ], environment: {
      'CI': ciKey == 'CI' ? 'true' : '',
      'GITLAB_CI': ciKey == 'GITLAB_CI' ? 'true' : '',
      'CI_COMMIT_REF_PROTECTED': 'true',
      'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
      'APP_STORE_CONNECT_KEY_ID': credentials ? 'fixture' : '',
      'APP_STORE_CONNECT_ISSUER_ID': credentials ? 'fixture' : '',
      'APP_STORE_CONNECT_API_KEY_BASE64':
          credentials ? base64Encode(utf8.encode('fixture')) : '',
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout as String) as Map<String, dynamic>;
  }

  for (final latest in [1799999999, '1799999999', 0]) {
    test('本地构建号高于远端 $latest，或没有历史包时继续', () async {
      final data = await run(latest);
      expect(data['error'], isNull);
      expect(data['query'], {
        'api_key': {'key_id': 'fixture'},
        'app_identifier': 'com.msxfintech.msxex',
        'platform': 'ios',
        'initial_build_number': 0,
      });
      expect(data['events'], containsAllInOrder(['build', 'verify privacy']));
      expect(data['events'], isNot(contains('upload')));
    });
  }

  for (final latest in [1800000000, 1800000001]) {
    test('本地构建号不大于远端 $latest 时，在清理及编译前退出', () async {
      final data = await run(latest);
      expect(data['error'], contains('必须大于 TestFlight 最新构建号'));
      expect(data['events'], isEmpty);
    });
  }

  for (final latest in [null, '', 'unknown', -1, '1.2.3']) {
    test('远端构建号无效 $latest 时禁止继续', () async {
      final data = await run(latest);
      expect(data['error'], contains('TestFlight 返回的构建号无效'));
      expect(data['events'], isEmpty);
    });
  }

  test('远端查询失败时退出，错误信息不回显凭据或接口响应', () async {
    final data = await run(0, scenario: 'query failure');
    expect(data['error'], contains('查询 TestFlight 最新构建号失败'));
    expect(data['error'], isNot(contains('fixture credential')));
    expect(data['events'], isEmpty);
  });

  test('本地缺少查询凭据时退出', () async {
    final data = await run(0, credentials: false);
    expect(data['error'], contains('缺少 APP_STORE_CONNECT_KEY_ID'));
    expect(data['query'], isNull);
    expect(data['events'], isEmpty);
  });

  for (final ciKey in ['CI', 'GITLAB_CI']) {
    test('$ciKey 中不查询 TestFlight，继续构建及上传', () async {
      final data = await run(1800000001, ciKey: ciKey);
      expect(data['error'], isNull);
      expect(data['query'], isNull);
      expect(data['events'],
          containsAllInOrder(['build', 'verify privacy', 'upload']));
    });
  }
}
