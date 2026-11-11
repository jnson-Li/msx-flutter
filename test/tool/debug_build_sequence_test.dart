import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;
  late File archiveKeyFile;
  const keyName = 'USER_BEHAVIOR_LOG_AES_KEY';

  setUp(() async {
    root = await Directory.systemTemp.createTemp('msx-debug-sequence-');
    archiveKeyFile = File('${root.path}/.config/msx-fastlane/$keyName.txt');
    await Directory('${root.path}/scripts').create();
    await File('scripts/prepare_flutter_debug_build_sequence.rb')
        .copy('${root.path}/scripts/prepare_flutter_debug_build_sequence.rb');
    await File('scripts/next_local_build_sequence.rb')
        .copy('${root.path}/scripts/next_local_build_sequence.rb');
  });
  tearDown(() => root.delete(recursive: true));

  Future<ProcessResult> prepare(String platform) => Process.run('ruby', [
        '${root.path}/scripts/prepare_flutter_debug_build_sequence.rb',
        platform,
      ], environment: {'HOME': root.path});

  File definesFile() =>
      File('${root.path}/.dart_tool/msx_local_build_sequence.json');

  Future<Map<String, dynamic>> defines() async =>
      jsonDecode(await definesFile().readAsString()) as Map<String, dynamic>;

  Future<String> identity() async =>
      (await defines())['MSX_LOCAL_BUILD_SEQUENCE'] as String;

  test('iOS and Android inject the local archive key into private defines',
      () async {
    final fixtureKey = List.filled(32, 'aB').join();
    await archiveKeyFile.create(recursive: true);
    await archiveKeyFile.writeAsString('$fixtureKey\n');
    for (final platform in ['ios', 'android']) {
      final result = await prepare(platform);
      expect(result.exitCode, 0);
      expect(result.stdout, isNot(contains(fixtureKey)));
      expect(result.stderr, isNot(contains(fixtureKey)));
      expect((await defines())[keyName], fixtureKey);
      if (!Platform.isWindows) {
        expect((await definesFile().stat()).mode & 0x1ff, 0x180);
      }
    }
  });

  for (final missing in [true, false]) {
    test('archive key missing=$missing removes stale defines without failing',
        () async {
      await archiveKeyFile.create(recursive: true);
      await archiveKeyFile.writeAsString('a' * 64);
      expect((await prepare('ios')).exitCode, 0);
      expect((await defines()).containsKey(keyName), isTrue);
      if (missing) {
        await archiveKeyFile.delete();
      } else {
        await archiveKeyFile.writeAsString('invalid-test-key');
      }
      final result = await prepare('android');
      expect(result.exitCode, 0);
      expect(result.stderr, contains('设置页隐藏诊断日志入口'));
      expect(result.stderr, isNot(contains('invalid-test-key')));
      expect((await defines()).containsKey(keyName), isFalse);
    });
  }

  test('atomic replacement failure stops launch and reports no secret values',
      () async {
    // 用同名目录确定性触发 rename 失败，不依赖当前用户的权限或系统差异。
    await Directory(definesFile().path).create(recursive: true);
    await archiveKeyFile.create(recursive: true);
    final fixtureKey = 'b' * 64;
    await archiveKeyFile.writeAsString(fixtureKey);
    final result = await prepare('ios');
    expect(result.exitCode, isNot(0));
    expect(result.stderr, contains('无法更新启动参数'));
    expect(result.stderr, contains('已停止启动'));
    expect(result.stderr, isNot(contains(fixtureKey)));
    expect(await Directory(definesFile().path).exists(), isTrue);
    expect(
      (await definesFile().parent.list().toList())
          .where((entry) => entry.path.contains('msx-debug-defines-')),
      isEmpty,
    );
  });

  // 在隔离目录运行真实 Ruby 脚本，验证双端启动标识更新而打包计数保持不变。
  // Debug 计数独立保存在 .dart_tool，覆盖无计数、非法输入及并发。
  test(
      'each iOS and Android launch changes identity without changing package counter',
      () async {
    final packageCounter = File('${root.path}/.msx_local_build_sequence');
    await packageCounter.writeAsString('12000\n');
    expect((await prepare('ios')).exitCode, 0);
    expect(await identity(), '10001');
    expect((await prepare('android')).exitCode, 0);
    expect(await identity(), '10002');
    expect(await packageCounter.readAsString(), '12000\n');
  });

  test('fresh checkout creates only an ignored Debug counter', () async {
    expect((await prepare('ios')).exitCode, 0);
    expect(await identity(), '10001');
    expect(
        await File('${root.path}/.msx_local_build_sequence').exists(), isFalse);
    expect(await File('${root.path}/.dart_tool/msx_debug_build_sequence').readAsString(),
        '10001\n');
  });

  test('invalid platform does not create counters or output', () async {
    expect((await prepare('invalid')).exitCode, isNot(0));
    expect(
        await File('${root.path}/.dart_tool/msx_debug_build_sequence').exists(), isFalse);
    expect(await Directory('${root.path}/.dart_tool').exists(), isFalse);
  });

  test('invalid existing Debug counter fails without replacing it', () async {
    final counter = File('${root.path}/.dart_tool/msx_debug_build_sequence');
    await counter.parent.create(recursive: true);
    for (final invalid in ['broken', '9999']) {
      await counter.writeAsString(invalid);
      expect((await prepare('ios')).exitCode, isNot(0));
      expect(await counter.readAsString(), invalid);
      expect(await File('${root.path}/.dart_tool/msx_local_build_sequence.json').exists(), isFalse);
    }
  });

  test('concurrent launches serialize increments and leave newest identity',
      () async {
    final results = await Future.wait(
        List.generate(6, (index) => prepare(index.isEven ? 'ios' : 'android')));
    for (final result in results) {
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }
    expect(await identity(), '10006');
    expect(await File('${root.path}/.dart_tool/msx_debug_build_sequence').readAsString(),
        '10006\n');
    expect(
        await File('${root.path}/.msx_local_build_sequence').exists(), isFalse);
  });
}
