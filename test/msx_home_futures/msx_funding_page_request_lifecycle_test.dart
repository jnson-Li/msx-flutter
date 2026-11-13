import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_symbol_change_controller.dart';

MSXFuturesSymbolModel _symbol(String symbol) => MSXFuturesSymbolModel.fromMap({
      'symbol': symbol,
      'baseCoin': symbol.split('_').first,
      'quoteCoin': 'usdt',
      'contractSize': '0.001',
      'minQty': '1',
      'contractType': 'PERPETUAL',
    });
MSXFuturesFundRateModel _rate(String symbol, int deadline) =>
    MSXFuturesFundRateModel.fromMap({
      'symbol': symbol,
      'fundingRate': '0.58',
      'nextCollectionTime': deadline,
    });

void main() {
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('${market.name} 真实交易页合并在途请求，切币再切回拒绝旧代次，销毁拒绝写入', (tester) async {
      final observer = LifecycleObserver();
      addTearDown(observer.dispose);
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final controller = MSXSymbolChangeController();
      addTearDown(controller.dispose);
      final key = GlobalKey<_PageState>();
      final requests = <String>[];
      final responses = <Completer<MSXFuturesFundRateModel>>[];
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
            navigatorObservers: [observer],
            home: _Page(
                key: key,
                market: market,
                controller: controller,
                load: (symbol) {
                  requests.add(symbol);
                  final response = Completer<MSXFuturesFundRateModel>();
                  responses.add(response);
                  return response.future;
                })),
      ));
      final state = key.currentState!;
      final provider = futuresStateProvider(type: market);
      state.select('btc_usdt');
      final first = state.refresh();
      final duplicate = state.refresh();
      expect(requests, ['btc_usdt']);
      state.select('eth_usdt');
      final second = state.refresh();
      state.select('btc_usdt');
      final latest = state.refresh();
      expect(requests, ['btc_usdt', 'eth_usdt', 'btc_usdt']);
      responses[0].complete(_rate('btc_usdt', 1000));
      responses[1].complete(_rate('eth_usdt', 2000));
      await Future.wait([first, duplicate, second]);
      expect(
          container.read(provider).fundRateM.nextCollectionTime, isNot(1000));
      expect(
          container.read(provider).fundRateM.nextCollectionTime, isNot(2000));
      final stillPending = state.refresh();
      expect(requests, hasLength(3));
      responses[2].complete(_rate('btc_usdt', 3000));
      await Future.wait([latest, stillPending]);
      await tester.pump();
      expect(container.read(provider).fundRateM.nextCollectionTime, 3000);
      expect(find.text('btc_usdt:3000'), findsOneWidget);
      final invalid = state.refresh();
      responses[3].complete(_rate('btc_usdt', 0));
      await invalid;
      expect(container.read(provider).fundRateM.nextCollectionTime, 3000);
      final disposed = state.refresh();
      await tester.pumpWidget(const SizedBox());
      responses[4].complete(_rate('btc_usdt', 4000));
      await disposed;
      expect(container.read(provider).fundRateM.nextCollectionTime, 3000);
      expect(tester.takeException(), isNull);
    });
  }
}

class _Page extends MSXJCHomeFuturesPageList {
  _Page(
      {super.key,
      required MSXKlineMarketType market,
      required MSXSymbolChangeController controller,
      required this.load})
      : super(
            coinType: market,
            openFuturesDrawer: (_) {},
            symbolChangeController: controller);
  final Future<MSXFuturesFundRateModel> Function(String) load;
  @override
  _PageState createState() => _PageState();
}

// 使用真实页面 State 的配置落地、代次、请求协调和 mounted 检查；隔离账户/WS/原生初始化及无关表单布局。
class _PageState extends MSX_JCHomeFuturesPageListState {
  @override
  void initializeTradingPage() {}
  @override
  void onLifecycleEvent(LifecycleEvent event) {}
  @override
  Future<MSXFuturesFundRateModel> Function(String)? get fundingRateLoader =>
      (widget as _Page).load;
  void select(String symbol) => applySymbolConfiguration(_symbol(symbol));
  Future<void> refresh() => refreshFundingRate();
  @override
  Widget build(BuildContext context) {
    final rate = ref.watch(
        futuresStateProvider(type: widget.coinType).select((s) => s.fundRateM));
    return Text('${rate.symbol}:${rate.nextCollectionTime}');
  }
}
