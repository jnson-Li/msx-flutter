import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_quota_futures/msx_data/msx_futures_quota_prefs.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

void main() {
  const u = MSXKlineMarketType.uType;
  const coin = MSXKlineMarketType.cType;
  late Map<String, String> storage;
  MSXFuturesQuotaCache open() => MSXFuturesQuotaCache(
        read: (key) => storage[key],
        write: (key, value) {
          storage[key] = value;
          return true;
        },
      );

  setUp(() => storage = {});

  test('沿用 U 本位旧键，不向币本位复制自选', () {
    storage['optionalSymbolListFutures'] = '[{"symbol":"BTC"}]';
    expect(open().load(u).single.symbol, 'BTC');
    expect(open().load(coin), isEmpty);
    open().update(coin, MSXOptionalFuturesSymbol(symbol: 'ETH'), remove: false);
    open().update(coin, MSXOptionalFuturesSymbol(symbol: 'ETH'), remove: false);
    expect(open().load(coin).map((e) => e.symbol), ['ETH']);
    expect(open().load(u).map((e) => e.symbol), ['BTC']);
  });

  test('置顶保留旧记录的名称，取消自选后重载顺序正确', () {
    open().save(u, [
      MSXOptionalFuturesSymbol(symbol: 'BTC'),
      MSXOptionalFuturesSymbol(
        symbol: 'ETH',
        cnName: '以太坊',
        enName: 'Ethereum',
        contractType: 'perpetual',
      ),
    ]);
    open().moveToTop(u, 'ETH', null);
    final ordered = open().load(u);
    expect(ordered.map((e) => e.symbol), ['ETH', 'BTC']);
    expect(ordered.first.cnName, '以太坊');
    expect(ordered.first.enName, 'Ethereum');
    expect(ordered.first.contractType, 'perpetual');
    open().update(u, MSXOptionalFuturesSymbol(symbol: 'BTC'), remove: true);
    expect(open().load(u).map((e) => e.symbol), ['ETH']);
  });

  test('坏记录不影响其他自选，损坏缓存可以通过新增自选恢复', () {
    final key = MSXFuturesQuotaPrefs.optionalKey(u);
    storage[key] = '[null,{"symbol":42},{"symbol":"BTC"},{"symbol":"BTC"}]';
    expect(open().load(u).map((e) => e.symbol), ['BTC']);
    for (final raw in ['null', '{broken', '{}']) {
      storage[key] = raw;
      expect(open().load(u), isEmpty);
      open().update(u, MSXOptionalFuturesSymbol(symbol: 'ETH'), remove: false);
      expect(open().load(u).single.symbol, 'ETH');
    }
  });
}
