import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_mark_risk.dart';

void main() {
  // 回放 GLD 高档维持保证金率下降的真实配置；使用虚拟余额，不调用网络或原生插件。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('$market 全仓可用余额不依赖未参与公式的风险档位', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: Consumer(builder: (context, ref, child) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ));
      final notifier =
          kGlobalRef.read(futuresStateProvider(type: market).notifier);
      MSXFuturesSymbolModel symbol(String name, String base, Object par,
              {String mode = 'CROSSED'}) =>
          MSXFuturesSymbolModel.fromMap({
            'symbol': name,
            'underlyingType': 'U_BASED',
            'baseCoin': base,
            'quoteCoin': 'USDT',
            'contractSize': par,
            'initPositionType': mode,
            'initLeverage': 20,
          });
      final aapl = symbol('aapl_usdt', 'AAPL', 0.001);
      final gld = symbol('gld_usdt', 'GLD', 0.0001);
      notifier.updateSymbol(aapl);
      notifier.updateAllSymbolList([aapl, gld], complete: true);
      notifier.updateAllPositionList([
        MSXFuturesPositionModel.fromMap({
          'symbol': 'gld_usdt',
          'positionSide': 'SHORT',
          'positionType': 'CROSSED',
          'positionSize': '1000',
          'entryPrice': '366.4',
          'welfareAccount': false,
        }),
      ]);
      void balance(String amount) => notifier.updateBalanceModelList([
            MSXFuturesBalanceModel.fromMap({
              'coin': 'usdt',
              'availableBalanceBase': amount,
              'walletBalance': '120',
              'crossedMargin': '10',
              'isolatedMargin': '5',
              'openOrderMarginFrozen': '5',
            }),
          ]);
      balance('100');
      void mark(String price) => notifier.updateAllMarkPriceList([
            MSXFuturesPriceModel.fromMap({'s': 'gld_usdt', 'p': price}),
          ]);
      notifier.updateAllCoinTicker(MSXFuturesTickertModel.fromMap({
        's': 'gld_usdt',
        'c': '366.3',
      }));
      notifier.updateAllLeverList([
        MSXFuturesLeverageResult(symbol: 'gld_usdt', leverageBrackets: [
          MSXFuturesLeverageModel(
              maxLeverage: '200',
              maxNominalValue: '1000',
              maintMarginRate: '0.005'),
          MSXFuturesLeverageModel(
              maxLeverage: '100',
              maxNominalValue: '10000',
              maintMarginRate: '0.0005'),
        ]),
      ]);
      Decimal available() => MSXFuturesDataCenter.getRealAvailableBalanceValue(
          coinType: market, symbolM: aapl);
      String display() => MSXFuturesDataCenter.getRealAvailableBalance(
          coinType: market, symbolM: aapl, scale: 2);
      final math = MSXFuturesPositionMath(
          coinType: market,
          position: MSXFuturesPositionModel.init(),
          symbolM: aapl);
      // 缺少有效标记价时不能拿 ticker 代算，全仓可用显示未知。
      mark('0');
      expect(available(), Decimal.zero);
      expect(display(), '--');
      mark('366.32');
      // 盈亏为 1000 张 × 0.0001 面值 × (366.4 - 366.32) = 0.008 USDT。
      expect(math.mathMaintainMargins_cross(), '--');
      expect(math.crossRiskInputIssues(), 'gld_usdt:tier_rate_decreasing');
      expect(available(), Decimal.parse('100.008'));
      expect(display(), '100.00');
      final exactGld = symbol('gld_usdt', 'GLD', '0.0001000000000000000001');
      notifier.updateAllSymbolList([aapl, exactGld], complete: true);
      expect(available(), Decimal.parse('100.008000000000000000008'));
      notifier.updateAllSymbolList([aapl, gld], complete: true);
      // “可用”只读取 availableBalanceBase；旧字段 availableBalance 不同值时不得参与，缺失 Base 时显示未知。
      notifier.updateBalanceModelList([
        MSXFuturesBalanceModel.fromMap({
          'coin': 'usdt',
          'availableBalance': '999',
          'availableBalanceBase': '100',
          'walletBalance': '120',
          'crossedMargin': '10',
          'isolatedMargin': '5',
          'openOrderMarginFrozen': '5',
        }),
      ]);
      expect(available(), Decimal.parse('100.008'));
      notifier.updateBalanceModelList([
        MSXFuturesBalanceModel.fromMap({
          'coin': 'usdt',
          'availableBalance': '999',
          'walletBalance': '120',
          'crossedMargin': '10',
          'isolatedMargin': '5',
          'openOrderMarginFrozen': '5',
        }),
      ]);
      expect(display(), '--');
      expect(available(), Decimal.zero);
      balance('100');
      // 非法/缺失余额显示未知，内部可开量仍按零保护；负数和真实零保持数字展示。
      for (final invalid in ['', 'invalid']) {
        balance(invalid);
        expect(display(), '--');
        expect(available(), Decimal.zero);
      }
      balance('0');
      mark('366.4');
      expect(display(), '0.00');
      mark('366.32');
      balance('100');
      // 全仓公式不依赖档位；无效推送也不能覆盖已有的有效标记价。
      notifier.updateAllLeverList([]);
      expect(available(), Decimal.parse('100.008'));
      mark('0');
      expect(available(), Decimal.parse('100.008'));
      expect(display(), '100.00');
      balance('-1');
      expect(available(), Decimal.zero);
      expect(display(), '0.00');
      balance('100');
      // 当前交易对改为逐仓时必须依赖维持保证金；缺档位显示未知并保护可开量。
      notifier
          .updateSymbol(symbol('aapl_usdt', 'AAPL', 0.001, mode: 'ISOLATED'));
      expect(available(), Decimal.zero);
      expect(display(), '--');
      notifier.updateAllLeverList([
        MSXFuturesLeverageResult(symbol: 'gld_usdt', leverageBrackets: [
          MSXFuturesLeverageModel(
              maxLeverage: '200',
              maxNominalValue: '1000',
              maintMarginRate: '0.005'),
        ]),
      ]);
      expect(available(), Decimal.parse('100.008'));
      expect(display(), '100.00');
      // 逐仓替代公式实际使用钱包余额，字段缺失时不得默认当作零。
      notifier.updateBalanceModelList([
        MSXFuturesBalanceModel.fromMap({
          'coin': 'usdt',
          'availableBalanceBase': '100',
          'crossedMargin': '0',
          'isolatedMargin': '5',
          'openOrderMarginFrozen': '5',
        }),
      ]);
      expect(display(), '--');
      expect(available(), Decimal.zero);
      notifier.clearAccountScopedData();
      expect(display(), '--');
      expect(available(), Decimal.zero);
    });
  }

  test('风险档位诊断区分缺价、缺档位与费率倒挂，并保持原有校验', () {
    MSXMarkRiskPosition risk(String price, List<MSXMarkRiskTier> tiers) =>
        MSXMarkRiskPosition(
            symbol: 'gld_usdt',
            isLinear: true,
            isLong: false,
            quantity: Decimal.one,
            entry: Decimal.one,
            mark: Decimal.parse(price),
            tiers: tiers);
    final validTier =
        MSXMarkRiskTier(Decimal.parse('1000'), Decimal.parse('0.005'));
    expect(risk('0', [validTier]).validationIssue, 'mark_missing');
    expect(risk('1', []).validationIssue, 'tiers_missing');
    final decreasing = risk('1', [
      validTier,
      MSXMarkRiskTier(Decimal.parse('10000'), Decimal.parse('0.0005'))
    ]);
    expect(decreasing.validationIssue, 'tier_rate_decreasing');
    expect(decreasing.valid, isFalse);
    expect(risk('1', [validTier]).valid, isTrue);
  });
}
