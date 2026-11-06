import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_spot_trade/msx_controller/msx_spot_symbol_selection.dart';
import 'package:msx/msx_spot_trade/msx_rwa/msx_spot_product.dart';

void main() {
  final nvda = _market('nvda');
  final aapl = _market('aapl');

  MSXSpotMarketConfig? select(
    List<MSXSpotMarketConfig> configs, {
    String preferred = '',
  }) {
    return selectSpotSymbol(
      configs,
      preferredSymbol: preferred,
      defaultSymbol: MSXSpotProduct.rwa.defaultSymbol,
      allowAlternative: (_) => true,
    );
  }

  test('没有历史选择时优先选择 AAPL/USDT', () {
    expect(select([nvda, aapl])?.symbol, 'aapl_usdt');
  });

  test('有效的历史选择优先于 AAPL/USDT', () {
    expect(select([aapl, nvda], preferred: 'nvda_usdt')?.symbol, 'nvda_usdt');
  });

  test('AAPL/USDT 隐藏时回退到首个可用市场', () {
    final hiddenAapl = _market('aapl')
      ..displayLevel = MSXSpotMarketDisplayLevel.none;
    expect(select([hiddenAapl, nvda])?.symbol, 'nvda_usdt');
  });
}

MSXSpotMarketConfig _market(String base) => MSXSpotMarketConfig(
      symbol: '${base}_usdt',
      baseCurrency: base,
      quoteCurrency: 'usdt',
      state: MSXSpotMarketState.online,
      displayLevel: MSXSpotMarketDisplayLevel.full,
    );
