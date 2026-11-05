import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_biz/msx_main/msx_wallet_main/msx_model/msx_wallet_overview_model.dart';
import 'package:msx/msx_common/msx_exact_money.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home/msx_deposit/msx_common/msx_deposit_common.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_pay/msx_card/msx_model/msx_cexcard_model.dart';

void main() {
  // 从真实 Model 和缓存入口进入金额工具，防止类型迁移后把合法资产误回落为零。
  test('总览接口与公共缓存的大额字符串保持原始精度', () {
    const amount = '9007199254740993.000000000000000001';
    final model = MSXWalletOverViewModel.fromJson({
      'totalUsdtAmount': amount,
      'assets': {
        'FUTURES_U': <String, dynamic>{},
        'FINANCE': <String, dynamic>{},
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

  // 使用接口解码后的费率计算真实预览，确认不会误用页面缺省的 1% 费率。
  test('卡费率从 JSON 字符串进入充值预览，0.58 不回落成 0.01', () {
    final model = MSXSavoExchangeRate.fromJson({'rechargeFee': '0.58'});
    expect(model.rechargeFee, isA<String>());
    final rate = msxMoneyDecimal(model.rechargeFee);
    expect(rate.toString(), '0.58');
    final preview = msxRechargePreview('1', '1', rate!.toString())!;
    expect(preview.fee.toString(), '0.58');
    expect(preview.received.toString(), '0.42');
    expect(
        '${msxMoneyRatioFixed((rate * Decimal.fromInt(100)).toString(), '1')}%',
        '58.00%');
    expect(() => MSXSavoExchangeRate.fromJson({'rechargeFee': 0.58}),
        throwsA(isA<TypeError>()));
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
