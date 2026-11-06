import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

void main() {
  // GitLab 先解析锁定的 Flutter 插件，再执行按需更新的 Pods 安装脚本。
  test('GitLab iOS jobs inherit the conditional pod installer after pub get', () {
    final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
    final commands = ci['.ios_job']['before_script'] as YamlList;
    final pubGet = commands.indexOf('fvm flutter pub get');
    final install = commands.indexWhere((command) =>
        command.toString().contains('bash scripts/install_ci_ios_pods.sh'));
    expect(pubGet, greaterThanOrEqualTo(0));
    expect(install, greaterThan(pubGet));
    for (final name in ci.keys.whereType<String>().where(
          (name) => name.startsWith('ios_'),
        )) {
      var parent = name;
      final visited = <String>{};
      while (parent != '.ios_job' && visited.add(parent)) {
        final next = ci[parent]['extends'];
        if (next is! String) break;
        parent = next;
      }
      expect(parent, '.ios_job', reason: '$name must inherit the iOS template');
    }
  });

  // Flutter 与 CocoaPods 分别解析依赖：固定 Dart 插件，并检查它要求的原生版本，
  // 防止 CI 在 pub get 后升级插件而仍使用旧 Podfile.lock，造成版本冲突。
  test('Intercom Flutter dependency is pinned to the committed lock version',
      () {
    final manifest = loadYaml(File('pubspec.yaml').readAsStringSync());
    final lock = loadYaml(File('pubspec.lock').readAsStringSync());
    final version = lock['packages']['intercom_flutter']['version'];
    expect(manifest['dependencies']['intercom_flutter'], version);
  });

  test('Resolved Intercom plugin matches both iOS lock constraints', () {
    final configFile = File('.dart_tool/package_config.json').absolute;
    final config = jsonDecode(configFile.readAsStringSync());
    final package = (config['packages'] as List).singleWhere(
      (entry) => entry['name'] == 'intercom_flutter',
    );
    final rootUri = package['rootUri'] as String;
    final root = configFile.uri.resolve(
      rootUri.endsWith('/') ? rootUri : '$rootUri/',
    );
    final swift = File.fromUri(
      root.resolve('ios/intercom_flutter/Package.swift'),
    ).readAsStringSync();
    final requiredVersion =
        RegExp(r'exact:\s*"([^"]+)"').firstMatch(swift)!.group(1);
    final lock = loadYaml(File('ios/Podfile.lock').readAsStringSync());
    final pods = lock['PODS'] as YamlList;
    expect(pods, contains('Intercom ($requiredVersion)'));
    final plugin = pods.whereType<YamlMap>().singleWhere(
          (entry) =>
              entry.keys.single.toString().startsWith('intercom_flutter ('),
        );
    expect(plugin.values.single, contains('Intercom (= $requiredVersion)'));
  });

  // 执行 GitLab 的真实安装命令及共用安装脚本；通过导出的命令替身隔离外部服务。
  // 缓存命中不更新 Specs，缺 Spec 才更新；更新或重试失败必须停止归档准备。
  for (final podExitCode in [0, 31, 32]) {
    test('CI installs pods conditionally and handles exit $podExitCode',
        () async {
      final directory = await Directory.systemTemp.createTemp('intercom-ci-');
      addTearDown(() => directory.delete(recursive: true));
      await Directory('${directory.path}/ios').create();
      await Directory('${directory.path}/scripts').create();
      await File('scripts/install_ci_ios_pods.sh')
          .copy('${directory.path}/scripts/install_ci_ios_pods.sh');
      await File('scripts/run_ci_logged.sh')
          .copy('${directory.path}/scripts/run_ci_logged.sh');
      final ci = loadYaml(File('.gitlab-ci.yml').readAsStringSync()) as YamlMap;
      final commands = ci['.ios_job']['before_script'] as YamlList;
      final installCommand = commands.singleWhere((command) => command
          .toString().contains('bash scripts/install_ci_ios_pods.sh'));
      final result = await Process.run(
        'bash',
        [
          '-c',
          '''
set -euo pipefail
pod() {
  echo "MOCK:pod:\$*"
  if [[ ! "\$PWD" -ef "\$WORKSPACE" ]]; then return 99; fi
  if [[ "\$*" == "repo update" ]]; then
    if [[ "$podExitCode" == "32" ]]; then return 32; fi
    return 0
  fi
  ${podExitCode == 32 ? 'return 31' : 'return $podExitCode'}
}
bundle() {
  [[ "\$1 \$2" == "exec pod" ]] || return 99
  shift 2
  pod "\$@"
}
export -f pod bundle
$installCommand
echo "MOCK:continue"
''',
        ],
        environment: {'WORKSPACE': directory.path},
        workingDirectory: directory.path,
      );
      final calls = result.stdout.toString().split('\n').where(
            (line) => line.startsWith('MOCK:'),
          );
      expect(result.exitCode, podExitCode);
      expect(calls, [
        'MOCK:pod:install --project-directory=ios',
        if (podExitCode != 0) 'MOCK:pod:repo update',
        if (podExitCode == 31) 'MOCK:pod:install --project-directory=ios',
        if (podExitCode == 0) 'MOCK:continue',
      ]);
    });
  }
}
