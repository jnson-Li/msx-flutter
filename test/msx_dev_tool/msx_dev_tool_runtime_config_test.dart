import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_sp.dart';

void main() {
  tearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(true));

  // 不初始化 MMKV：本次关闭和下次启动恢复均不得访问旧的持久化开关。
  test('close is immediate runtime state and startup restores visibility', () {
    final changes = <bool>[];
    void listener() => changes.add(MSXDevToolConfig.devOpen);
    MSXDevToolConfig.devOpenListenable.addListener(listener);
    addTearDown(() =>
        MSXDevToolConfig.devOpenListenable.removeListener(listener));

    MSXDevToolConfig.devOpen = false;
    expect(MSXDevToolConfig.devOpen, isFalse);
    expect(changes, [false]);
    MSXDevToolConfig.devOpen = false;
    expect(changes, [false]);

    loadDevOpenConfig();
    expect(MSXDevToolConfig.devOpen, isTrue);
    expect(changes, [false, true]);
  });

  test('startup keeps store and build gates before mounting tools', () {
    final source = File('lib/main.dart').readAsStringSync();
    expect(source, contains('&& !kIsStorePackage'));
    expect(source, contains('setDevOpenForCurrentRun(false)'));
    expect(source, contains('MSXLineConfigConsole.shouldEnable('));
    expect(source, contains('runApp(const MSXDevToolHost('));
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
