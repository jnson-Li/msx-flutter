import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final script = File('tool/ci_test_cache.py').absolute.path;
  late Directory root;

  Future<void> write(String name, String value) async {
    final file = File('${root.path}/$name');
    await file.parent.create(recursive: true);
    await file.writeAsString(value);
  }

  Future<ProcessResult> cache(String action, {String branch = 'branch-a'}) =>
      Process.run('python3', [
        script,
        action,
        '--root',
        root.path
      ], environment: {
        'CI_COMMIT_REF_SLUG': branch,
        'CI_COMMIT_REF_NAME': branch,
      });

  // 临时工作区验证真实的缓存归档、恢复和失效；不修改本机 SDK 或真实编译缓存。
  setUp(() async {
    root = await Directory.systemTemp.createTemp('ci-test-kernel-');
    await write(
        '.fvm/flutter_sdk/bin/cache/flutter.version.json',
        jsonEncode(
            {'frameworkVersion': '3.38.10', 'engineRevision': 'fixture'}));
    await write('.dart_tool/package_config.json',
        jsonEncode({'configVersion': 2, 'packages': [], 'generated': 'first'}));
    await write('pubspec.lock', 'fixture-lock');
    await write('.fvmrc', '{"flutter":"3.38.10"}');
    await write('lib/value.dart', 'int value() => 1;');
    await write('test/value_test.dart', 'void main() {}');
    await write(
        'build/test_cache/build/fixture.cache.dill.track.dill', 'kernel');
    await write('build/app/keep.apk', 'application');
    await write('.dart_tool/keep', 'configuration');
    await write('coverage/lcov.raw.info', 'old report');
    // CI 先记录编译输入，再执行测试生成内核，最后保存归档。
    expect((await cache('restore')).exitCode, 0);
    await write(
        'build/test_cache/build/fixture.cache.dill.track.dill', 'kernel');
  });
  tearDown(() => root.delete(recursive: true));

  test('冷编译只清除测试内核，不清理打包、配置或覆盖率目录', () async {
    final result = await cache('restore');
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('冷编译'));
    expect(Directory('${root.path}/build/test_cache').existsSync(), isFalse);
    expect(File('${root.path}/build/app/keep.apk').readAsStringSync(),
        'application');
    expect(File('${root.path}/.dart_tool/keep').readAsStringSync(),
        'configuration');
    expect(File('${root.path}/coverage/lcov.raw.info').readAsStringSync(),
        'old report');
  });

  test('只归档内核，输入相同命中，不携带旧报告及其他构建产物', () async {
    expect((await cache('save')).exitCode, 0);
    final files = Directory('${root.path}/.ci-test-cache')
        .listSync(recursive: true)
        .whereType<File>()
        .toList();
    expect(files, hasLength(2));
    expect(files.any((file) => file.path.endsWith('.apk')), isFalse);
    await write('build/test_cache/build/leftover.dill', 'unmanaged');
    final result = await cache('restore');
    expect(result.exitCode, 0);
    expect(result.stdout, contains('命中'));
    expect(
        File('${root.path}/build/test_cache/build/fixture.cache.dill.track.dill')
            .readAsStringSync(),
        'kernel');
    expect(
        File('${root.path}/build/test_cache/build/leftover.dill').existsSync(),
        isFalse);
  });

  for (final change in [
    'none',
    'source',
    'sdk',
    'dependency',
    'config',
    'kernel'
  ]) {
    test('跨分支恢复仍校验编译输入和内核完整性：$change', () async {
      expect((await cache('save', branch: 'branch-a')).exitCode, 0);
      // 在相同工作目录模拟检出另一分支；Git 元数据不应影响编译指纹。
      await write('.git/HEAD', 'ref: refs/heads/branch-b\n');
      if (change == 'source') {
        await write('lib/value.dart', 'int value() => 2;');
      } else if (change == 'sdk') {
        await write(
            '.fvm/flutter_sdk/bin/cache/flutter.version.json',
            jsonEncode(
                {'frameworkVersion': '3.38.10', 'engineRevision': 'new'}));
      } else if (change == 'dependency') {
        await write(
            '.dart_tool/package_config.json',
            jsonEncode({
              'configVersion': 2,
              'packages': [
                {'name': 'local', 'rootUri': '../local/', 'packageUri': 'lib/'}
              ],
            }));
      } else if (change == 'config') {
        await write('.gitlab-ci.yml', 'flutter-test: changed-compile-command');
      } else if (change == 'kernel') {
        await write(
            '.ci-test-cache/kernels/build/fixture.cache.dill.track.dill',
            'corrupted');
      }

      final result = await cache('restore', branch: 'branch-b');
      expect(result.exitCode, 0, reason: '${result.stderr}');
      final kernel = File(
          '${root.path}/build/test_cache/build/fixture.cache.dill.track.dill');
      if (change == 'none') {
        expect(result.stdout, contains('命中：恢复 1 个测试内核'));
        expect(kernel.readAsStringSync(), 'kernel');
      } else {
        expect(result.stdout.toString(),
            anyOf(contains('冷编译'), contains('缓存不可用')));
        expect(kernel.existsSync(), isFalse);
      }
      expect(File('${root.path}/build/app/keep.apk').readAsStringSync(),
          'application');
      expect(File('${root.path}/coverage/lcov.raw.info').readAsStringSync(),
          'old report');
    });
  }

  test('跨分支且工作目录变化时，即使 SDK 路径相同也不复用内核', () async {
    expect((await cache('save', branch: 'branch-a')).exitCode, 0);
    final other = await Directory.systemTemp.createTemp('ci-other-workspace-');
    addTearDown(() => other.delete(recursive: true));
    // 复制同一份输入和归档，并链接到原 SDK，仅改变工作目录验证绝对路径隔离。
    await for (final entity in root.list(recursive: true, followLinks: false)) {
      if (entity is! File) continue;
      final relative = entity.path.substring(root.path.length + 1);
      if (relative.startsWith('.fvm/')) continue;
      final target = File('${other.path}/$relative');
      await target.parent.create(recursive: true);
      await entity.copy(target.path);
    }
    await Directory('${other.path}/.fvm').create();
    await Link('${other.path}/.fvm/flutter_sdk')
        .create('${root.path}/.fvm/flutter_sdk');
    final result = await Process.run('python3', [
      script,
      'restore',
      '--root',
      other.path
    ], environment: {
      'CI_COMMIT_REF_SLUG': 'branch-b',
      'CI_COMMIT_REF_NAME': 'branch-b',
    });
    expect(result.exitCode, 0, reason: '${result.stderr}');
    expect(result.stdout, contains('冷编译：SDK、依赖、源码或工作目录已变化'));
    expect(Directory('${other.path}/build/test_cache').existsSync(), isFalse);
    expect(File('${other.path}/build/app/keep.apk').readAsStringSync(),
        'application');
  });

  for (final file in [
    'lib/value.dart',
    'test/value_test.dart',
    'pubspec.lock',
    '.fvmrc',
    '.fvm/flutter_sdk/bin/cache/flutter.version.json',
  ]) {
    test('编译输入变化失效：$file', () async {
      expect((await cache('save')).exitCode, 0);
      await write(file, 'changed');
      final result = await cache('restore');
      expect(result.exitCode, 0);
      expect(
          result.stdout.toString(), anyOf(contains('冷编译'), contains('缓存不可用')));
      expect(Directory('${root.path}/build/test_cache').existsSync(), isFalse);
    });
  }

  test('重新生成 package_config 的时间戳不影响命中', () async {
    await cache('save');
    await write(
        '.dart_tool/package_config.json',
        jsonEncode(
            {'configVersion': 2, 'packages': [], 'generated': 'second'}));
    expect((await cache('restore')).stdout, contains('命中'));
  });

  test('依赖路径变化失效', () async {
    await cache('save');
    await write(
        '.dart_tool/package_config.json',
        jsonEncode({
          'configVersion': 2,
          'packages': [
            {'name': 'local', 'rootUri': '../local/', 'packageUri': 'lib/'}
          ],
        }));
    expect((await cache('restore')).stdout, contains('冷编译'));
  });

  test('工作区外 path package 的源码变化失效', () async {
    final external = await Directory.systemTemp.createTemp('ci-local-package-');
    addTearDown(() => external.delete(recursive: true));
    await Directory('${external.path}/lib').create();
    final source = File('${external.path}/lib/a.dart')
      ..writeAsStringSync('int a() => 1;');
    await write(
        '.dart_tool/package_config.json',
        jsonEncode({
          'configVersion': 2,
          'packages': [
            {
              'name': 'local',
              'rootUri': external.uri.toString(),
              'packageUri': 'lib/'
            }
          ],
        }));
    await cache('restore');
    await write(
        'build/test_cache/build/fixture.cache.dill.track.dill', 'kernel');
    await cache('save');
    source.writeAsStringSync('int a() => 2;');
    expect((await cache('restore')).stdout, contains('冷编译'));
  });

  test('测试期间源文件变化时不保存不匹配内核', () async {
    await write('lib/value.dart', 'int value() => 2;');
    final result = await cache('save');
    expect(result.exitCode, 0);
    expect(result.stdout, contains('测试期间编译输入变化'));
    expect(Directory('${root.path}/.ci-test-cache').existsSync(), isFalse);
  });

  for (final corruption in ['kernel', 'json', 'path', 'symlink']) {
    test('缓存损坏或路径不安全时退回冷编译：$corruption', () async {
      await cache('save');
      final manifest = File('${root.path}/.ci-test-cache/manifest.json');
      if (corruption == 'kernel') {
        await write(
            '.ci-test-cache/kernels/build/fixture.cache.dill.track.dill',
            'corrupted');
      } else if (corruption == 'json') {
        manifest.writeAsStringSync('broken');
      } else if (corruption == 'path') {
        final content =
            jsonDecode(manifest.readAsStringSync()) as Map<String, dynamic>;
        content['kernels'] = {'../outside.dill': 'invalid'};
        manifest.writeAsStringSync(jsonEncode(content));
      } else {
        final file = File(
            '${root.path}/.ci-test-cache/kernels/build/fixture.cache.dill.track.dill');
        await file.delete();
        await Link(file.path).create('${root.path}/pubspec.lock');
      }
      final result = await cache('restore');
      expect(result.exitCode, 0);
      expect(result.stdout, contains('缓存不可用'));
      expect(Directory('${root.path}/build/test_cache').existsSync(), isFalse);
      expect(File('${root.path}/build/app/keep.apk').readAsStringSync(),
          'application');
    });
  }

  test('拒绝把源码目录作为缓存目录，避免覆盖源文件', () async {
    final result = await Process.run(
        'python3', [script, 'save', '--root', root.path, '--cache-dir', 'lib']);
    expect(result.exitCode, isNot(0));
    expect(File('${root.path}/lib/value.dart').readAsStringSync(),
        'int value() => 1;');
  });
}
