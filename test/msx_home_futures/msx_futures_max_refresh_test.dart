import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_futures/msx_math/msx_home/msx_futures_math_ubased.dart';
import 'package:msx/msx_home_futures/msx_widgets/msx_futures_max_refresh_provider.dart';

// 隔离全局持仓/杠杆和网络依赖，验证余额充足时小于一枚币的最大数量。
class TestMaxMath extends MSXUsdtBasedMath {
  TestMaxMath(String available)
      : super(
          coinType: MSXKlineMarketType.uType,
          symbolM: MSXFuturesSymbolModel.fromMap({}),
          price: Decimal.parse('30000'),
          zhang: Decimal.zero,
          inputCount: Decimal.zero,
          par: Decimal.parse('0.001'),
          takerFee: Decimal.parse('0.0005'),
          balance: Decimal.parse(available),
        );
  @override
  Decimal get longLever => Decimal.fromInt(3);
  @override
  Decimal get shortLever => Decimal.fromInt(3);
  @override
  Decimal longRiskMaxValue() => Decimal.fromInt(100000);
  @override
  Decimal shortRiskMaxValue() => Decimal.fromInt(100000);
  // 公式诊断需要与计算相同的持仓上下文，保持此测试与全局 Provider 隔离。
  @override
  MSXFuturesPositionModel get longPosition => MSXFuturesPositionModel.fromMap({});
  @override
  MSXFuturesPositionModel get shortPosition => MSXFuturesPositionModel.fromMap({});
  @override
  Decimal? get longLeverMaxNominal => null;
  @override
  Decimal? get shortLeverMaxNominal => null;
}

void main() {
  test('Max refresh sees final balance list after single-coin update', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final notifier = container
        .read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier);
    notifier.updateBalanceM(MSXFuturesBalanceModel.fromMap({
      'coin': 'usdt',
      'availableBalance': '0',
    }));
    final balances = <String>[];
    final subscription = container.listen(
      futuresMaxRefreshProvider(MSXKlineMarketType.uType),
      (previous, next) {
        balances.add(next.balances.single.availableBalance.toString());
      },
    );
    addTearDown(subscription.close);
    notifier.updateBalanceM(MSXFuturesBalanceModel.fromMap({
      'coin': 'usdt',
      'availableBalance': '789',
    }));
    container.read(futuresMaxRefreshProvider(MSXKlineMarketType.uType));
    expect(balances, isNotEmpty);
    expect(double.parse(balances.last), 789);
    notifier.updateBalanceModelList([
      MSXFuturesBalanceModel.fromMap({
        'coin': 'usdt',
        'availableBalance': '0',
      })
    ]);
    container.read(futuresMaxRefreshProvider(MSXKlineMarketType.uType));
    expect(double.parse(balances.last), 0);
  });

  test('mark price alone triggers Max refresh', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    var refreshes = 0;
    final subscription = container.listen(
      futuresMaxRefreshProvider(MSXKlineMarketType.uType),
      (previous, next) => refreshes++,
    );
    addTearDown(subscription.close);
    container
        .read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier)
        .updateMarkPrice(
            MSXFuturesPriceModel.fromMap({'s': 'BTCUSDT', 'p': '30000'}));
    final inputs =
        container.read(futuresMaxRefreshProvider(MSXKlineMarketType.uType));
    expect(inputs.markPrice.p, '30000');
    expect(refreshes, 1);
  });

  test('Max Long and Short preserve fractional coin amounts', () {
    final math = TestMaxMath('789');
    for (final contracts in [math.openLongAmounts(), math.openShortAmounts()]) {
      final amount = MSXUnitConverter.getShowAmounts(
        unitType: MSXUnitType.amount,
        isUBased: true,
        zhang: contracts.toBigInt(),
        par: '0.001',
        price: '30000',
      );
      expect(amount, '0.078');
    }
    for (final balance in ['0', '1']) {
      final insufficient = TestMaxMath(balance);
      expect(insufficient.openLongAmounts(), Decimal.zero);
      expect(insufficient.openShortAmounts(), Decimal.zero);
    }
  });
}
