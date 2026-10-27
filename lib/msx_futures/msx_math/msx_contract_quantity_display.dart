import 'package:decimal/decimal.dart';
import 'package:msx/msx_futures/msx_enums.dart';

/// HTTP/WS 交易数量均为张；仅在展示边界按单位换算，不改写原始缓存。
class MSXContractQuantityDisplay {
  static Decimal? convert({
    required String? contracts,
    required String? contractSize,
    required MSXUnitType unit,
    required bool isUBased,
    String? price,
    int? leverage,
  }) {
    final count = Decimal.tryParse(contracts ?? '');
    if (count == null || count < Decimal.zero) return null;
    if (unit == MSXUnitType.cont) return count;
    final size = Decimal.tryParse(contractSize ?? '');
    if (size == null || size <= Decimal.zero) return null;
    var value = count * size;
    if (unit == MSXUnitType.amount) return value;

    // 张/币数量不依赖价格；价值单位缺价或缺杠杆时返回未知，禁止显示原始张数。
    // 除法保留足够精度，到页面展示边界才按配置向下截取。
    final quote = Decimal.tryParse(price ?? '');
    if (quote == null || quote <= Decimal.zero) return null;
    value = isUBased
        ? value * quote
        : (value / quote).toDecimal(scaleOnInfinitePrecision: 24);
    if (unit == MSXUnitType.costValue) {
      if (leverage == null || leverage <= 0) return null;
      value = (value / Decimal.fromInt(leverage))
          .toDecimal(scaleOnInfinitePrecision: 24);
    }
    return value;
  }
}
