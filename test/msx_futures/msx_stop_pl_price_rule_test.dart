import 'package:lokalise_flutter_sdk/lokalise_flutter_sdk.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_stopPL_valid.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_provider_stopPL_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_stop_pl_price_rule.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() async => Lokalise.initMock());
  test(
      'current-price validation and messages agree for every type and direction',
      () async {
    final l10n = await Lt.load(const Locale('zh', 'CN'));
    for (final type in MSXJCCoinSelectedPrice.values) {
      for (final isLong in [true, false]) {
        for (final isProfit in [true, false]) {
          final state = MSXFuturesStopPLState(
            isHighSettings: true,
            priceType: type,
            isEnableP: isProfit,
            isEnableL: !isProfit,
            isBuyLong: isLong,
            isProfitDelegateMarket: true,
            isLossDelegateMarket: true,
            pTriggerNormalPrice: '110',
            lTriggerNormalPrice: '110',
            pTriggerPrice: '110',
            lTriggerPrice: '110',
            pDelegatePrice: '',
            lDelegatePrice: '',
            amounts: '1',
          );
          String? error(String reference, {bool high = true}) =>
              MSXFuturesStopPLValid.currentPriceError(l10n,
                  stopPL: state,
                  isBuyLong: isLong,
                  price: reference,
                  isHigh: high);
          final greater = isLong == isProfit;
          // 相等必拒绝，方向及价格类型应与实际比较一致。
          final message = error('110')!;
          expect(message, contains(greater ? '大于' : '小于'));
          expect(
              message,
              contains(type == MSXJCCoinSelectedPrice.NEW
                  ? '最新'
                  : type == MSXJCCoinSelectedPrice.MARK
                      ? '标记'
                      : '指数'));
          expect(error(greater ? '109' : '111'), isNull);
          expect(error(greater ? '111' : '109'), isNotNull);
          expect(error(greater ? '109' : '111', high: false), isNull);
          for (final missing in ['', '0', '-1', 'invalid']) {
            expect(error(missing), l10n.k_line_data_loading);
          }
        }
      }
    }
  });

  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('$market stop prices use order-book trade source instead of ticker',
        () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final notifier =
          container.read(futuresStateProvider(type: market).notifier);
      final symbol =
          market == MSXKlineMarketType.rwaFutures ? 'AAPLUSDT' : 'BTCUSDT';
      notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({'symbol': symbol}));
      notifier.updateTicker(
          MSXFuturesTickertModel.fromMap({'s': symbol, 'c': '100'}));
      notifier.updateLatestTrades([
        MSXFuturesTrade(symbol: symbol, price: '110', time: 1000),
      ]);
      final state = container.read(futuresStateProvider(type: market));
      expect(state.latestTradeOrTickerPriceFor(symbol),
          state.latestTradeOrTickerPrice);
      expect(state.latestTradeOrTickerPriceFor(symbol), '110');
      // 105 低于盘口成交 110，即使高于 ticker 100，多单止损仍合法。
      expect(
          MSXFuturesStopPLPriceRule.accepts(
            trigger: Decimal.parse('105'),
            reference: Decimal.parse(state.latestTradeOrTickerPriceFor(symbol)),
            isBuyLong: true,
            isProfit: false,
          ),
          isTrue);
      expect(
          container
              .read(futuresStateProvider(
                  type: market == MSXKlineMarketType.uType
                      ? MSXKlineMarketType.rwaFutures
                      : MSXKlineMarketType.uType))
              .latestTradeOrTickerPriceFor(symbol),
          isEmpty);
    });
  }

  for (final isLong in [true, false]) {
    for (final isProfit in [true, false]) {
      test('long=$isLong profit=$isProfit strict trigger boundaries', () {
        bool accepts(String trigger, {String reference = '110'}) =>
            MSXFuturesStopPLPriceRule.accepts(
              trigger: Decimal.parse(trigger),
              reference: Decimal.parse(reference),
              isBuyLong: isLong,
              isProfit: isProfit,
            );
        final greater = isLong == isProfit;
        expect(accepts('110.0001'), greater);
        expect(accepts('109.9999'), !greater);
        expect(accepts('110'), isFalse);
        expect(accepts('0'), isFalse);
        expect(accepts('105', reference: '0'), isFalse);
      });
    }
  }
}
