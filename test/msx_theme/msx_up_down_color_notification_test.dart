import 'dart:ffi' hide Size;
import 'dart:typed_data';

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_biz/msx_settings/msx_colors_settings/msx_up_down_colors_settings.dart';
import 'package:msx/msx_common/msx_constants/msx_str_constants.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_book_stack.dart';
import 'package:msx/msx_k_line/msx_depth_page.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_depth_precision_controller.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_trade_right_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_Colors.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:msx/msx_widgets/msx_order_book_ratio.dart';

void main() {
  testWidgets('初始化时将已保存的涨跌色偏好应用到明暗两套配色', (tester) async {
    final light = MSXColors.light();
    final dark = MSXColors.dark();
    addTearDown(() {
      light.changeUpDownColors(true);
      dark.changeUpDownColors(true);
    });
    await tester.pumpWidget(MSXAppTheme(
      theme: MSXAppThemeData.dark(),
      initialGreenUpRedDown: false,
      child: Builder(builder: (context) {
        expect(MSXAppTheme.greenUpRedDownOf(context), isFalse);
        return const SizedBox.shrink();
      }),
    ));
    expect(light.positive, light.tradeSell);
    expect(light.negative, light.tradeBuy);
    expect(dark.positive, dark.tradeSell);
    expect(dark.negative, dark.tradeBuy);
  });

  testWidgets('切换涨跌色后已挂载的现货、合约和独立深度页立即换色', (tester) async {
    await Lokalise.initMock();
    final oldStorage = MMKVPluginPlatform.instance;
    MMKVPluginPlatform.instance = _PreferenceStorage();
    await MSXMMKVUtil.initialize(rootDir: 'up-down-color-test');
    final oldGate = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
    addTearDown(() {
      MMKVPluginPlatform.instance = oldStorage;
      MSXEnvironmentSwitchGate.blocked = oldGate;
      MSXColors.light().changeUpDownColors(true);
      MSXColors.dark().changeUpDownColors(true);
    });
    tester.view.physicalSize = const Size(1100, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final precision = MSXDepthPrecisionController();
    final darkMode = ValueNotifier(false);
    addTearDown(precision.dispose);
    addTearDown(darkMode.dispose);

    // 用真实盘口组件和设置路由，固定行情数据以隔离订阅和推送。
    final bookTypes = [
      MSXSpotTradeRightWidget,
      MSXJCFuturesTradeBookStackWidget,
      MSXDepthPage,
    ];
    final router = GoRouter(observers: [
      LifecycleObserver()
    ], routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => Scaffold(
          body: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 260,
                child: MSXSpotTradeRightWidget(
                  height: 520,
                  depthPrecisionList: const [],
                  depthPrecisionController: precision,
                  lastPriceOnclick: (_) {},
                  precisionCallback: (_) {},
                  priceClickCallback: (_) {},
                ),
              ),
              SizedBox(
                width: 260,
                child: MSXJCFuturesTradeBookStackWidget(
                  width: 260,
                  coinType: MSXKlineMarketType.uType,
                  tradeFormHeight: 520,
                  isShowForbid: false,
                  fetchSettleTimeCallBack: () {},
                  isShowValidCoupons: false,
                  orderLayoutType: MSXJCOrderLayoutType.left,
                ),
              ),
              Expanded(
                child: MSXDepthPage(
                  marketType: MSXKlineMarketType.spot,
                  base: 'BTC',
                  quote: 'USDT',
                  datas: [
                    MSXDepthItemWidgetModel(
                      index: 0,
                      bid: MSXDepthItemModel(price: '123.45', amount: '2'),
                      ask: MSXDepthItemModel(price: '123.46', amount: '1'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      GoRoute(
          path: '/colors',
          builder: (_, __) => const MSXUpDownColorSettingsPage()),
    ]);
    addTearDown(router.dispose);
    await tester.pumpWidget(ProviderScope(
      child: ValueListenableBuilder<bool>(
        valueListenable: darkMode,
        builder: (_, isDark, child) => MSXAppTheme(
          theme: isDark ? MSXAppThemeData.dark() : MSXAppThemeData.light(),
          child: child!,
        ),
        child: MaterialApp.router(
          routerConfig: router,
          locale: const Locale('en'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
        ),
      ),
    ));
    await tester.pumpAndSettle();

    List<State> bookStates() =>
        [for (final type in bookTypes) tester.state(find.byType(type))];
    final originalStates = bookStates();

    void expectBookColors(MSXColors colors, {required bool greenUp}) {
      final buy = greenUp ? colors.tradeBuy : colors.tradeSell;
      final sell = greenUp ? colors.tradeSell : colors.tradeBuy;
      for (final type in bookTypes.take(2)) {
        final ratio = tester.widget<MSXOrderBookRatio>(find.descendant(
          of: find.byType(type),
          matching: find.byType(MSXOrderBookRatio),
        ));
        expect(ratio.buyColor, buy);
        expect(ratio.sellColor, sell);
      }
      expect(tester.widget<Text>(find.text('123.45')).style?.color, buy);
      expect(tester.widget<Text>(find.text('123.46')).style?.color, sell);
      expect(bookStates(), orderedEquals(originalStates));
    }

    expectBookColors(MSXColors.light(), greenUp: true);
    final spotContext = tester.element(find.byType(MSXSpotTradeRightWidget));
    MSXAppTheme.updateUpDownColors(spotContext, false);
    await tester.pumpAndSettle();
    expectBookColors(MSXColors.light(), greenUp: false);
    MSXAppTheme.updateUpDownColors(spotContext, true);
    await tester.pumpAndSettle();
    expectBookColors(MSXColors.light(), greenUp: true);
    router.push<void>('/colors');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Red Up/Green Down'));
    await tester.pumpAndSettle();
    expect(
        MSXMMKVUtil.getString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage),
        'false');
    expect(MSXColors.light().positive, MSXColors.light().tradeSell);
    expect(MSXColors.dark().positive, MSXColors.dark().tradeSell);
    expectBookColors(MSXColors.light(), greenUp: false);

    darkMode.value = true;
    await tester.pumpAndSettle();
    expectBookColors(MSXColors.dark(), greenUp: false);
    router.push<void>('/colors');
    await tester.pumpAndSettle();
    await tester.tap(find.text('Green Up/Red Down'));
    await tester.pumpAndSettle();
    expect(MSXColors.light().positive, MSXColors.light().tradeBuy);
    expect(MSXColors.dark().positive, MSXColors.dark().tradeBuy);
    expectBookColors(MSXColors.dark(), greenUp: true);
    expect(
        MSXMMKVUtil.getString(MSXMmkvKeyConstants.MSXUpDownColorSettingsPage),
        'true');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

class _PreferenceStorage extends MMKVPluginPlatform {
  final _values = <String, Uint8List>{};

  @override
  Future<String> initialize(String rootDir,
          {String? groupDir, int logLevel = 1}) async =>
      rootDir;

  @override
  Pointer<Void> Function(int, Pointer<Utf8>) getDefaultMMKVFunc() =>
      (_, __) => Pointer<Void>.fromAddress(1);

  @override
  int Function(Pointer<Void>, Pointer<Utf8>) containsKeyFunc() =>
      (_, key) => _values.containsKey(key.toDartString()) ? 1 : 0;

  @override
  int Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint8>, int)
      encodeBytesFunc() => (_, key, value, length) {
            _values[key.toDartString()] =
                Uint8List.fromList(value.asTypedList(length));
            return 1;
          };

  @override
  Pointer<Uint8> Function(Pointer<Void>, Pointer<Utf8>, Pointer<Uint64>)
      decodeBytesFunc() => (_, key, length) {
            final value = _values[key.toDartString()];
            length.value = value?.length ?? 0;
            if (value == null) return nullptr;
            final buffer = calloc<Uint8>(value.length);
            buffer.asTypedList(value.length).setAll(0, value);
            return buffer;
          };
}
