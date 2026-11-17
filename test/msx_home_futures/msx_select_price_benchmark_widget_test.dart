import 'package:go_router/go_router.dart';
import 'dart:ffi' show Pointer, Void;

// ignore: depend_on_referenced_packages
import 'package:ffi/ffi.dart';
// ignore: depend_on_referenced_packages
import 'package:mmkv_platform_interface/mmkv_platform_interface.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_follow_up_submission_guard.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_cells/msx_position_list_cell.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_dialogs/msx_select_price_benchmark_widget.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

void main() {
  final memory = _PnlMmkv();
  final originalMmkv = MMKVPluginPlatform.instance;
  setUpAll(() async {
    MMKVPluginPlatform.instance = memory;
    await MSXMMKVUtil.initialize(rootDir: 'position-pnl-price-fixture');
  });
  tearDownAll(() => MMKVPluginPlatform.instance = originalMmkv);
  setUp(() async {
    memory.values.clear();
    await Lokalise.initMock();
  });

  Finder pnlText(String value) => find.descendant(
        of: find.ancestor(
          of: find.text('未实现盈亏'),
          matching: find.byType(Row),
        ),
        matching: find.text(value),
      );

  MSXFuturesPositionModel position({String size = '1000'}) =>
      MSXFuturesPositionModel.fromMap({
        'symbol': 'aapl_usdt',
        'positionSide': 'LONG',
        'positionType': 'CROSS',
        'positionSize': size,
        'entryPrice': '300',
        'leverage': 20,
      });

  // 挂载真实收益率弹层，使用本地行情和配置快照，不依赖 HTTP、WS 或原生存储。
  Future<ProviderContainer> mount(
    WidgetTester tester,
    MSXKlineMarketType market, {
    bool withPrices = true,
    bool inverse = false,
    bool showPositionCell = false,
    MSXJCCoinSelectedPrice? activeBasis,
    void Function(ProviderContainer)? onFirstFrame,
    MSXJCCoinSelectedPrice basis = MSXJCCoinSelectedPrice.NEW,
  }) async {
    tester.view.physicalSize = const Size(430, 1000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final container = ProviderContainer();
    addTearDown(container.dispose);
    if (activeBasis != null) {
      container.read(priceTypeProvider.notifier).state = activeBasis;
    }
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'aapl_usdt',
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'underlyingType': inverse ? 'C_BASED' : 'U_BASED',
      'contractSize': inverse ? '100' : '0.001',
      'quoteCoinDisplayPrecision': 2,
      'baseCoinDisplayPrecision': 8,
    });
    final notifier = container.read(
      futuresStateProvider(type: market).notifier,
    );
    notifier.updateAllSymbolList([symbol]);
    notifier.updateSymbol(symbol);
    if (withPrices) {
      notifier.updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': '350'}),
      );
      notifier.updateMarkPrice(
        MSXFuturesPriceModel.fromMap({
          's': 'aapl_usdt',
          'p': '340',
          'type': MSXJCCoinSelectedPrice.MARK.name,
        }),
      );
    }
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => Scaffold(
            body: Consumer(
              builder: (context, ref, _) {
                kGlobalRef = ref;
                if (showPositionCell) {
                  return SingleChildScrollView(
                    child: MSXJCPositionListCell(
                      coinType: market,
                      positionModel: position(),
                      symbolChangeCallBack: (_) {},
                      closeMarketAllBlock: (_) async {},
                      backHandOrderBlock: (_) async {},
                      submissionGuard: MSXFuturesFollowUpSubmissionGuard(),
                      closePositionCallback: (_) {},
                      dealPosition: () {},
                    ),
                  );
                }
                return MSXSelectPriceBenchmarkWidget(
                  coinType: market,
                  positionModel: position(),
                  jCCoinSelectedPrice: basis,
                  onChange: (_) {},
                );
              },
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            theme: MSXJCThemeData.light,
            locale: const Locale('zh', 'CN'),
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
          ),
        ),
      ),
    );
    // GoRouter 异步解析初始路由，先推进一次路由挂载，不等待页面稳定。
    await tester.pump();
    onFirstFrame?.call(container);
    await tester.pumpAndSettle();
    return container;
  }

  for (final market in [
    MSXKlineMarketType.rwaFutures,
    MSXKlineMarketType.uType
  ]) {
    for (final saved in [0, 1, 999]) {
      testWidgets(
        '${market.name} 已保存${saved == 0 ? "最新价" : "标记价或非法值"}且未进入交易页时首帧恢复偏好 ($saved)',
        (tester) async {
          MSXMMKVUtil.setInt(kJCCoinSelectedPrice, saved);
          // 不挂载合约交易页，也不直接修改 priceTypeProvider。
          final expected = saved == 0
              ? MSXJCCoinSelectedPrice.NEW
              : MSXJCCoinSelectedPrice.MARK;
          final container = await mount(
            tester,
            market,
            showPositionCell: true,
            onFirstFrame: (container) {
              expect(container.read(priceTypeProvider), expected);
              expect(
                find.text(saved == 0 ? '+50.00' : '+40.00'),
                findsOneWidget,
              );
            },
          );
          expect(container.read(priceTypeProvider), expected);
          expect(find.text(saved == 0 ? '+50.00' : '+40.00'), findsOneWidget);
          await tester.tap(find.textContaining('收益额').first);
          await tester.pumpAndSettle();
          final popup = tester.widget<MSXSelectPriceBenchmarkWidget>(
            find.byType(MSXSelectPriceBenchmarkWidget),
          );
          expect(popup.jCCoinSelectedPrice, expected);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets('${market.name} 弹窗确认最新价后持久化，重新进入持仓仍使用最新价', (tester) async {
      final container = await mount(tester, market, showPositionCell: true);
      await tester.tap(find.textContaining('收益额').first);
      await tester.pumpAndSettle();
      await tester.tap(find.text('最新价格'));
      await tester.tap(find.text('确认'));
      await tester.pumpAndSettle();
      expect(container.read(priceTypeProvider), MSXJCCoinSelectedPrice.NEW);
      expect(MSXMMKVUtil.getInt(kJCCoinSelectedPrice), 0);
      expect(find.text('+50.00'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      await mount(
        tester,
        market,
        showPositionCell: true,
        onFirstFrame: (fresh) {
          expect(fresh.read(priceTypeProvider), MSXJCCoinSelectedPrice.NEW);
          expect(find.text('+50.00'), findsOneWidget);
        },
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('${market.name} 持仓默认按标记价计算，打开弹窗勾选标记价', (tester) async {
      final container = await mount(tester, market, showPositionCell: true);
      expect(container.read(priceTypeProvider), MSXJCCoinSelectedPrice.MARK);
      expect(find.text('+40.00'), findsOneWidget);
      final notifier = container.read(
        futuresStateProvider(type: market).notifier,
      );
      notifier.updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': '360'}),
      );
      await tester.pumpAndSettle();
      expect(find.text('+40.00'), findsOneWidget);
      notifier.updateMarkPrice(
        MSXFuturesPriceModel.fromMap({'s': 'aapl_usdt', 'p': '330'}),
      );
      await tester.pumpAndSettle();
      expect(find.text('+30.00'), findsOneWidget);
      await tester.tap(find.textContaining('收益额').first);
      await tester.pumpAndSettle();
      final popup = tester.widget<MSXSelectPriceBenchmarkWidget>(
        find.byType(MSXSelectPriceBenchmarkWidget),
      );
      expect(popup.jCCoinSelectedPrice, MSXJCCoinSelectedPrice.MARK);
      expect(pnlText('+30.00 USDT'), findsOneWidget);
      expect(
        find.descendant(
          of: find.ancestor(
            of: find.text('标记价格'),
            matching: find.byType(InkWell),
          ),
          matching: find.byType(SvgPicture),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('${market.name} 主动选择最新价后列表和弹窗保持一致', (tester) async {
      await mount(
        tester,
        market,
        showPositionCell: true,
        activeBasis: MSXJCCoinSelectedPrice.NEW,
      );
      expect(find.text('+50.00'), findsOneWidget);
      await tester.tap(find.textContaining('收益额').first);
      await tester.pumpAndSettle();
      final popup = tester.widget<MSXSelectPriceBenchmarkWidget>(
        find.byType(MSXSelectPriceBenchmarkWidget),
      );
      expect(popup.jCCoinSelectedPrice, MSXJCCoinSelectedPrice.NEW);
      expect(pnlText('+50.00 USDT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('${market.name} 首次打开即显示盈亏且切换价格立即重算', (tester) async {
      await mount(tester, market);
      expect(pnlText('+50.00 USDT'), findsOneWidget);
      await tester.tap(find.text('标记价格'));
      await tester.pumpAndSettle();
      expect(pnlText('+40.00 USDT'), findsOneWidget);
      await tester.tap(find.text('最新价格'));
      await tester.pumpAndSettle();
      expect(pnlText('+50.00 USDT'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('使用传入的标记价基准初始化', (tester) async {
    await mount(tester, MSXKlineMarketType.rwaFutures,
        basis: MSXJCCoinSelectedPrice.MARK);
    expect(pnlText('+40.00 USDT'), findsOneWidget);
  });

  testWidgets('持仓更新无需新行情即可更新盈亏，移除后显示未知', (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final container = await mount(tester, market);
    final notifier =
        container.read(futuresStateProvider(type: market).notifier);
    notifier.updateAllPositionList([position(size: '2000')]);
    await tester.pumpAndSettle();
    expect(pnlText('+100.00 USDT'), findsOneWidget);
    notifier.updateAllPositionList([]);
    await tester.pumpAndSettle();
    expect(pnlText('-- USDT'), findsOneWidget);
    expect(find.textContaining('+--'), findsNothing);
    notifier.updateAllPositionList([position()]);
    await tester.pumpAndSettle();
    expect(pnlText('+50.00 USDT'), findsOneWidget);
  });

  testWidgets('行情未就绪显示未知，行情到达后更新', (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final container = await mount(tester, market, withPrices: false);
    expect(pnlText('-- USDT'), findsOneWidget);
    // 未知占位不携带正负号，切换价格基准也不能拼出 +--。
    expect(find.textContaining('+--'), findsNothing);
    await tester.tap(find.text('标记价格'));
    await tester.pumpAndSettle();
    expect(pnlText('-- USDT'), findsOneWidget);
    expect(find.textContaining('+--'), findsNothing);
    await tester.tap(find.text('最新价格'));
    await tester.pumpAndSettle();
    expect(pnlText('-- USDT'), findsOneWidget);
    expect(find.textContaining('+--'), findsNothing);
    container.read(futuresStateProvider(type: market).notifier).updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'aapl_usdt', 'c': '290'}));
    await tester.pumpAndSettle();
    expect(pnlText('-10.00 USDT'), findsOneWidget);
  });

  testWidgets('币本位仍按反向公式及基础币精度展示', (tester) async {
    await mount(tester, MSXKlineMarketType.cType, inverse: true);
    // 1000 张 × 100 面值 × (1/300 - 1/350)，不得套用 U 本位价格差公式。
    expect(pnlText('+47.61904761 AAPL'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('标记价更新及缺失配置恢复后同步展示', (tester) async {
    const market = MSXKlineMarketType.rwaFutures;
    final container =
        await mount(tester, market, basis: MSXJCCoinSelectedPrice.MARK);
    final notifier =
        container.read(futuresStateProvider(type: market).notifier);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'aapl_usdt',
      'p': '310',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    await tester.pumpAndSettle();
    expect(pnlText('+10.00 USDT'), findsOneWidget);
    final symbols =
        container.read(futuresStateProvider(type: market)).allSymbolList;
    notifier.updateAllSymbolList([]);
    await tester.pumpAndSettle();
    expect(pnlText('-- '), findsOneWidget);
    notifier.updateAllSymbolList(symbols);
    await tester.pumpAndSettle();
    expect(pnlText('+10.00 USDT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

// 仅替换 MMKV 原生 FFI；业务通过真实存储工具读取，不覆盖价格 Provider。
class _PnlMmkv extends MMKVPluginPlatform {
  final values = <String, int>{};
  @override
  Future<String> initialize(
    String rootDir, {
    String? groupDir,
    int logLevel = 1,
  }) async => rootDir;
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
