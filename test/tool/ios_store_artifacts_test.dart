import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 用临时包体和符号执行真实归档器；不运行 Xcode、不使用签名或网络。
  const harness = r'''
require 'json'
require File.join(ARGV[0], 'fastlane/ios_store_artifacts')
root = ARGV[1]
scenario = ARGV[2]
archive = File.join(root, 'build/ios/archive/MSX.xcarchive')
FileUtils.mkdir_p(archive)
File.write(File.join(archive, 'old'), 'stale archive')
error = nil
begin
  number = scenario == 'invalid number' ? '../escape' : '1800000000'
  directory = MSXIOSStoreArtifacts.prepare(root: root, build_number: number)
  stale_removed = !File.exist?(File.join(archive, 'old'))
  second = MSXIOSStoreArtifacts.prepare(root: root, build_number: number)
  independent = directory != second
  paths = {
    'IPA' => File.join(root, 'build/ios/ipa/store.ipa'),
    'Dart arm64 SYMBOLS' => File.join(directory, 'dart/app.ios-arm64.symbols'),
    '原生 dSYM' => File.join(archive, 'dSYMs/MSX.app.dSYM/Contents/Resources/DWARF/MSX'),
    'Flutter dSYM' => File.join(archive, 'dSYMs/App.framework.dSYM/Contents/Resources/DWARF/App'),
    'App' => File.join(archive, 'Products/Applications/MSX.app/MSX'),
    '归档信息' => File.join(archive, 'Info.plist')
  }
  paths.each do |name, path|
    next if scenario == "missing #{name}"
    FileUtils.mkdir_p(File.dirname(path))
    File.write(path, scenario == "empty #{name}" ? '' : "fixture #{name}")
  end
  # 成功构建必须记录真实源码版本；无 Git 记录时禁止写成功标记。
  unless scenario == 'no revision'
    raise 'fixture git init failed' unless system('git', '-C', root, 'init', '-q')
    raise 'fixture git commit failed' unless system('git', '-C', root, '-c', 'user.name=Fixture',
      '-c', 'user.email=fixture@example.invalid', 'commit', '-q', '--allow-empty', '-m', 'fixture')
  end
  ipa = MSXIOSStoreArtifacts.finish(root: root, directory: directory,
    ipa: paths['IPA'], build_number: number, version_name: '1.10.2', signing_mode: 'distribution')
  info = JSON.parse(File.read(File.join(directory, 'build-info.json')))
  # 上次 Flutter 输出清理后，独立归档仍应有完整的符号和包体。
  FileUtils.rm_rf(File.join(root, 'build'))
  retained = [ipa, File.join(directory, info.fetch('dart_symbols'), 'app.ios-arm64.symbols'),
    File.join(directory, info.fetch('archive'), 'dSYMs/App.framework.dSYM/Contents/Resources/DWARF/App'),
    File.join(directory, info.fetch('archive'), 'dSYMs/MSX.app.dSYM/Contents/Resources/DWARF/MSX')]
rescue => e
  error = e.message
end
puts JSON.generate(error: error, stale_removed: stale_removed, independent: independent,
  info: info, retained: retained&.map { |path| File.file?(path) },
  ipa: ipa && File.read(ipa),
  completed: directory && File.exist?(File.join(directory, 'build-info.json')))
''';

  Future<Map<String, dynamic>> run(String scenario) async {
    final directory = Directory.systemTemp.createTempSync('ios store symbols ');
    addTearDown(() => directory.deleteSync(recursive: true));
    final result = await Process.run('ruby', [
      '-e',
      harness,
      Directory.current.path,
      directory.path,
      scenario,
    ]);
    expect(result.exitCode, 0, reason: '${result.stderr}');
    return jsonDecode(result.stdout as String) as Map<String, dynamic>;
  }

  test('同一构建号重复打包也隔离归档，清理 build 后符号仍可追溯', () async {
    final data = await run('success');
    expect(data['error'], isNull);
    expect(data['stale_removed'], isTrue);
    expect(data['independent'], isTrue);
    expect(data['completed'], isTrue);
    expect(data['retained'], everyElement(isTrue));
    expect(data['ipa'], 'fixture IPA');
    final info = data['info'] as Map;
    expect(info['build_number'], '1800000000');
    expect(info['version_name'], '1.10.2');
    expect(info['signing_mode'], 'distribution');
    expect(info['dart_obfuscation'], isTrue);
    expect(info['source_revision'], matches(RegExp(r'^[0-9a-f]{40}$')));
    expect(info['ipa_sha256'],
        '81e79387f298b71f424202fd002bb41f6214e81e37424e64c538273382e74c39');
  });

  for (final component in [
    'IPA',
    'Dart arm64 SYMBOLS',
    '原生 dSYM',
    'Flutter dSYM',
    'App',
    '归档信息'
  ]) {
    for (final state in ['missing', 'empty']) {
      test('$state $component 不生成成功交付标记', () async {
        final data = await run('$state $component');
        expect(data['error'], contains(component));
        expect(data['completed'], isFalse);
      });
    }
  }

  test('没有源码提交时拒绝归档', () async {
    final data = await run('no revision');
    expect(data['error'], contains('无法记录'));
    expect(data['completed'], isFalse);
  });

  test('非法构建号不能逃逸到产物目录外', () async {
    final data = await run('invalid number');
    expect(data['error'], contains('构建号无效'));
    expect(data['completed'], isNull);
  });
}
