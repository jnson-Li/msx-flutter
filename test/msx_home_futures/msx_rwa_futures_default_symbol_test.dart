import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_home_futures/msx_futures_symbol_selector.dart';

MSXFuturesSymbolModel symbol(String code, {bool visible = true}) =>
    MSXFuturesSymbolModel.fromMap({'symbol': code, 'isDisplay': visible});

void main() {
  // 无缓存代表尚无历史选择；优先苹果，但不排序或改写后端交易对标识。
  for (final code in ['AAPLUSDT', 'aapl_usdt', 'AAPL_USDT', 'aapl-usdt']) {
    test('first choice prefers visible $code and retains the original model',
        () {
      final first = symbol('nvda_usdt');
      final apple = symbol(code);
      final list = [first, apple, symbol('tsla_usdt')];
      expect(selectDefaultRwaFuturesSymbol(list), same(apple));
      expect(
          selectDefaultRwaFuturesSymbol(list, cachedSymbol: ''), same(apple));
      expect(apple.symbol, code);
      expect(list.first, same(first));
    });
  }

  test('a visible saved choice outranks Apple regardless of list order', () {
    final apple = symbol('aapl_usdt');
    final saved = symbol('tsla_usdt');
    expect(
        selectDefaultRwaFuturesSymbol([apple, saved],
            cachedSymbol: 'tsla_usdt'),
        same(saved));
  });

  test('missing or hidden cached symbols use the preferred visible Apple', () {
    final hidden = symbol('tsla_usdt', visible: false);
    final first = symbol('nvda_usdt');
    final apple = symbol('aapl_usdt');
    final list = [hidden, first, apple];
    expect(selectDefaultRwaFuturesSymbol(list, cachedSymbol: 'missing'),
        same(apple));
    expect(selectDefaultRwaFuturesSymbol(list, cachedSymbol: hidden.symbol),
        same(apple));
  });

  test('hidden Apple is skipped and the first visible symbol is retained', () {
    final apple = symbol('AAPLUSDT', visible: false);
    final first = symbol('nvda_usdt');
    final list = [apple, first, symbol('tsla_usdt')];
    expect(selectDefaultRwaFuturesSymbol(list), same(first));
    expect(selectDefaultRwaFuturesSymbol(list, cachedSymbol: apple.symbol),
        same(first));
  });

  test('similar names and other quotes do not count as AAPL/USDT', () {
    final first = symbol('nvda_usdt');
    final list = [
      first,
      symbol('aapl_usdc'),
      symbol('aapl_usd'),
      symbol('xaapl_usdt')
    ];
    expect(selectDefaultRwaFuturesSymbol(list), same(first));
    expect(selectDefaultRwaFuturesSymbol(list, cachedSymbol: 'missing'),
        same(first));
  });

  test('empty and fully hidden lists have no default symbol', () {
    expect(selectDefaultRwaFuturesSymbol([]), isNull);
    expect(
        selectDefaultRwaFuturesSymbol([
          symbol('aapl_usdt', visible: false),
          symbol('nvda_usdt', visible: false),
        ], cachedSymbol: 'aapl_usdt'),
        isNull);
  });
}
