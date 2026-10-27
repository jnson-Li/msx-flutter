import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_k_line/msx_model/msx_futures_model.dart';

void main() {
  late ProviderContainer container;
  late MSXFuturesSateNotifier notifier;

  setUp(() {
    container = ProviderContainer();
    notifier = container
        .read(futuresStateProvider(type: MSXKlineMarketType.uType).notifier);
    notifier.updateSymbol(MSXFuturesSymbolModel.fromMap({'symbol': 'BTCUSDT'}));
  });

  tearDown(() => container.dispose());

  test('trade-facing and balance price sources remain explicitly distinct', () {
    notifier.updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'BTCUSDT', 'c': '100'}));
    notifier.updateLatestTrades([
      MSXFuturesTrade(symbol: 'BTCUSDT', price: '110', time: 1000),
    ]);

    final state =
        container.read(futuresStateProvider(type: MSXKlineMarketType.uType));
    expect(state.latestTradeOrTickerPrice, '110');
    expect(state.latestTradeOrTickerPriceFor('BTCUSDT'), '110');
    expect(state.balanceTickerPriceFor('BTCUSDT'), '100');
  });

  test('trade-facing price falls back to valid ticker when no trade exists',
      () {
    notifier.updateTicker(
        MSXFuturesTickertModel.fromMap({'s': 'BTCUSDT', 'c': '100'}));

    final state =
        container.read(futuresStateProvider(type: MSXKlineMarketType.uType));
    expect(state.latestTradeOrTickerPrice, '100');
    expect(state.balanceTickerPriceFor('BTCUSDT'), '100');
  });
}
