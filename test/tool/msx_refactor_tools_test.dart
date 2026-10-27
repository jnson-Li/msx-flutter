import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  // 仅加载 Python 工具函数，验证包名边界；不执行源码重构或写回报告。
  test('refactor tool resolves MSX imports and rejects the retired package',
      () async {
    final result = await Process.run('python3', [
      '-c',
      r'''
import json, runpy
tool = runpy.run_path('scripts/refactor_full_flutter.py', run_name='tool_test')
is_internal = tool['is_internal_package_path']
relative_path = tool['package_path_to_lib_rel']
print(json.dumps({
    'current': is_internal('package:msx/msx_untils/msx_logic_gate.dart'),
    'currentPath': relative_path('package:msx/msx_untils/msx_logic_gate.dart'),
    'retainedAlias': is_internal('package:jubit_app/example.dart'),
    'retired': is_internal('package:mxcm/example.dart'),
    'retiredPath': relative_path('package:mxcm/example.dart'),
    'external': is_internal('package:external/example.dart'),
    'relative': is_internal('../example.dart'),
}))
''',
    ]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
    expect(jsonDecode(result.stdout.toString()), {
      'current': true,
      'currentPath': 'msx_untils/msx_logic_gate.dart',
      'retainedAlias': true,
      'retired': false,
      'retiredPath': null,
      'external': false,
      'relative': false,
    });
  });

  // 从真实脚本提取目录发现函数，在临时目录测试，避免触发注入 CLI 修改业务源码。
  test('Swift tool discovers MSX and ignores the retired project directory',
      () async {
    final temporary = await Directory.systemTemp.createTemp('msx-tool-path-');
    addTearDown(() => temporary.delete(recursive: true));
    final source =
        File('scripts/garbage_code_injection.swift').readAsStringSync();
    final start = source.indexOf('func findIOSNativePath()');
    final end = source.indexOf('\n}\n', start);
    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));
    final function = source.substring(start, end + 3);
    final main = File('${temporary.path}/main.swift');
    await main.writeAsString('import Foundation\n$function\n'
        r'''
let root = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath().path
let manager = FileManager.default
precondition(manager.changeCurrentDirectoryPath(root))
let currentRoot = manager.currentDirectoryPath
try manager.createDirectory(atPath: root + "/ios/MXCM", withIntermediateDirectories: true)
precondition(findIOSNativePath() == nil)
try manager.createDirectory(atPath: root + "/ios/Omin", withIntermediateDirectories: true)
precondition(findIOSNativePath() == currentRoot + "/ios/Omin")
try manager.createDirectory(atPath: root + "/ios/MSX", withIntermediateDirectories: true)
precondition(findIOSNativePath() == currentRoot + "/ios/MSX")
''');
    final executable = '${temporary.path}/finder';
    final compilation = await Process.run('xcrun', [
      'swiftc',
      '-module-cache-path',
      '${temporary.path}/cache',
      main.path,
      '-o',
      executable,
    ]);
    expect(compilation.exitCode, 0, reason: compilation.stderr.toString());
    final fixture = await Directory('${temporary.path}/fixture').create();
    final result = await Process.run(executable, [fixture.path]);
    expect(result.exitCode, 0, reason: result.stderr.toString());
  }, skip: Platform.isMacOS ? false : 'Requires the macOS Swift toolchain');
}
