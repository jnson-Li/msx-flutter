import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_risk_adapter.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

void main() {
  const ordinary = MSXKlineMarketType.uType;
  const rwa = MSXKlineMarketType.rwaFutures;
  const btc = 'btc_usdt';
  const aapl = 'aapl_usdt';
  const ordinaryRow = {
    'symbol': btc,
    'leverageBrackets': [
      {
        'maxLeverage': '100',
        'maxNominalValue': '10000',
        'maintMarginRate': '0.005',
      },
    ],
  };
  const rwaRow = {
    'symbol': aapl,
    'leverageBrackets': [
      {
        'maxLeverage': '20',
        'maxNominalValue': '2000',
        'maintMarginRate': '0.02',
      },
    ],
  };

  for (final market in [ordinary, rwa]) {
    testWidgets('${market.name} 一次加载档位，两类持仓按原始币对读取', (tester) async {
      const connectivity =
          MethodChannel('dev.fluttercommunity.plus/connectivity');
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(connectivity, (_) async => ['wifi']);
      addTearDown(() => messenger.setMockMethodCallHandler(connectivity, null));

      final request = MSXRequest();
      final previousHost = request.host;
      request.host = 'fixture.invalid';
      final requests = <RequestOptions>[];
      var offline = false;
      final interceptor = InterceptorsWrapper(onRequest: (options, handler) {
        requests.add(options);
        if (offline) {
          handler.reject(DioException(
            requestOptions: options,
            type: DioExceptionType.connectionError,
          ));
          return;
        }
        handler.resolve(Response(
          requestOptions: options,
          statusCode: 200,
          data: {
            'code': 200,
            'data': [
              rwaRow,
              if (options.queryParameters['assetType'] != '1') ordinaryRow,
            ],
          },
        ));
      });
      request.dioForTesting.interceptors.insert(0, interceptor);
      addTearDown(() {
        request.dioForTesting.interceptors.remove(interceptor);
        request.host = previousHost;
      });

      final key = GlobalKey<_TradingPageState>();
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      final controller = MSXSymbolChangeController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(ProviderScope(
        child: MaterialApp(
          navigatorObservers: [observer],
          home: _TradingPage(key: key, market: market, controller: controller),
        ),
      ));

      // 走生产页面的刷新方法与持仓风控读取逻辑，只替换无关的布局和启动订阅。
      final state = key.currentState!;
      await tester.runAsync(
        () => state.refresh().timeout(const Duration(seconds: 3)),
      );
      expect(requests, hasLength(1));
      expect(requests.single.uri.path,
          '/ex/future-u/market/public/leverage/bracket/list');
      expect(requests.single.uri.queryParameters, isEmpty);

      void expectTiers(String symbol, int assetType, String cap, String rate) {
        final position = MSXFuturesPositionModel.fromMap({
          'symbol': symbol,
          'assetType': assetType,
          'positionSide': 'LONG',
          'positionSize': '5',
          'entryPrice': '100',
        });
        final config = MSXFuturesSymbolModel.fromMap({
          'symbol': symbol,
          'contractSize': '0.001',
          'underlyingType': 'U_BASED',
        });
        final risk = MSXFuturesRiskAdapter.position(
          coinType: market,
          position: position,
          symbol: config,
          referencePrice: Decimal.fromInt(100),
        );
        expect(risk.tiers.single.cap, Decimal.parse(cap).toRational());
        expect(risk.tiers.single.rate, Decimal.parse(rate).toRational());
      }

      expectTiers(btc, 0, '10000', '0.005');
      expectTiers(aapl, 1, '2000', '0.02');
      offline = true;
      await tester.runAsync(
        () => state.refresh().timeout(const Duration(seconds: 3)),
      );
      expect(requests, hasLength(2));
      expect(requests.last.uri.queryParameters, isEmpty);
      expectTiers(btc, 0, '10000', '0.005');
      expectTiers(aapl, 1, '2000', '0.02');
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}

class _TradingPage extends MSXJCHomeFuturesPageList {
  _TradingPage({
    super.key,
    required MSXKlineMarketType market,
    required MSXSymbolChangeController controller,
  }) : super(
          coinType: market,
          openFuturesDrawer: (_) {},
          symbolChangeController: controller,
        );

  @override
  _TradingPageState createState() => _TradingPageState();
}

class _TradingPageState extends MSX_JCHomeFuturesPageListState {
  @override
  void initializeTradingPage() {}

  @override
  void onLifecycleEvent(LifecycleEvent event) {}

  Future<void> refresh() => refreshLeverageBrackets();

  @override
  Widget build(BuildContext context) {
    kGlobalRef = ref;
    return const SizedBox.shrink();
  }
}
