import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_symbol_key.dart';

void main() {
  test('标的里的短横线保留，收藏不会提交成不存在的交易对', () {
    expect(msxRwaFuturesSymbolKey('1023-001_USDT'), '1023-001_usdt');
    expect(msxRwaFuturesSymbolKey(' 1023-001-usdt '), '1023-001_usdt');
    expect(msxRwaFuturesSymbolKey('1023-001_usdt'), isNot('1023_001_usdt'));
  });

  test('普通报价分隔符和没有短横线的交易对仍按原规则归一', () {
    expect(msxRwaFuturesSymbolKey('BTC-USDT'), 'btc_usdt');
    expect(msxRwaFuturesSymbolKey(' gld_usdt '), 'gld_usdt');
    expect(msxRwaFuturesSymbolKey(''), '');
    expect(msxRwaFuturesSymbolKey(null), '');
  });
}
