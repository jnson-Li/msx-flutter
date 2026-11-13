import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

MSXFuturesSymbolModel symbol(String name, String support) =>
    MSXFuturesSymbolModel.fromMap({
      'symbol': name,
      'supportPositionType': support,
      'initPositionType': 'ISOLATED',
      'initLeverage': 20,
    });

void main() {
  test('按逗号分隔的完整类型名判断支持范围，空值和未知值不允许切换', () {
    final both = symbol('btc_usdt', 'CROSSED,ISOLATED');
    expect(both.supportsPositionType('CROSSED'), isTrue);
    expect(both.supportsPositionType('ISOLATED'), isTrue);
    expect(both.hasSupportedPositionTypes, isTrue);
    expect(symbol('a', 'ISOLATED').hasSupportedPositionTypes, isTrue);
    for (final value in ['', ' ', 'UNKNOWN', 'NOT_CROSSED']) {
      expect(symbol('a', value).hasSupportedPositionTypes, isFalse);
    }
    expect(both.supportsPositionType('CROSS'), isFalse);
    expect(symbol('a', ' ISOLATED , CROSSED ').supportsPositionType('CROSSED'),
        isTrue);
    for (final value in ['', 'UNKNOWN', 'NOT_CROSSED', 'ISOLATED']) {
      expect(symbol('a', value).supportsPositionType('CROSSED'), isFalse);
    }
    expect(symbol('a', 'CROSSED').supportsPositionType('ISOLATED'), isFalse);
  });

  // 无仓位时更新的是当前币对与目录配置，不能借此改变其他币对、市场或杠杆。
  for (final market in [
    MSXKlineMarketType.uType,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('${market.name} 单币对和全部币对按支持范围同步空仓配置', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final provider = futuresStateProvider(type: market);
      final notifier = container.read(provider.notifier);
      final btc = symbol('btc_usdt', 'CROSSED,ISOLATED');
      notifier.updateSymbol(btc);
      notifier.updateAllSymbolList([
        btc,
        symbol('eth_usdt', 'CROSSED'),
        symbol('sol_usdt', 'ISOLATED'),
      ]);
      notifier.applyMarginTypeChange(
          symbol: btc.symbol, positionType: 'CROSSED', allSymbols: false);
      var state = container.read(provider);
      expect(state.symbolM.initPositionType, 'CROSSED');
      expect(state.symbolM.initLeverage, 20);
      expect(state.allPositionList, isEmpty);
      expect(state.allSymbolList.map((e) => e.initPositionType),
          ['CROSSED', 'ISOLATED', 'ISOLATED']);
      notifier.applyMarginTypeChange(
          symbol: btc.symbol, positionType: 'CROSSED', allSymbols: true);
      state = container.read(provider);
      expect(state.allSymbolList.map((e) => e.initPositionType),
          ['CROSSED', 'CROSSED', 'ISOLATED']);
      expect(btc.initPositionType, 'ISOLATED');
    });
  }
}
