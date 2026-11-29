import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_config.dart';
import 'package:msx/msx_dev_tool/msx_dev_tool_host.dart';

void main() {
  test('startup keeps store and build gates before mounting tools', () {
    final source = File('lib/main.dart').readAsStringSync();
    expect(source, contains('&& !kIsStorePackage'));
    expect(source, contains('setDevOpenForCurrentRun(false)'));
    expect(source, contains('if (MSXDevToolConfig.isEnabled)'));
    expect(source, contains('runApp(const MSXDevToolHost('));
  });

  testWidgets('调试面板的 WebView 区域开关默认关闭，可开启及关闭', (tester) async {
    Lokalise.initMock();
    final setting = MSXDevToolConfig.showWebViewAreaListenable;
    expect(setting.value, isFalse);
    addTearDown(() => MSXDevToolConfig.setShowWebViewArea(false));
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: MSXDevToolDebugSwitches()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Debug switches'));
    await tester.pumpAndSettle();
    final switchTile = find.widgetWithText(SwitchListTile, 'Show WebView area');
    expect(tester.widget<SwitchListTile>(switchTile).value, isFalse);
    await tester.tap(switchTile);
    await tester.pumpAndSettle();
    expect(setting.value, isTrue);
    expect(tester.widget<SwitchListTile>(switchTile).value, isTrue);
    await tester.tap(switchTile);
    await tester.pumpAndSettle();
    expect(setting.value, isFalse);
  });

  test('关闭调试工具时清除 WebView 区域标注', () {
    addTearDown(() => MSXDevToolConfig.setDevOpenForCurrentRun(true));
    MSXDevToolConfig.setShowWebViewArea(true);
    expect(MSXDevToolConfig.showWebViewAreaListenable.value, isTrue);
    MSXDevToolConfig.setDevOpenForCurrentRun(false);
    expect(MSXDevToolConfig.showWebViewAreaListenable.value, isFalse);
    MSXDevToolConfig.setShowWebViewArea(true);
    expect(MSXDevToolConfig.showWebViewAreaListenable.value, isFalse);
  });

  testWidgets('明文 JSON 开关默认关闭，关闭调试工具时复位', (tester) async {
    Lokalise.initMock();
    addTearDown(() {
      MSXDevToolConfig.setInspectUncompressedJson(false);
      MSXDevToolConfig.setDevOpenForCurrentRun(true);
    });
    expect(MSXDevToolConfig.inspectUncompressedJson, isFalse);
    await tester.pumpWidget(const MaterialApp(
      locale: Locale('en'),
      localizationsDelegates: Lt.localizationsDelegates,
      supportedLocales: Lt.supportedLocales,
      home: Scaffold(body: MSXDevToolDebugSwitches()),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Debug switches'));
    await tester.pumpAndSettle();
    final tile = find.widgetWithText(
        SwitchListTile, 'Show uncompressed JSON in network inspector');
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(MSXDevToolConfig.inspectUncompressedJson, isTrue);
    expect(tester.widget<SwitchListTile>(tile).value, isTrue);
    await tester.tap(tile);
    await tester.pumpAndSettle();
    expect(MSXDevToolConfig.inspectUncompressedJson, isFalse);
    await tester.tap(tile);
    MSXDevToolConfig.setDevOpenForCurrentRun(false);
    MSXDevToolConfig.setInspectUncompressedJson(true);
    expect(MSXDevToolConfig.inspectUncompressedJson, isFalse);
    MSXDevToolConfig.setDevOpenForCurrentRun(true);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(tile).value, isFalse);
  });
}
