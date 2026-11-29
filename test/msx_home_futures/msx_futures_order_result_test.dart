import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_futures/msx_math/msx_futures_order_result.dart';

void main() {
  group('MSXFuturesOrderResult.parse', () {
    test('preserves boolean results', () {
      expect(MSXFuturesOrderResult.parse(true), isTrue);
      expect(MSXFuturesOrderResult.parse(false), isFalse);
    });

    test('treats a non-empty order ID string as success', () {
      expect(MSXFuturesOrderResult.parse('675523314711933504'), isTrue);
    });

    test('supports explicit boolean strings', () {
      expect(MSXFuturesOrderResult.parse(' true '), isTrue);
      expect(MSXFuturesOrderResult.parse('false'), isFalse);
      expect(MSXFuturesOrderResult.parse('1'), isTrue);
      expect(MSXFuturesOrderResult.parse('0'), isFalse);
    });

    test('keeps empty or unsupported payloads unknown', () {
      expect(MSXFuturesOrderResult.parse('  '), isNull);
      expect(MSXFuturesOrderResult.parse(null), isNull);
      expect(MSXFuturesOrderResult.parse(123), isNull);
      expect(MSXFuturesOrderResult.parse('unexpected'), isNull);
      expect(MSXFuturesOrderResult.parse('-1'), isNull);
    });
  });
}
