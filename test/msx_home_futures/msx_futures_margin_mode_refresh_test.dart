import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:lifecycle/lifecycle.dart';
import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/main.dart' show kGlobalRef;
import 'package:msx/msx_biz/msx_futures/msx_models/msx_leverage_mode.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_lever_model_provider.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_trade_form_stack.dart';

void main() {
  setUp(() async => Lokalise.initMock());

  // 使用真实交易表单和可控模式响应，隔离账号、网络与交易提交。
  // 持仓先清空、模式后返回时，只有 positionType 变化也必须更新顶部文案。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets('${market.name} 空仓模式查询后返回时顶部双向更新', (tester) async {
      tester.view.physicalSize = const Size(430, 1200);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final response = Completer<MSXJCLeverageMode?>();
      final container = ProviderContainer(overrides: [
        leverageAccountProvider.overrideWithValue(() => 'test-session'),
        leverageLoaderProvider.overrideWithValue((_) => response.future),
      ]);
      addTearDown(container.dispose);
      final notifier =
          container.read(futuresStateProvider(type: market).notifier);
      notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({
        'symbol': 'btc_usdt',
        'baseCoin': 'btc',
        'quoteCoin': 'usdt',
        'underlyingType': 'U_BASED',
        'contractSize': '0.001',
        'minQty': '1',
        'initLeverage': 10,
        'initPositionType': 'CROSSED',
      }));
      notifier.updateOrderSide(MSXPositionDirection.CLOSE);
      container
          .read(openFutureProvider.notifier)
          .updateIsOpen(coinType: market, isOpen: true);
      final mode = container.read(leverModelProvider(market).notifier);
      mode.updateWsData(MSXJCLeverageMode.fromJson({
        'leverageMode': 2,
        'positionType': 'CROSSED',
      }));
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          navigatorObservers: [defaultLifecycleObserver],
          locale: const Locale('zh', 'CN'),
          localizationsDelegates: Lt.localizationsDelegates,
          supportedLocales: Lt.supportedLocales,
          home: Scaffold(body: Consumer(builder: (context, ref, _) {
            kGlobalRef = ref;
            return MSXJCHomeFuturesPageState(
              coinType: market,
              child: SingleChildScrollView(
                child: SizedBox(
                  width: 210,
                  child: MSXJCFuturesTradeFormStackWidget(
                    width: 210,
                    coinType: market,
                    tpSlCallBack: (_) {},
                    activatePriceBack: (_) {},
                    addOrderCallback: (_) {},
                    isShowValidCoupons: false,
                    orderLayoutType: MSXJCOrderLayoutType.left,
                    onRealHeightChange: (_) {},
                  ),
                ),
              ),
            );
          })),
        ),
      ));
      await tester.pumpAndSettle();
      final context =
          tester.element(find.byType(MSXJCFuturesTradeFormStackWidget));
      final strings = Lt.of(context);
      expect(find.text(strings.full_warehouse), findsOneWidget);
      final refresh = mode.getLeverageMode();
      await notifier.refreshPositions(() async => [
            MSXFuturesPositionModel.fromMap({
              'symbol': 'btc_usdt',
              'positionSide': 'LONG',
              'positionSize': '0',
              'positionType': 'CROSSED',
            }),
          ]);
      await tester.pumpAndSettle();
      expect(container.read(futuresStateProvider(type: market)).allPositionList,
          isEmpty);
      response.complete(MSXJCLeverageMode.fromJson({
        'leverageMode': 2,
        'positionType': 'ISOLATED',
      }));
      await refresh;
      await tester.pumpAndSettle();
      expect(
          container.read(leverModelProvider(market)).positionType, 'ISOLATED');
      expect(find.text(strings.futures_isolated), findsOneWidget);
      expect(find.text(strings.full_warehouse), findsNothing);
      // 反向切换只更新模式，不依赖持仓或行情触发额外重建。
      mode.updateWsData(MSXJCLeverageMode.fromJson({
        'leverageMode': 2,
        'positionType': 'CROSSED',
      }));
      await tester.pumpAndSettle();
      expect(find.text(strings.full_warehouse), findsOneWidget);
      expect(find.text(strings.futures_isolated), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    });
  }
}
