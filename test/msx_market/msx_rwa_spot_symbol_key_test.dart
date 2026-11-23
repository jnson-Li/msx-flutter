import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_symbol_key.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_symbol_key.dart';

void main() {
  test('标的里的短横线保留，收藏不会提交成不存在的交易对', () {
    expect(msxRwaSpotSymbolKey('1023-001_USDT'), '1023-001_usdt');
    expect(msxRwaSpotSymbolKey('1023-001-usdt'), '1023-001_usdt');
    expect(msxRwaSpotSymbolKey('1023-001_usdt'), isNot('1023_001_usdt'));
  });

  test('普通报价分隔符和没有短横线的交易对仍按原规则归一', () {
    expect(msxRwaSpotSymbolKey('BTC-USDT'), 'btc_usdt');
    expect(msxRwaSpotSymbolKey('msft_usdt'), 'msft_usdt');
    expect(msxRwaSpotSymbolKey(''), '');
    expect(msxRwaSpotSymbolKey(null), '');
  });

  test('首尾空白会被去掉，和 RWA 合约的归一规则一致', () {
    // 带空白的脏数据：不去空白会匹配不上行情，还会把带空白的符号提交给收藏接口。
    expect(msxRwaSpotSymbolKey(' msft_usdt '), 'msft_usdt');
    expect(msxRwaSpotSymbolKey(' 1023-001-usdt '), '1023-001_usdt');
    expect(msxRwaSpotSymbolKey('\tBTC-USDT\n'), 'btc_usdt');
    expect(msxRwaSpotSymbolKey('   '), '');
  });

  test('带空白和不带空白的同一交易对归一成同一个键', () {
    const variants = ['aapl_usdt', ' aapl_usdt', 'AAPL_USDT ', ' AAPL-USDT '];
    final keys = variants.map(msxRwaSpotSymbolKey).toSet();
    expect(keys, {'aapl_usdt'});
  });

  test('现货与合约的归一规则对同一输入给出相同结果', () {
    const inputs = [
      'BTC-USDT',
      ' msft_usdt ',
      '1023-001_USDT',
      ' 1023-001-usdt ',
      '   ',
      '',
      'nvda',
      '-usdt',
      'aapl-',
    ];
    for (final input in inputs) {
      expect(
        msxRwaSpotSymbolKey(input),
        msxRwaFuturesSymbolKey(input),
        reason: '输入 "$input" 在现货和合约下归一结果不一致',
      );
    }
    expect(msxRwaSpotSymbolKey(null), msxRwaFuturesSymbolKey(null));
  });
}
