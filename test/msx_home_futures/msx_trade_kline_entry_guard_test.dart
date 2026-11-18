import 'package:flutter_test/flutter_test.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_Routers.dart';
import 'package:msx/msx_spot_trade/msx_all_order/msx_spot_trade_enum.dart';
import 'package:msx/msx_apis/msx_futures/msx_futures_home_repositiory.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_session.dart';
import 'package:msx/msx_common/msx_common_export.dart';
import 'package:msx/msx_dev_tool/msx_environment_switch_gate.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_header_market.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';
import 'package:msx/msx_spot_trade/msx_ui/msx_spot_head_market_widget.dart';
import 'package:msx/msx_stocks/msx_widget/msx_stock_head_market_widget.dart';
import 'package:msx/msx_stocks/msx_controller/msx_stock_state_controller.dart';
import 'package:msx/msx_theme/msx_AppThemeData.dart';
import 'package:msx/msx_theme/msx_InheritedAppTheme.dart';

const _link = ValueKey('trade-full-kline-link');

void main() {
  setUp(() async {
    await Lokalise.initMock();
    final blocked = MSXEnvironmentSwitchGate.blocked;
    MSXEnvironmentSwitchGate.blocked = true;
    addTearDown(() => MSXEnvironmentSwitchGate.blocked = blocked);
  });

  // 挂载生产顶部及真实 GoRouter，保留首次创建、异步配置更新和回退时序。
  // 目的地只记录导航参数，不创建真实行情页，避免网络、WS 或原生插件依赖。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.simUType,
    MSXKlineMarketType.simCType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets('${market.name} 配置就绪前不能进入 K 线，就绪后恢复且点击复验', (tester) async {
      final h = _Harness(tester);
      final notifier =
          h.container.read(futuresStateProvider(type: market).notifier);
      await h.mount(() => MSXJCFuturesHeadMarketWidget(
          coinType: market,
          jcMiniKlinePosition: MSXJCMiniKlinePosition.none,
          onMiniKlineClick: (_) {}));
      expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNull);
      await tester.tap(find.byKey(_link));
      expect(h.destinations, isEmpty);
      final state = tester.state(find.byType(MSXJCFuturesHeadMarketWidget));
      for (final config in [
        MSXFuturesSymbolModel.fromMap({'symbol': ' '}),
        MSXFuturesSymbolModel.fromMap({'symbol': 'aapl_usdt'}),
        _futuresConfig()..baseCoin = '',
      ]) {
        notifier.updateSymbol(config);
        await tester.pumpAndSettle();
        expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNull);
        await tester.tap(find.byKey(_link));
        expect(h.destinations, isEmpty);
      }
      notifier.updateSymbol(_futuresConfig());
      await tester.pumpAndSettle();
      expect(
          tester.state(find.byType(MSXJCFuturesHeadMarketWidget)), same(state));
      final onTap = tester.widget<InkWell>(find.byKey(_link)).onTap!;
      await tester.tap(find.byKey(_link));
      await tester.pumpAndSettle();
      expect(h.destinations.single['symbol'], 'aapl_usdt');
      expect(h.destinations.single['marketType'], market.value);
      h.router.pop();
      await tester.pumpAndSettle();
      // 状态已失效但尚未重建：旧按钮闭包也必须再次读取当前配置并拦截。
      notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({}));
      onTap();
      await tester.pumpAndSettle();
      expect(h.destinations, hasLength(1));
      expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNull);
      await h.close();
    });
  }

  testWidgets('普通合约切 RWA 时复用顶部，RWA 配置未到不继承普通合约可点击状态', (tester) async {
    final h = _Harness(tester);
    final market = ValueNotifier(MSXKlineMarketType.uType);
    addTearDown(market.dispose);
    h.container
        .read(futuresStateProvider(type: market.value).notifier)
        .updateSymbol(_futuresConfig());
    await h.mount(() => ValueListenableBuilder<MSXKlineMarketType>(
        valueListenable: market,
        builder: (_, type, __) => MSXJCFuturesHeadMarketWidget(
            coinType: type,
            jcMiniKlinePosition: MSXJCMiniKlinePosition.none,
            onMiniKlineClick: (_) {})));
    final state = tester.state(find.byType(MSXJCFuturesHeadMarketWidget));
    expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNotNull);
    market.value = MSXKlineMarketType.rwaFutures;
    await tester.pumpAndSettle();
    expect(
        tester.state(find.byType(MSXJCFuturesHeadMarketWidget)), same(state));
    expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNull);
    await tester.tap(find.byKey(_link));
    expect(h.destinations, isEmpty);
    await h.close();
  });

  for (final kind in ['spot', 'margin', 'rwa', 'stock']) {
    testWidgets('$kind 空值及不完整配置禁用，异步到达恢复，配置失效再次禁用', (tester) async {
      final h = _Harness(tester);
      final config = ValueNotifier<MSXSpotMarketConfig?>(null);
      addTearDown(config.dispose);
      if (kind == 'stock') {
        Get.put(MSXStockStateController('aapl_usdt'), tag: 'stockTradePageTag');
        addTearDown(() =>
            Get.delete<MSXStockStateController>(tag: 'stockTradePageTag'));
      }
      await h.mount(() => ValueListenableBuilder<MSXSpotMarketConfig?>(
          valueListenable: config,
          builder: (_, value, __) => kind == 'stock'
              ? MSXStockHeadMarketWidget(
                  symbolConfig: value, openSpotDrawer: (_) {}, callback: () {})
              : MSXSpotHeadMarketWidget(
                  symbolConfig: value,
                  product:
                      kind == 'rwa' ? MSXSpotProduct.rwa : MSXSpotProduct.spot,
                  klineMarketType:
                      kind == 'rwa' ? MSXKlineMarketType.stock : null,
                  bizType:
                      kind == 'margin' ? MSXBizType.lever : MSXBizType.spot,
                  index: 0,
                  jcMiniKlinePosition: MSXJCMiniKlinePosition.none,
                  openSpotDrawer: (_) {},
                  callback: () {},
                  onMiniKlineClick: (_) {})));
      for (final value in [
        null,
        MSXSpotMarketConfig(symbol: ''),
        MSXSpotMarketConfig(symbol: '  '),
        MSXSpotMarketConfig(symbol: 'aapl_usdt')
      ]) {
        config.value = value;
        await tester.pumpAndSettle();
        expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNull);
        await tester.tap(find.byKey(_link));
        expect(h.destinations, isEmpty);
      }
      config.value = _spotConfig();
      await tester.pumpAndSettle();
      final onTap = tester.widget<InkWell>(find.byKey(_link)).onTap!;
      await tester.tap(find.byKey(_link));
      await tester.pumpAndSettle();
      expect(h.destinations.single['symbol'], 'aapl_usdt');
      if (kind != 'stock') {
        expect(
            h.destinations.single['marketType'],
            kind == 'rwa'
                ? '11'
                : kind == 'margin'
                    ? '9'
                    : '1');
      }
      h.router.pop();
      await tester.pumpAndSettle();
      config.value!.symbol = '';
      onTap();
      await tester.pumpAndSettle();
      expect(h.destinations, hasLength(1));
      config.value = null;
      await tester.pumpAndSettle();
      expect(tester.widget<InkWell>(find.byKey(_link)).onTap, isNull);
      await h.close();
    });
  }
}

