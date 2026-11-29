import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

void main() {
  // 从真实 Model 和缓存入口进入金额工具，防止类型迁移后把合法资产误回落为零。
  test('总览省略退役账户时仍按原始精度写入公共缓存', () {
    const amount = '9007199254740993.000000000000000001';
    final model = MSXWalletOverViewModel.fromJson({
      'totalUsdtAmount': amount,
      'assets': {
        'FUTURES_U': <String, dynamic>{},
        'FUTURES_C': <String, dynamic>{},
        'CE_DEFI': <String, dynamic>{},
        'SPOT': <String, dynamic>{},
        'LEVER': <String, dynamic>{},
      },
    });
    final previous = MSXAssetsCommon.totalUsdtAmount;
    addTearDown(() => MSXAssetsCommon.totalUsdtAmount = previous);
    MSXAssetsCommon.totalUsdtAmount = model.totalUsdtAmount!;
    expect(model.totalUsdtAmount, isA<String>());
    expect(msxMoneyDecimal(model.totalUsdtAmount).toString(), amount);
    expect(msxMoneyDecimal(MSXAssetsCommon.totalUsdtAmount).toString(), amount);
    expect(msxMoneyDecimal(model.totalUsdtAmount)! > Decimal.zero, isTrue);
  });

  // 注入内存行情，不初始化网络服务；验证实际持仓数学方法的返回类型与页面比率入口。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    testWidgets('$market 浮动盈亏以字符串进入精确展示，不回落为零', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: Consumer(builder: (context, ref, child) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ));
      final symbolName =
          market == MSXKlineMarketType.uType ? 'BTCUSDT' : 'AAPLUSDT';
      final notifier =
          kGlobalRef.read(futuresStateProvider(type: market).notifier);
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': symbolName,
        'contractSize': 1,
        'underlyingType': 'U_BASED',
      });
      notifier.updateSymbol(symbol);
      notifier.updateAllSymbolList([symbol], complete: true);
      notifier.updateTicker(
          MSXFuturesTickertModel.fromMap({'s': symbolName, 'c': '1.58'}));
      final position = MSXFuturesPositionModel.fromMap({
        'symbol': symbolName,
        'positionSide': 'LONG',
        'positionType': 'ISOLATED',
        'positionSize': '1',
        'entryPrice': '1',
        'isolatedMargin': '1',
      });
      final math = MSXFuturesPositionMath(
          coinType: market, position: position, symbolM: symbol);
      final String profit = math.mathFloatProfit(
          isMathOwn: true, priceType: MSXJCCoinSelectedPrice.NEW);
      expect(profit, '0.58');
      final exact = msxMoneyDecimal(profit);
      expect(exact, isNotNull);
      expect(
          msxMoneyRatioFixed((exact! * Decimal.fromInt(100)).toString(),
              position.isolatedMargin),
          '58.00');
    });
  }
}
