import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';

void main() {
  MSXOpenPriceManager.debugSkipPlatformBindings = true;
  final manager = MSXOpenPriceManager();

  setUp(() {
    manager.debugClearOpenPrices();
  });

  tearDown(manager.debugClearOpenPrices);

  test('RWA ticker change rate uses the RWA open price table', () {
    manager.debugReplaceRwaSpotOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'aapl_usdt',
        'openToday': '100',
      }),
    ]);

    final ticker = MSXSpotTicker24h.fromJson({
      's': 'aapl_usdt',
      'c': '110',
      'o': '180',
      'cr': '0.5',
      'rp': 'RWA-TEST-AAPL',
      'pt': 'SPOT',
      'ss': 'REGULAR',
    });

    expect(ticker.open, '100');
    expect(ticker.changeRate, '0.1');
    expect(ticker.rawOpen, '180');
  });

  test('RWA ticker keeps the 24h change rate when its own table has no open',
      () {
    manager.debugReplaceSpotOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'aapl_usdt',
        'openToday': '100',
      }),
    ]);

    final ticker = MSXSpotTicker24h.fromJson({
      's': 'aapl_usdt',
      'c': '110',
      'o': '180',
      'cr': '0.5',
      'rp': 'RWA-TEST-AAPL',
      'pt': 'SPOT',
    });

    expect(ticker.open, isNull);
    expect(ticker.changeRate, '0.5');
  });

  test('spot ticker keeps using the spot open price table', () {
    manager.debugReplaceRwaSpotOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'btc_usdt',
        'openToday': '100',
      }),
    ]);
    manager.debugReplaceSpotOpenPrices([
      MSXOpenPriceBean.fromJson({
        'symbol': 'btc_usdt',
        'openToday': '200',
      }),
    ]);

    final ticker = MSXSpotTicker24h.fromJson({
      's': 'btc_usdt',
      'c': '220',
      'cr': '0.5',
    });

    expect(ticker.open, '200');
    expect(ticker.changeRate, '0.1');
  });
}
