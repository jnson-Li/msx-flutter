import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  // 命令替身执行真实 CI 脚本，隔离网络；覆盖正常安装、按需更新、更新失败及重试上限。
  const scenarios = [
    _Scenario('cached install', 0, '', 0, 0, 0, false),
    _Scenario('missing spec exit code', 31, '', 0, 0, 0, true),
    _Scenario('missing spec diagnostic', 1,
        'None of your spec sources contain a spec satisfying', 0, 0, 0, true),
    _Scenario('missing specification', 1,
        'Unable to find a specification for Intercom', 0, 0, 0, true),
    _Scenario('outdated repo', 1, 'spec repos are out-of-date', 0, 0, 0, true),
    _Scenario(
        'download failure', 1, 'curl: download timed out', 0, 0, 1, false),
    _Scenario('version conflict', 1,
        'CocoaPods could not find compatible versions', 0, 0, 1, false),
    _Scenario('generic update advice', 1,
        'out-of-date source repos which you can update', 0, 0, 1, false),
    _Scenario('source update fails', 31, '', 7, 0, 7, true),
    _Scenario('retry fails', 31, '', 0, 31, 31, true),
  ];
  for (final scenario in scenarios) {
    for (final systemPod in [false, true]) {
      test('${scenario.name}, system CocoaPods=$systemPod', () async {
        final temporary = await Directory.systemTemp.createTemp('ci-pods-');
        addTearDown(() => temporary.delete(recursive: true));
        final calls = File('${temporary.path}/calls');
        final result = await Process.run('bash', [
          '-c',
          r'''
pod() {
  echo "$*" >> "$MOCK_CALLS"
  if [[ "$1" == "repo" ]]; then return "$MOCK_UPDATE_STATUS"; fi
  if [[ -f "$MOCK_COUNT" ]]; then return "$MOCK_RETRY_STATUS"; fi
  touch "$MOCK_COUNT"
  echo "$MOCK_DIAGNOSTIC" >&2
  return "$MOCK_FIRST_STATUS"
}
bundle() {
  [[ "$1 $2" == "exec pod" ]] || return 99
  shift 2
  pod "$@"
}
script_path="$1"
shift
source "$script_path" "$@"
''',
          'ci-pods-test',
          File('scripts/install_ci_ios_pods.sh').absolute.path,
          if (systemPod) '--system-pod',
        ], environment: {
          'MOCK_CALLS': calls.path,
          'MOCK_COUNT': '${temporary.path}/count',
          'MOCK_FIRST_STATUS': '${scenario.firstStatus}',
          'MOCK_DIAGNOSTIC': scenario.diagnostic,
          'MOCK_UPDATE_STATUS': '${scenario.updateStatus}',
          'MOCK_RETRY_STATUS': '${scenario.retryStatus}',
        });
        expect(result.exitCode, scenario.expectedStatus,
            reason: result.stderr.toString());
        expect(calls.readAsLinesSync(), [
          'install --project-directory=ios',
          if (scenario.update) 'repo update',
          if (scenario.update && scenario.updateStatus == 0)
            'install --project-directory=ios',
        ]);
      });
    }
  }

  test('CI entry points use conditional installer and local builds do not', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    final steps = ci['.ios_job']['before_script'] as YamlList;
    expect(
        steps,
        contains('bash scripts/run_ci_logged.sh '
            'ci-failure-logs/pods.log bash scripts/install_ci_ios_pods.sh'));
    expect(steps, isNot(contains('bundle exec pod repo update')));
    expect(File('ios_build_jenkins.sh').readAsStringSync(),
        contains('bash scripts/install_ci_ios_pods.sh --system-pod'));
    expect(File('fastlane/Fastfile').readAsStringSync(),
        isNot(contains('install_ci_ios_pods.sh')));
  });
}

class _Scenario {
  const _Scenario(this.name, this.firstStatus, this.diagnostic,
      this.updateStatus, this.retryStatus, this.expectedStatus, this.update);

  final String name;
  final int firstStatus;
  final String diagnostic;
  final int updateStatus;
  final int retryStatus;
  final int expectedStatus;
  final bool update;
}
