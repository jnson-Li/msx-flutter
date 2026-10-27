import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory root;

  setUp(() async {
    root = await Directory.systemTemp.createTemp('msx-debug-sequence-');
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
      ]);

  Future<String> identity() async => (jsonDecode(
      await File('${root.path}/.dart_tool/msx_local_build_sequence.json')
          .readAsString()) as Map)['MSX_LOCAL_BUILD_SEQUENCE'] as String;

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