MSXFuturesSymbolModel _futuresConfig() => MSXFuturesSymbolModel.fromMap({
      'id': 104,
      'symbol': 'aapl_usdt',
      'pair': 'aapl_usdt',
      'baseCoin': 'aapl',
      'quoteCoin': 'usdt',
      'underlyingType': 'U_BASED',
      'contractSize': '0.001',
      'minQty': '1',
      'contractType': 'PERPETUAL',
    });

MSXSpotMarketConfig _spotConfig() => MSXSpotMarketConfig(
      symbol: 'aapl_usdt',
      baseCurrency: 'aapl',
      quoteCurrency: 'usdt',
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );

class _Harness {
  _Harness(this.tester);
  final WidgetTester tester;
  final container = ProviderContainer(overrides: [
    rwaFuturesHeaderSessionRepositoryProvider(MSXKlineMarketType.rwaFutures)
        .overrideWithValue(_SessionRepository()),
  ]);
  final observer = LifecycleObserver();
  final destinations = <Map<String, String>>[];
  late GoRouter router;

  Future<void> mount(Widget Function() header) async {
    router = GoRouter(observers: [
      observer
    ], routes: [
      GoRoute(path: '/', builder: (_, __) => Scaffold(body: header())),
      for (final path in [
        MSXRouterManifest.kLineMainPath,
        MSXRouterManifest.stockKLinePath
      ])
        GoRoute(
            path: path,
            builder: (_, state) {
              destinations.add(state.queryParams);
              return const Scaffold(body: Text('chart destination'));
            }),
    ]);
    await tester.pumpWidget(UncontrolledProviderScope(
      container: container,
      child: MSXAppTheme(
          theme: MSXAppThemeData.light(),
          child: MaterialApp.router(
            routerConfig: router,
            theme: MSXJCThemeData.light,
            localizationsDelegates: Lt.localizationsDelegates,
            supportedLocales: Lt.supportedLocales,
            builder: (_, child) => Consumer(builder: (_, ref, __) {
              kGlobalRef = ref;
              return child!;
            }),
          )),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> close() async {
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 1));
    router.dispose();
    observer.dispose();
    container.dispose();
    expect(tester.takeException(), isNull);
  }
}

// RWA 顶部可随配置变更请求时段；隔离服务端，不影响真实 Provider 生命周期。
class _SessionRepository extends MSXFuturesRepository {
  _SessionRepository() : super(type: MSXKlineMarketType.rwaFutures);
  @override
  Future<MSXRwaSpotSession?> rwaContractSession(
          {required int symbolId}) async =>
      null;
}
