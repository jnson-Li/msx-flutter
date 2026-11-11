import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_env_config.dart';
import 'package:msx/msx_biz/msx_user_center/msx_line_switch/msx_line_switch_env.dart';
import 'package:yaml/yaml.dart';

void main() {
  final notify = File('scripts/notify_lark_card.sh').absolute.path;
  final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
  late Directory temp;

  setUp(() => temp = Directory.systemTemp.createTempSync('android-env-'));
  tearDown(() => temp.deleteSync(recursive: true));

  // 执行真实 Android lane，拦截构建命令而不运行 Gradle，验证编译参数没有丢失 pre。
  const laneHarness = r'''
require 'json'
def desc(*); end
def lane(name, &block); ($lanes ||= {})[name.to_s] = block; end
alias private_lane lane
load ARGV[0]
module MSXAndroidStoreArtifacts
  def self.test_apk(**); '/tmp/MSXPro-test.apk'; end
end
module UI
  def self.message(*); end
  def self.success(*); end
  def self.user_error!(message); raise message; end
end
def load_local_fastlane_env; end
def local_display_build_sequence; nil; end
def write_build_number_file(*); end
def fvm_flutter(*); end
def ensure_l10n_generated; end
def latest_artifact(*); '/tmp/mock.apk'; end
def sh(*args); $commands << args; end
$commands = []
$lanes.fetch('android').call(netenv: ARGV[1], build_type: ARGV[2],
  build_number: '1700000000', distribution: 'internal', split_per_abi: 'true')
puts JSON.generate($commands)
''';
  for (final config in [
    ['pre', 'release'],
    ['test', 'internal'],
    ['pre', 'internal']
  ]) {
    test('${config[0]} ${config[1]} lane passes actual environment to Gradle',
        () async {
      final result = await Process.run('ruby', [
        '-e',
        laneHarness,
        File('fastlane/Fastfile').absolute.path,
        config[0],
        config[1]
      ], environment: {
        // 固定无密钥的 CI 场景，避免继承 Runner 密钥后提前触发保护检查。
        'CI': 'true',
        'GITLAB_CI': 'true',
        'CI_COMMIT_REF_PROTECTED': 'false',
        'CI_DEBUG_TRACE': 'false',
        'USER_BEHAVIOR_LOG_AES_KEY': '',
      });
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final commands = jsonDecode(result.stdout as String) as List;
      final args = (commands.single as List).cast<String>();
      final encoded = args
          .singleWhere((s) => s.startsWith('-Pdart-defines='))
          .substring('-Pdart-defines='.length);
      final defines =
          encoded.split(',').map((s) => utf8.decode(base64Decode(s)));
      expect(defines, contains('MSXEnv=${config[0]}'));
      // develop/test/pre 当前均使用测试 flavor，网络环境独立通过 Dart define 传递。
      const flavor = 'MSXTest';
      final buildType = config[1] == 'release' ? 'Release' : 'Internal';
      expect(args, contains('assemble$flavor$buildType'));
    });
  }

  // 固定二维码与固定下载入口按原有分发约定保留；dry-run 不发送真实通知。
  for (final environment in ['test', 'pre']) {
    test('$environment uses the original download link and QR code', () async {
      final result = await Process.run(
          'bash',
          [
            notify,
            '--platform',
            'android',
            '--netenv',
            environment,
            '--dry-run'
          ],
          workingDirectory: temp.path,
          environment: {
            'HOME': temp.path,
            'LARK_NOTIFY_ROBOT': 'https://example.invalid/offline-mock'
          });
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final output = (result.stdout as String)
          .split('===== dry-run payload =====')
          .last
          .split('===== end =====')
          .first;
      final payload = jsonDecode(output) as Map;
      final elements = payload['card']['elements'] as List;
      expect(
          elements.last['actions'][0]['url'], 'https://fir.xcxwo.com/cxw6tzeq');
      final image = elements.first['columns'][1]['elements'][0] as Map;
      expect(image['tag'], 'img');
      expect(image['img_key'],
          'img_v3_0215o_c163f8fe-e9d7-4e0b-aacf-3ecd35cb6ahu');
    });
    test(
        '$environment CI retains environment and original notification arguments',
        () {
      final script = (ci['android_${environment}_fir']['script'] as YamlList)
          .whereType<String>()
          .join('\n');
      expect(script, contains('fastlane android netenv:$environment'));
      expect(script, contains('flavor:MSXTest'));
      final buildType = environment == 'pre' ? 'release' : 'internal';
      expect(script, contains(
          'ci-artifacts/android/MSXTest/$buildType/MSXPro-test.apk'));
      expect(script, contains('--platform android --netenv $environment ||'));
      expect(script, isNot(contains('--fir-upload-info')));
    });
  }

  test('compiled pre environment reads pre and resolves pre default hosts', () {
    const defined = String.fromEnvironment('MSXEnv', defaultValue: 'prd');
    expect(jcEnv.name, defined);
    expect(MSXLineSwitchEnv.pre.networkLineListUrls.single,
        'https://pre.msxzcun.click/public/app/config.json');
    expect(MSXLineSwitchEnv.pre.defalutLineList.single.appBaseUrl,
        'https://pre.msxzcun.click');
  });
}
