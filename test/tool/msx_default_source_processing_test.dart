import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('缺少辅助类路径的默认配置不会改写源码或缓存', () async {
    final project = Directory.current.path;
    final dart =
        File('.fvm/flutter_sdk/bin/cache/dart-sdk/bin/dart').absolute.path;
    final directory = await Directory.systemTemp.createTemp('msx-source-tool-');
    addTearDown(() => directory.delete(recursive: true));

    final configDirectory = Directory('${directory.path}/scripts');
    await configDirectory.create();
    await File('$project/scripts/garbage_code_config_flutter.json')
        .copy('${configDirectory.path}/garbage_code_config_flutter.json');
    final source = File('${directory.path}/lib/example.dart');
    await source.create(recursive: true);
    const contents = "void record() {\n  print('original');\n}\n";
    await source.writeAsString(contents);

    final result = await Process.run(
      dart,
      ['$project/scripts/garbage_code_injection_flutter.dart', 'lib'],
      workingDirectory: directory.path,
    );

    expect(result.exitCode, 0, reason: result.stderr.toString());
    expect(result.stdout, contains('未配置辅助类路径，跳过源码处理'));
    expect(await source.readAsString(), contents);
    expect(
        File('${configDirectory.path}/garbagecode.json').existsSync(), isFalse);
  });
}
