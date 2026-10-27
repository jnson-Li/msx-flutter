import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';

void main() {
  group('MSXSpotTicker24h.fromJson', () {
    test('parses WebSocket r as the change rate', () {
      final changeRate = MSXSpotTicker24h.changeRateFromJson({
        's': 'btc_usdt',
        'r': '0.0101',
      });

      expect(changeRate, '0.0101');
    });

    test('keeps REST cr compatibility when r is absent', () {
      final changeRate = MSXSpotTicker24h.changeRateFromJson({
        's': 'eth_usdt',
        'cr': '0.0021',
      });

      expect(changeRate, '0.0021');
    });

    test('prefers cr when both change rate fields are present', () {
      final changeRate = MSXSpotTicker24h.changeRateFromJson({
        's': 'eth_usdt',
        'cr': '0.0021',
        'r': '0.0101',
      });

      expect(changeRate, '0.0021');
    });
  });
}
