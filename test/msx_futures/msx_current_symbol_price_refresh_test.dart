import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

void main() {
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets(
        '$market trade-only updates refresh latest PnL and estimates, not balance',
        (tester) async {
      const symbol = 'aapl_usdt';
      late WidgetRef capturedRef;
      // 模拟业务区域对币对价格的细粒度订阅，使用真实盈亏、单位换算和余额计算链路。
      await tester.pumpWidget(
          ProviderScope(child: Consumer(builder: (context, ref, child) {
        capturedRef = ref;
        kGlobalRef = ref;
        return const SizedBox();
      })));
      final notifier =
          capturedRef.read(futuresStateProvider(type: market).notifier);
      final config = MSXFuturesSymbolModel.fromMap({
        'symbol': symbol,
        'underlyingType': 'U_BASED',
        'baseCoin': 'AAPL',
        'quoteCoin': 'USDT',
        'contractSize': 0.001,
        'initPositionType': 'CROSSED',
        'initLeverage': 20,
      });
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': symbol,
        'positionSide': 'LONG',
        'positionType': 'CROSSED',
        'positionSize': '1000',
        'entryPrice': '100',
        'isolatedMargin': '5',
        'leverage': 20,
        'welfareAccount': false,
      });
      notifier.updateSymbol(config);
      notifier.updateAllSymbolList([config], complete: true);
      notifier.updateAllPositionList([position]);
      notifier.updateBalanceModelList([
        MSXFuturesBalanceModel.fromMap({
          'coin': 'usdt',
          'availableBalanceBase': '100',
          'walletBalance': '100',
          'crossedMargin': '0',
          'isolatedMargin': '0',
          'openOrderMarginFrozen': '0',
        })
      ]);
      notifier.updateAllMarkPriceList([
        MSXFuturesPriceModel.fromMap({'s': symbol, 'p': '100'})
      ]);
      notifier.updateAllCoinTicker(
          MSXFuturesTickertModel.fromMap({'s': symbol, 'c': '90'}));
      final math = MSXFuturesPositionMath(
          coinType: market, position: position, symbolM: config);
      final values = <String>[];
      final container = ProviderScope.containerOf(capturedRef.context);
      final subscription = container.listen(
        futuresStateProvider(type: market)
            .select((s) => s.latestTradeOrTickerPriceFor(symbol)),
        (previous, next) {
          values.add(next);
        },
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      Decimal balance() => MSXFuturesDataCenter.getRealAvailableBalanceValue(
          coinType: market, symbolM: config);
      final beforeBalance = balance();
      // 全仓未实现盈亏只按标记价计算：标记价等于开仓价时盈亏为 0，ticker 最新价 90 不影响可用。
      expect(beforeBalance, Decimal.parse('100'));
      void trade(String price, int time) => notifier.updateLatestTrades([
            MSXFuturesTrade(symbol: symbol, price: price, time: time),
          ]);
      trade('110', 1000);
      await tester.pump();
      expect(values.last, '110');
      expect(
          math.mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.NEW),
          '10');
      // 四种展示单位使用同一最新价；张/币不依赖价格，价值必须使用实际杠杆。
      final expected = {
        MSXUnitType.cont: '1000',
        MSXUnitType.amount: '1',
        MSXUnitType.nominalValue: '110',
        MSXUnitType.costValue: '5.5'
      };
      for (final entry in expected.entries) {
        final value = MSXUnitConverter.getShowDecimalAmounts(
          unitType: entry.key,
          isUBased: true,
          zhang: Decimal.parse('1000'),
          par: '0.001',
          price: values.last,
          lever: 20,
        );
        expect(Decimal.parse(value), Decimal.parse(entry.value));
      }
      expect(balance(), beforeBalance);
      expect(
          container
              .read(futuresStateProvider(type: market))
              .balanceTickerPriceFor(symbol),
          '90');
      trade('120', 2000);
      await tester.pump();
      expect(values.last, '120');
      expect(
          math.mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.NEW),
          '20');
      expect(balance(), beforeBalance);
      // ticker 变化不再影响可用余额，盘口和盈亏也不能退回 ticker 价格。
      notifier.updateAllCoinTicker(
          MSXFuturesTickertModel.fromMap({'s': symbol, 'c': '95'}));
      await tester.pump();
      expect(values, ['90', '110', '120']);
      expect(balance(), beforeBalance);
      expect(
          math.mathFloatProfit_isolated(priceType: MSXJCCoinSelectedPrice.NEW),
          '20');
      // 标记价下跌 5：1000 张 × 0.001 × (95 - 100) = -5，可用随之减少。
      notifier.updateAllMarkPriceList([
        MSXFuturesPriceModel.fromMap({'s': symbol, 'p': '95'})
      ]);
      expect(balance(), beforeBalance - Decimal.parse('5'));
      // 迟到的旧成交不能触发价格回退。
      trade('105', 1500);
      await tester.pump();
      expect(values, ['90', '110', '120']);
    });
  }
}
