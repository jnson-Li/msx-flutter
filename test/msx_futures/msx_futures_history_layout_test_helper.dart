import 'dart:ffi' show Pointer, Void;

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_futures/msx_core/msx_futures_provider.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_price_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_ticker_model.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

final futuresHistoryTestSymbol = MSXFuturesSymbolModel.fromMap({
  'symbol': 'btc_usdt',
  'baseCoin': 'BTC',
  'quoteCoin': 'USDT',
  'underlyingType': 'U_BASED',
  'contractType': 'PERPETUAL',
  'contractSize': '0.001',
  'minQty': '1',
  'quoteCoinDisplayPrecision': 2,
  'baseCoinDisplayPrecision': 4,
  'pricePrecision': 2,
});

Future<ProviderContainer> mountFuturesHistoryWidget(
  WidgetTester tester,
  Widget child, {
  Size physicalSize = const Size(390, 844),
}) async {
  tester.view.physicalSize = physicalSize;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final container = ProviderContainer();
  addTearDown(container.dispose);
  container.read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier)
    ..updateAllSymbolList([futuresHistoryTestSymbol])
    ..updateSymbol(futuresHistoryTestSymbol)
    ..updateTicker(MSXFuturesTickertModel.fromMap({
      's': futuresHistoryTestSymbol.symbol,
      'c': '50000',
    }))
    ..updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': futuresHistoryTestSymbol.symbol,
      'p': '50000',
    }));

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
        theme: MSXAppThemeData.light(),
        child: MaterialApp(
          theme: MSXJCThemeData.light,
          navigatorObservers: [defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Consumer(
            builder: (context, ref, _) {
              kGlobalRef = ref;
              return child;
            },
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Finder findHistoryTab(String title, [int? count]) {
  return find.byWidgetPredicate((widget) {
    if (widget is! Tab) return false;
    final tabFinder = find.byWidget(widget);
    final hasTitle = find
        .descendant(of: tabFinder, matching: find.text(title))
        .evaluate()
        .isNotEmpty;
    if (!hasTitle) return false;
    if (count == null) {
      return find
          .descendant(of: tabFinder, matching: find.textContaining('('))
          .evaluate()
          .isEmpty;
    }
    return find
        .descendant(of: tabFinder, matching: find.text('($count)'))
        .evaluate()
        .isNotEmpty;
  });
}

class HistoryLayoutTestMmkv extends MMKVPluginPlatform {
  final values = <String, int>{};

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
  int Function(Pointer<Void>, Pointer<Utf8>, int) encodeInt64Func() =>
      (_, key, value) {
        values[key.toDartString()] = value;
        return 1;
      };

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, int) decodeInt64Func() =>
      (_, key, fallback) => values[key.toDartString()] ?? fallback;
}
