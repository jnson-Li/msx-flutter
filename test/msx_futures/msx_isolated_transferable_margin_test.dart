import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';

/// 逐仓可划转（减少）保证金：
/// Max(0, Min(隔离保证金 - 维持保证金, 隔离保证金 + 标记价盈亏 - 标记价 * |持仓数量| / 杠杆))
/// 仅注入 Provider 快照，不访问网络或原生插件。
void main() {
  for (final type in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures,
  ]) {
    testWidgets('$type U 本位按标记价公式计算可减少保证金', (tester) async {
      await tester.pumpWidget(ProviderScope(
        child: Consumer(builder: (context, ref, _) {
          kGlobalRef = ref;
          return const SizedBox();
        }),
      ));
      final notifier =
          kGlobalRef.read(futuresStateProvider(type: type).notifier);
      final symbol = MSXFuturesSymbolModel.fromMap({
        'symbol': 'BTCUSDT',
        'underlyingType': 'U_BASED',
        'baseCoin': 'BTC',
        'quoteCoin': 'USDT',
        'contractSize': '1',
        'pricePrecision': 8,
        'liquidationFee': '0',
      });
      notifier.updateSymbol(symbol);
      notifier.updateAllSymbolList([symbol]);
      notifier.updateAllLeverList([
        MSXFuturesLeverageResult(symbol: 'BTCUSDT', leverageBrackets: [
          MSXFuturesLeverageModel(
              maxLeverage: '100',
              maxNominalValue: '1000000',
              maintMarginRate: '0.005'),
        ]),
      ]);
      void mark(String value) =>
          notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
            's': 'BTCUSDT',
            'p': value,
            'type': MSXJCCoinSelectedPrice.MARK.name,
          }));
      String reducible(String side, String margin, {int leverage = 10}) {
        final position = MSXFuturesPositionModel.fromMap({
          'symbol': 'BTCUSDT',
          'positionSide': side,
          'positionType': 'ISOLATED',
          'positionSize': '10',
          'entryPrice': '100',
          'isolatedMargin': margin,
          'leverage': leverage,
        });
        return MSXFuturesPositionMath(
                coinType: type, position: position, symbolM: symbol)
            .mathIsolatedTransferableMargins();
      }

      // 首次加载仍没有有效标记价时，不能减少保证金。
      mark('0');
      expect(reducible('LONG', '1000'), '0');
      // 标记价 = 开仓价：初始保证金限制更小，100 - 100 + 保证金 110 => 10。
      mark('100');
      expect(reducible('LONG', '110'), '10');
      expect(reducible('LONG', '200'), '100');
      // 多头标记价上涨：浮盈 200，维持保证金限制 110 - 6 = 104 更小。
      mark('120');
      expect(reducible('LONG', '110'), '104');
      // 多头浮亏 100 且初始保证金 90，第二项为负，结果截断为 0。
      mark('90');
      expect(reducible('LONG', '110'), '0');
      // 空头同价位浮盈 100：110 + 100 - 90 = 120，维持保证金限制 110 - 4.5 更小。
      expect(reducible('SHORT', '110'), '105.5');
      // 保证金低于维持保证金时不得返回负数。
      expect(reducible('SHORT', '1'), '0');
      // 杠杆无效时保守返回 0。
      expect(reducible('LONG', '1000', leverage: 0), '0');
      // 无效标记价保留上次有效报价 90：1000 - 100 - 90 = 810。
      expect(reducible('LONG', '1000'), '810');
      mark('0');
      expect(reducible('LONG', '1000'), '810');
      // 隔离保证金缺失/非法时不能当作零以外的值放大额度。
      mark('100');
      expect(reducible('LONG', ''), '0');
      expect(reducible('LONG', 'invalid'), '0');
    });
  }

  testWidgets('RWA 面值 0.001 按张数换算持仓数量并保留精度', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return const SizedBox();
      }),
    ));
    const type = MSXKlineMarketType.rwaFutures;
    final notifier = kGlobalRef.read(futuresStateProvider(type: type).notifier);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'AAPLUSDT',
      'underlyingType': 'U_BASED',
      'baseCoin': 'AAPL',
      'quoteCoin': 'USDT',
      'contractSize': '0.001',
      'pricePrecision': 8,
      'liquidationFee': '0',
    });
    notifier.updateSymbol(symbol);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: 'AAPLUSDT', leverageBrackets: [
        MSXFuturesLeverageModel(
            maxLeverage: '100',
            maxNominalValue: '1000000',
            maintMarginRate: '0.005'),
      ]),
    ]);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'AAPLUSDT',
      'p': '350',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    final position = MSXFuturesPositionModel.fromMap({
      'symbol': 'AAPLUSDT',
      'positionSide': 'LONG',
      'positionType': 'ISOLATED',
      'positionSize': '10000',
      'entryPrice': '350',
      'isolatedMargin': '200',
      'leverage': 20,
    });
    // 10000 张 * 0.001 = 10 AAPL，名义 3500；维持 17.5，初始 175。
    // min(200 - 17.5, 200 + 0 - 175) = 25。
    expect(
        MSXFuturesPositionMath(
                coinType: type, position: position, symbolM: symbol)
            .mathIsolatedTransferableMargins(),
        '25');
  });

  testWidgets('币本位不使用新公式，旧减少保证金函数保持原结果', (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: Consumer(builder: (context, ref, _) {
        kGlobalRef = ref;
        return const SizedBox();
      }),
    ));
    const type = MSXKlineMarketType.cType;
    final notifier = kGlobalRef.read(futuresStateProvider(type: type).notifier);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'btc_usd',
      'underlyingType': 'C_BASED',
      'baseCoin': 'BTC',
      'quoteCoin': 'USD',
      'contractSize': '100',
      'pricePrecision': 8,
      'liquidationFee': '0',
    });
    notifier.updateSymbol(symbol);
    notifier.updateAllSymbolList([symbol]);
    notifier.updateAllLeverList([
      MSXFuturesLeverageResult(symbol: symbol.symbol, leverageBrackets: [
        MSXFuturesLeverageModel(
            maxLeverage: '100',
            maxNominalValue: '1000000',
            maintMarginRate: '0.005'),
      ]),
    ]);
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': symbol.symbol,
      'p': '100',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));
    final position = MSXFuturesPositionModel.fromMap({
      'symbol': symbol.symbol,
      'positionSide': 'LONG',
      'positionType': 'ISOLATED',
      'positionSize': '10',
      'entryPrice': '100',
      'isolatedMargin': '2',
      'leverage': 10,
    });
    final math = MSXFuturesPositionMath(
        coinType: type, position: position, symbolM: symbol);
    expect(math.mathIsolatedTransferableMargins(), '0');
    // 与 msx_mark_risk_integration_test 中已有的旧逻辑断言一致。
    expect(math.mathIsolatedCanReducedMargins(), '1');
  });
}
