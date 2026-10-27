import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 使用临时本地远端和两个克隆验证真实 Git 同步，不访问团队远端或修改开发工作区。
  final fastfile = File('fastlane/Fastfile').absolute.path;
  const gitEnvironment = {
    'GIT_CONFIG_GLOBAL': '/dev/null',
    'GIT_CONFIG_NOSYSTEM': '1',
    'GIT_TERMINAL_PROMPT': '0',
  };
  const harness = r'''
require 'json'
require 'open3'
def desc(*); end
def lane(*); end
alias private_lane lane
load ARGV[0]
Object.send(:remove_const, :PROJECT_ROOT)
Object.const_set(:PROJECT_ROOT, ARGV[1])
module UI
  def self.message(*); end
  def self.user_error!(message); raise message; end
end
$pulls = 0
def sh(*command)
  $pulls += 1
  output, status = Open3.capture2e(*command)
  raise "pull failed: #{output}" unless status.success?
end
error = nil
begin
  sync_store_source!
rescue => exception
  error = exception.message
end
puts JSON.generate(error: error, pulls: $pulls)
''';

  late Directory fixture;
  late String remote;
  late String seed;
  late String checkout;

  Future<String> git(List<String> arguments) async {
    final result = await Process.run(
      'git',
      [
        '-c',
        'user.name=Store Sync Fixture',
        '-c',
        'user.email=store-sync@example.invalid',
        '-c',
        'commit.gpgsign=false',
        '-c',
        'core.hooksPath=/dev/null',
        ...arguments,
      ],
      environment: gitEnvironment,
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return result.stdout.toString().trim();
  }

  Future<void> commit(String repository, String value) async {
    File('$repository/source.txt').writeAsStringSync(value);
    await git(['-C', repository, 'add', 'source.txt']);
    await git(['-C', repository, 'commit', '-m', value]);
  }

  Future<Map<String, dynamic>> sync(String repository,
      {bool ci = false}) async {
    final result = await Process.run(
      'ruby',
      ['-e', harness, fastfile, repository],
      environment: {
        ...gitEnvironment,
        'CI': ci ? 'true' : '',
        'GITLAB_CI': '',
      },
    );
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout.toString()) as Map<String, dynamic>;
  }

  setUp(() async {
    fixture = Directory.systemTemp.createTempSync('store-source-sync-');
    remote = '${fixture.path}/remote.git';
    seed = '${fixture.path}/seed';
    checkout = '${fixture.path}/checkout';
    await git(['init', '--bare', '--initial-branch=dev', remote]);
    await git(['clone', remote, seed]);
    await commit(seed, 'initial');
    await git(['-C', seed, 'push', '--set-upstream', 'origin', 'dev']);
    await git(['clone', '--branch', 'dev', remote, checkout]);
  });

  tearDown(() => fixture.deleteSync(recursive: true));

  test('落后远端时拉取最新提交并快进本地代码', () async {
    await commit(seed, 'remote update');
    await git(['-C', seed, 'push']);
    final result = await sync(checkout);
    expect(result['error'], isNull);
    expect(result['pulls'], 1);
    expect(await git(['-C', checkout, 'rev-parse', 'HEAD']),
        await git(['-C', seed, 'rev-parse', 'HEAD']));
    expect(File('$checkout/source.txt').readAsStringSync(), 'remote update');
  });

  test('已经最新时同步成功且提交不变', () async {
    final head = await git(['-C', checkout, 'rev-parse', 'HEAD']);
    expect((await sync(checkout))['error'], isNull);
    expect(await git(['-C', checkout, 'rev-parse', 'HEAD']), head);
  });

  test('工作区有修改时在拉取前停止且保留修改', () async {
    File('$checkout/source.txt').writeAsStringSync('local changes');
    final result = await sync(checkout);
    expect(result['error'], contains('请先提交或清理工作区改动'));
    expect(result['pulls'], 0);
    expect(File('$checkout/source.txt').readAsStringSync(), 'local changes');
  });

  test('有未跟踪文件时也在拉取前停止', () async {
    File('$checkout/local.txt').writeAsStringSync('local changes');
    await commit(seed, 'remote update');
    await git(['-C', seed, 'push']);
    final result = await sync(checkout);
    expect(result['error'], contains('请先提交或清理工作区改动'));
    expect(result['pulls'], 0);
    expect(File('$checkout/source.txt').readAsStringSync(), 'initial');
    expect(File('$checkout/local.txt').readAsStringSync(), 'local changes');
  });

  test('未配置 upstream 时说明原因并停止', () async {
    await git(['-C', checkout, 'branch', '--unset-upstream']);
    final result = await sync(checkout);
    expect(result['error'], contains('未配置 Git upstream'));
    expect(result['pulls'], 0);
  });

  test('detached HEAD 时停止同步', () async {
    await git(['-C', checkout, 'checkout', '--detach', 'HEAD']);
    final result = await sync(checkout);
    expect(result['error'], contains('detached HEAD'));
    expect(result['pulls'], 0);
  });

  test('远端存在新提交但本地有改动时不发起拉取', () async {
    File('$checkout/source.txt').writeAsStringSync('local changes');
    await commit(seed, 'remote update');
    await git(['-C', seed, 'push']);
    final head = await git(['-C', checkout, 'rev-parse', 'HEAD']);
    final result = await sync(checkout);
    expect(result['error'], contains('请先提交或清理工作区改动'));
    expect(result['pulls'], 0);
    expect(await git(['-C', checkout, 'rev-parse', 'HEAD']), head);
    expect(File('$checkout/source.txt').readAsStringSync(), 'local changes');
  });

  test('Git 状态命令失败时返回检查错误', () async {
    final result = await sync(fixture.path);
    expect(result['error'], contains('无法检查 Git 工作区'));
    expect(result['pulls'], 0);
  });

  test('本地远端分叉时拒绝自动合并并保留本地提交', () async {
    await commit(seed, 'remote update');
    await git(['-C', seed, 'push']);
    await commit(checkout, 'local update');
    final head = await git(['-C', checkout, 'rev-parse', 'HEAD']);
    final result = await sync(checkout);
    expect(result['error'], contains('pull failed'));
    expect(await git(['-C', checkout, 'rev-parse', 'HEAD']), head);
    expect(await git(['-C', checkout, 'status', '--porcelain']), isEmpty);
  });

  test('远端无法访问时停止同步', () async {
    await git([
      '-C',
      checkout,
      'remote',
      'set-url',
      'origin',
      '${fixture.path}/missing.git',
    ]);
    expect((await sync(checkout))['error'], contains('pull failed'));
  });

  test('CI 使用固定检出提交并跳过 Git 同步', () async {
    final result = await sync(fixture.path, ci: true);
    expect(result['error'], isNull);
    expect(result['pulls'], 0);
  });
}
