import 'package:flutter_test/flutter_test.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_unified_search_item.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';

void main() {
  // HTTP 尚未被 WS 覆盖时，两种 RWA 产品使用相同的精度及零价格规则。
  for (final type in [
    MSXKlineMarketType.stock,
    MSXKlineMarketType.rwaFutures
  ]) {
    test('$type HTTP 配置缺失默认两位，补零并截断', () {
      final precision = msxSearchPricePrecision(type: type);
      expect(precision, 2);
      expect(msxSearchDisplayPrice('123.4', type: type, precision: precision),
          '123.40');
      expect(msxSearchDisplayPrice('123.459', type: type, precision: precision),
          '123.45');
      expect(
          msxSearchDisplayPrice('0', type: type, precision: precision), '0.00');
    });
    test('$type 尊重配置及非法价格边界', () {
      final precision =
          msxSearchPricePrecision(type: type, configuredPrecision: 3);
      expect(precision, 3);
      expect(msxSearchDisplayPrice('1.2349', type: type, precision: precision),
          '1.234');
      expect(msxSearchPricePrecision(type: type, configuredPrecision: 0), 0);
      for (final raw in [null, '', 'bad', 'NaN', 'Infinity']) {
        expect(
            msxSearchDisplayPrice(raw, type: type, precision: precision), '--');
      }
    });
    test('$type WS 未传精度时保留原始价格', () {
      expect(msxSearchDisplayPrice('123.400', type: type), '123.400');
      expect(msxSearchDisplayPrice('0', type: type), '0');
    });
  }
  test('普通合约仍默认八位', () {
    expect(msxSearchPricePrecision(type: MSXKlineMarketType.uType), 8);
  });
}
