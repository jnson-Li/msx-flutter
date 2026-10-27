import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

void main() {
  tearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(true));

  // 不初始化 MMKV：运行态更新若误走持久化 setter，测试会因访问未初始化存储失败。
  // 覆盖内部包／Store 禁用后再次启动 Debug，以及显式开启时不覆盖关闭偏好。
  group('DevTool runtime state does not write preferences', () {
    for (final cached in <bool?>[null, true, false]) {
      test('disabled package preserves cached preference $cached', () {
        MSXDevToolConfig.setDevOpenForCurrentRun(false);
        expect(MSXDevToolConfig.devOpen, isFalse);

        MSXDevToolConfig.setDevOpenForCurrentRun(resolveDevOpenConfig(
          enableDevToolFromDefine: false,
          cachedDevOpen: cached,
        ));
        expect(MSXDevToolConfig.devOpen, cached ?? true);
      });
    }

    test('explicit Debug enable leaves saved close preference effective later',
        () {
      MSXDevToolConfig.setDevOpenForCurrentRun(resolveDevOpenConfig(
        enableDevToolFromDefine: true,
        cachedDevOpen: false,
      ));
      expect(MSXDevToolConfig.devOpen, isTrue);

      MSXDevToolConfig.setDevOpenForCurrentRun(resolveDevOpenConfig(
        enableDevToolFromDefine: false,
        cachedDevOpen: false,
      ));
      expect(MSXDevToolConfig.devOpen, isFalse);
    });
  });

  test('startup uses runtime state while user close still saves preference',
      () {
    final mainSource = File('lib/main.dart').readAsStringSync();
    final config =
        File('lib/msx_dev_tool/msx_dev_tool_config.dart').readAsStringSync();
    final preferences =
        File('lib/msx_dev_tool/msx_dev_tool_sp.dart').readAsStringSync();
    expect(mainSource, contains('&& !kIsStorePackage'));
    expect(mainSource, contains('setDevOpenForCurrentRun(false)'));
    expect(mainSource, isNot(contains('MSXDevToolConfig.devOpen = false')));
    expect(
        preferences, contains('setDevOpenForCurrentRun(resolveDevOpenConfig('));
    expect(config, contains('saveDevOpenConfig();'));
  });

  test('VS Code Debug launches explicitly enable DevTool for old cached false',
      () {
    final source = File('.vscode/launch.json')
        .readAsStringSync()
        .replaceAll(RegExp(r'^\s*//.*$', multiLine: true), '');
    final configurations =
        (jsonDecode(source) as Map)['configurations'] as List;
    final debug =
        configurations.where((item) => item['flutterMode'] == 'debug');
    expect(debug.length, 3);
    for (final item in debug) {
      expect(item['toolArgs'], contains('--dart-define=ENABLE_DEVTOOL=true'),
          reason: item['name'] as String);
    }
  });
}
