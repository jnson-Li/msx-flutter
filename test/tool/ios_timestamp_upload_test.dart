import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 执行真实 Fastfile 和构建号函数，隔离签名、文件改写、编译与上传。
  // 记录远端查询次数和事件顺序，防止查询异常被吞掉后让测试误以为没有查询。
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
  def self.prepare(**); '/fixture/store artifacts'; end
  def self.finish(**options)
    $events << 'archive'
    $archive_input = options[:ipa]
    raise 'fixture archive failure' if $scenario == 'archive failure'
    '/fixture/store artifacts/MSXPro.ipa'
  end
end
def load_local_fastlane_env; end
def sync_store_source!; end
def local_display_build_sequence; nil; end
def default_ios_build_number(*); '1792731600'; end
def testflight_api_key; {}; end
def app_store_connect_api_key(**); {}; end
def app_store_build_number(**)
  $queries += 1
  raise 'Unexpected remote build-number query'
end
alias latest_testflight_build_number app_store_build_number
def write_build_number_file(*); end
def write_xcode_build_number(*); end
def fvm_flutter(*); end
def ensure_l10n_generated; end
def fvm_flutter_build(args, **)
  $events << 'build'
  $build_args = args
  raise 'fixture build failure' if $scenario == 'build failure'
end
def latest_artifact(*)
  $events << 'find IPA'
  $scenario == 'missing IPA' ? nil : '/fixture/app.ipa'
end
def sh(*)
  $events << 'verify privacy'
  raise 'fixture privacy check failure' if $scenario == 'privacy failure'
end
def upload_to_testflight(**options)
  $events << 'upload'
  $uploaded_ipa = options[:ipa]
  raise 'fixture upload failure' if $scenario == 'upload failure'
end
def notify_local_build(**); end
def system(*); true; end
class << Dir
  def glob(*); []; end
end
$queries = 0
$events = []
$scenario = ARGV[2]
options = JSON.parse(ARGV[3], symbolize_names: true)
error = nil
value = nil
begin
  if ARGV[1] == 'helper'
    value = resolve_ios_build_number(explicit: options[:build_number])
  else
    $lanes.fetch(ARGV[1]).call(options)
  end
rescue => e
  error = e.message
end
puts JSON.generate(value: value, error: error, queries: $queries,
                   events: $events, build_args: $build_args,
                   archive_input: $archive_input, uploaded_ipa: $uploaded_ipa)
''';

  Future<Map<String, dynamic>> run(
      String lane, String scenario, Map<String, dynamic> options) async {
    final result = await Process.run('ruby', [
      '-e',
      harness,
      File('fastlane/Fastfile').absolute.path,
      lane,
      scenario,
      jsonEncode(options),
    ], environment: {
      'CI': 'true',
      'GITLAB_CI': 'true',
      'CI_COMMIT_REF_PROTECTED': 'true',
      'USER_BEHAVIOR_LOG_AES_KEY': List.filled(64, 'a').join(),
      'APP_STORE_CONNECT_KEY_ID': 'fixture',
      'APP_STORE_CONNECT_ISSUER_ID': 'fixture',
      'APP_STORE_CONNECT_API_KEY_BASE64': base64Encode(utf8.encode('fixture')),
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
  }

  for (final explicit in [null, '', '  ', '1792731234', ' 1792731234 ']) {
    test('构建号仅使用本地时间戳或显式值：$explicit', () async {
      final data = await run('helper', 'valid', {'build_number': explicit});
      expect(data['queries'], 0);
      expect(data['error'], isNull);
      expect(
          data['value'],
          explicit == null || explicit.trim().isEmpty
              ? '1792731600'
              : '1792731234');
    });
  }

  for (final explicit in ['123', '179273123456', 'not-a-number']) {
    test('非法显式构建号在本地拒绝：$explicit', () async {
      final data = await run('helper', 'invalid', {'build_number': explicit});
      expect(data['queries'], 0);
      expect(data['error'], contains('build_number 格式错误'));
    });
  }

  // 两个真实 lane 均覆盖成功、构建失败、缺失 IPA 和上传失败；Store 另覆盖归档失败。
  for (final lane in ['ios', 'ios_store']) {
    for (final scenario in [
      'timestamp',
      'explicit',
      'build failure',
      'missing IPA',
      if (lane == 'ios_store') 'privacy failure',
      if (lane == 'ios_store') 'archive failure',
      'upload failure',
    ]) {
      test('$lane $scenario 不预查构建号，IPA 生成后再上传', () async {
        final data = await run(lane, scenario, {
          'netenv': lane == 'ios' ? 'test' : 'prd',
          'upload_testflight': 'true',
          'enable_devtool': 'true',
          'open_output': 'false',
          if (scenario == 'explicit') 'build_number': '1792731234',
        });
        expect(data['queries'], 0);
        expect(
            data['build_args'],
            contains(
                '--build-number=${scenario == 'explicit' ? '1792731234' : '1792731600'}'));
        final events = data['events'] as List;
        if (['build failure', 'missing IPA', 'privacy failure', 'archive failure'].contains(scenario)) {
          expect(data['uploaded_ipa'], isNull);
        }
        expect(
          data['build_args'],
          contains('--dart-define=MSX_PACKAGE_PURPOSE=${lane == 'ios' ? 'internal' : 'store'}'),
        );
        const testFlightFlag = '--dart-define=MSX_IOS_TESTFLIGHT=true';
        expect(
          data['build_args'],
          lane == 'ios' ? contains(testFlightFlag) : isNot(contains(testFlightFlag)),
        );
        expect(
          data['build_args'],
          contains('--dart-define=ENABLE_DEVTOOL=${lane == 'ios' ? 'true' : 'false'}'),
        );
        if (scenario == 'build failure') {
          expect(data['error'], 'fixture build failure');
          expect(events, ['build']);
        } else if (scenario == 'missing IPA') {
          expect(data['error'], contains('未找到 ipa 产物'));
          expect(events, ['build', 'find IPA']);
        } else if (scenario == 'privacy failure') {
          expect(data['error'], 'fixture privacy check failure');
          expect(events, ['build', 'find IPA', 'verify privacy']);
          expect(data['archive_input'], isNull);
        } else if (scenario == 'archive failure') {
          expect(data['error'], 'fixture archive failure');
          expect(events, ['build', 'find IPA', 'verify privacy', 'archive']);
          expect(data['archive_input'], '/fixture/app.ipa');
        } else {
          expect(events, [
            'build',
            'find IPA',
            if (lane == 'ios_store') 'verify privacy',
            if (lane == 'ios_store') 'archive',
            'upload',
          ]);
          if (lane == 'ios_store') {
            expect(data['archive_input'], '/fixture/app.ipa');
          }
          expect(
            data['uploaded_ipa'],
            lane == 'ios_store'
                ? '/fixture/store artifacts/MSXPro.ipa'
                : '/fixture/app.ipa',
          );
          expect(data['error'],
              scenario == 'upload failure' ? 'fixture upload failure' : isNull);
        }
      });
    }
  }
}
