import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_futures/msx_extension/msx_futures_extension.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';
import 'package:msx/msx_k_line/msx_utils/msx_kline_data_repository.dart';

void main() {
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.cType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets(
        '$market order reference and K-line stay on book price after ticker',
        (tester) async {
      const symbol = 'aapl_usdt';
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier =
          container.read(futuresStateProvider(type: market).notifier);
      notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({'symbol': symbol}));
      final order = MSXFuturesOrderModel.fromMap({
        'symbol': symbol,
        'triggerPriceType': 'LATEST_PRICE',
      });
      // 直接渲染生产代码的委托参考价入口，确保成交单独推送也能刷新真实订阅。
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Consumer(
              builder: (context, ref, child) =>
                  Text(order.typePrice(ref, market).toString())),
        ),
      ));
      void ticker(String price) => notifier.updateTicker(
          MSXFuturesTickertModel.fromMap({'s': symbol, 'c': price}));
      void trade(String price, int time, {bool snapshot = false}) =>
          notifier.updateLatestTrades([
            MSXFuturesTrade(symbol: symbol, price: price, time: time),
          ], snapshot: snapshot);
      String? kline(String? fallback) =>
          MSXKlineDataRepository.currentContractLatestPrice(
            container.read(futuresStateProvider(type: market)),
            symbol: symbol,
            fallback: fallback,
          );
      expect(kline(null), isNull);
      ticker('100');
      await tester.pump();
      expect(find.text('100'), findsOneWidget);
      expect(kline('90'), '100');
      trade('110', 1000, snapshot: true);
      await tester.pump();
      expect(find.text('110'), findsOneWidget);
      expect(kline('100'), '110');
      trade('120', 2000);
      await tester.pump();
      expect(find.text('120'), findsOneWidget);
      ticker('105');
      await tester.pump();
      expect(find.text('120'), findsOneWidget);
      expect(kline('105'), '120');
      // 详情自己的 HTTP 快照和 WS 都不能用旧成交回退最新价。
      trade('115', 1500, snapshot: true);
      trade('116', 1600);
      await tester.pump();
      expect(find.text('120'), findsOneWidget);
      expect(kline('115'), '120');
      expect(
          MSXKlineDataRepository.currentContractLatestPrice(
            container.read(futuresStateProvider(type: market)),
            symbol: 'other_usdt',
            fallback: '30',
          ),
          '30');
      expect(
          container
              .read(futuresStateProvider(type: market))
              .balanceTickerPriceFor(symbol),
          '105');
      // 标记和指数触发价不被成交最新价替换。
      notifier.updateAllMarkPriceList([
        MSXFuturesPriceModel.fromMap({'s': symbol, 'p': '130'})
      ]);
      order.triggerPriceType = 'MARK_PRICE';
      await tester.pumpWidget(UncontrolledProviderScope(
        container: container,
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Consumer(
              builder: (context, ref, child) =>
                  Text(order.typePrice(ref, market).toString())),
        ),
      ));
      expect(find.text('130'), findsOneWidget);
    });
  }
}
