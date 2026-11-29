import 'package:flutter_test/flutter_test.dart';
import 'package:msx/main.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_home_futures/msx_commons/msx_futures_trade_common.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

void main() {
  // Isolated U-based position isolates the chosen quote price as the only PnL variable.
  testWidgets('floating PnL follows the explicitly selected price basis',
      (tester) async {
    await tester.pumpWidget(ProviderScope(
      child: Consumer(builder: (context, ref, child) {
        kGlobalRef = ref;
        return const SizedBox();
      }),
    ));

    const coinType = MSXKlineMarketType.uType;
    final notifier =
        kGlobalRef.read(futuresStateProvider(type: coinType).notifier);
    final symbol = MSXFuturesSymbolModel.fromMap({
      'symbol': 'BTCUSDT',
      'contractSize': 1,
      'underlyingType': 'U_BASED',
    });
    // 单币行情只接收当前选中的交易对，先建立页面选择状态再注入报价。
    notifier.updateSymbol(symbol);
    notifier.updateAllSymbolList([symbol], complete: true);
    notifier.updateTicker(MSXFuturesTickertModel.fromMap({
      's': 'BTCUSDT',
      'c': '108',
    }));
    notifier.updateMarkPrice(MSXFuturesPriceModel.fromMap({
      's': 'BTCUSDT',
      'p': '105',
      'type': MSXJCCoinSelectedPrice.MARK.name,
    }));

    final position = MSXFuturesPositionModel.fromMap({
      'symbol': 'BTCUSDT',
      'positionSide': 'LONG',
      'positionType': 'ISOLATED',
      'positionSize': '2',
      'entryPrice': '100',
    });
    final math = MSXFuturesPositionMath(
      coinType: coinType,
      position: position,
      symbolM: symbol,
    );

    String latestPnl() => math.mathFloatProfit(
          isMathOwn: true,
          priceType: MSXJCCoinSelectedPrice.NEW,
        );

    expect(latestPnl(), '16');
    expect(
      notifier.updateLatestTrades([
        MSXFuturesTrade(symbol: symbol.symbol, price: '110', time: 1000),
      ]),
      isTrue,
    );
    expect(latestPnl(), '20');
    expect(
      math.mathFloatProfit(
        isMathOwn: true,
        priceType: MSXJCCoinSelectedPrice.MARK,
      ),
      '10',
    );
  });
}
