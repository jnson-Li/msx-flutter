import 'dart:convert';
import 'dart:ffi';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_apis/msx_k_line/msx_kline_settings_local_repository.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_boll_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_rsi_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_kdj_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_ma_ema_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_macd_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_obv_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_sar_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_stochRSI_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_wr_page.dart';
import 'package:msx/msx_kline_configuration/msx_ui/msx_line/msx_select_color_dialog_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

void main() {
  final storage = _IndicatorStorage();
  final originalStorage = MMKVPluginPlatform.instance;
  setUpAll(() async {
    MMKVPluginPlatform.instance = storage;
    await MSXMMKVUtil.initialize(rootDir: 'indicator-settings-test');
    await Lokalise.initMock();
  });
  tearDownAll(() => MMKVPluginPlatform.instance = originalStorage);
  setUp(storage.values.clear);

  Future<_IndicatorPageFixture> openPage(
    WidgetTester tester,
    Widget page,
  ) async {
    final container = ProviderContainer();
    final router = GoRouter(routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: Text('Chart')),
      ),
      GoRoute(path: '/indicator', builder: (_, __) => page),
    ]);
    addTearDown(container.dispose);
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp.router(
          routerConfig: router,
          theme: MSXJCThemeData.light,
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    );
    await tester.pumpAndSettle();
    router.push('/indicator');
    await tester.pumpAndSettle();
    return _IndicatorPageFixture(router, container);
  }

  testWidgets('BOLL saves edited period and defaults an empty bandwidth',
      (tester) async {
    final fixture = await openPage(tester, const MSXBollPage());
    final fields = find.byType(TextField);
    expect(fields, findsNWidgets(2));

    final upperColorRow =
        find.ancestor(of: find.text('UP'), matching: find.byType(Row)).first;
    await tester.tap(
        find.descendant(of: upperColorRow, matching: find.byType(InkWell)));
    await tester.pumpAndSettle();
    final dialog = find.byType(MSXSelectColorDialogWidget);
    final palette = tester.widget<MSXSelectColorDialogWidget>(dialog);
    final colorIndex = palette.listData
        .indexWhere((entry) => entry.color != palette.selectColor);
    final color = palette.listData[colorIndex].color;
    await tester.tap(find
        .descendant(of: dialog, matching: find.byType(InkWell))
        .at(colorIndex));
    await tester.pumpAndSettle();

    await tester.enterText(fields.at(0), '30');
    await tester.enterText(fields.at(1), '');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();

    expect(find.text('Chart'), findsOneWidget);
    final params = fixture.container.read(klineIndicatorParamsProvider);
    expect(params?.boll?.period, 30);
    expect(params?.boll?.bandwidth, 2);
    expect(storage.read('boll')['period'], 30);
    expect(params?.boll?.upColor, color);
    expect(storage.read('boll')['upColor'], color);

    fixture.router.push('/indicator');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, '30');
  });

  testWidgets('RSI resets loaded values without saving until confirmed',
      (tester) async {
    storage.write('rsi', {
      'rsi1Value': 8,
      'rsi2Value': 16,
      'rsi3Value': 32,
      'rsi1Color': 0xFF112233,
      'rsi2Color': 0xFF223344,
      'rsi3Color': 0xFF334455,
    });
    final fixture = await openPage(tester, const MSXRsiPage());
    final fields = find.byType(TextField);
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, '8');
    await tester.tap(find.text('Reset'));
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, '6');
    expect(storage.read('rsi')['rsi1Value'], 8);

    fixture.router.pop();
    await tester.pumpAndSettle();
    fixture.router.push('/indicator');
    await tester.pumpAndSettle();
    expect(tester.widget<TextField>(fields.at(0)).controller?.text, '8');

    await tester.tap(find.text('Reset'));
    await tester.enterText(fields.at(1), '15');
    await tester.tap(find.text('Confirm'));
    await tester.pumpAndSettle();
    expect(find.text('Chart'), findsOneWidget);
    final rsi = fixture.container.read(klineIndicatorParamsProvider)?.rsi;
    expect([rsi?.rsi1Value, rsi?.rsi2Value, rsi?.rsi3Value], [6, 15, 24]);
    expect(storage.read('rsi')['rsi2Value'], 15);
    expect(storage.values.containsKey('boll'), isFalse);
  });
  final otherPages = <String, Widget>{
    'ma': const MSXMaEmaPage(title: 'MA'),
    'ema': const MSXMaEmaPage(title: 'EMA'),
    'sar': const MSXSarPage(),
    'macd': const MSXMacdPage(),
    'kdj': const MSXKdjPage(),
    'wr': const MSXWrPage(),
    'obv': const MSXObvPage(),
    'stochRSI': const MSXStochRSIPage(),
  };

  for (final entry in otherPages.entries) {
    testWidgets('${entry.key} keeps reset, confirmation and its storage key',
        (tester) async {
      await openPage(tester, entry.value);
      expect(find.text('Confirm'), findsOneWidget);
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();
      expect(storage.values, isEmpty);
      await tester.tap(find.text('Confirm'));
      await tester.pumpAndSettle();
      expect(find.text('Chart'), findsOneWidget);
      expect(storage.values.keys, [entry.key]);
    });
  }
}

class _IndicatorPageFixture {
  const _IndicatorPageFixture(this.router, this.container);

  final GoRouter router;
  final ProviderContainer container;
}

class _IndicatorStorage extends MMKVPluginPlatform {
  final values = <String, Uint8List>{};

  void write(String key, Map<String, Object> value) {
    values[key] = Uint8List.fromList(utf8.encode(jsonEncode(value)));
  }

  Map<String, dynamic> read(String key) =>
      jsonDecode(utf8.decode(values[key]!)) as Map<String, dynamic>;

  @override
  Future<String> initialize(
    String rootDir, {
    String? groupDir,
    int logLevel = 1,
  }) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() =>
      (_, key) => values.containsKey(key.toDartString()) ? 1 : 0;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, key, value, length) {
            values[key.toDartString()] =
                Uint8List.fromList(value.asTypedList(length));
            return 1;
          };

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, key, length) {
            final value = values[key.toDartString()];
            length.value = value?.length ?? 0;
            if (value == null) return nullptr;
            final buffer = calloc<Uint8>(value.length);
            buffer.asTypedList(value.length).setAll(0, value);
            return buffer;
          };
}
