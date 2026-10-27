import 'package:decimal/decimal.dart';

/// 手工输入的合约价格必须同时满足小数精度和市场 tick 网格。
class MSXFuturesPriceRule {
  static Decimal alignUp({
    required Decimal price,
    required Decimal tickSize,
  }) {
    if (price <= Decimal.zero || tickSize <= Decimal.zero) return price;
    final scale = price.scale > tickSize.scale ? price.scale : tickSize.scale;
    final multiplier = Decimal.fromBigInt(BigInt.from(10).pow(scale));
    final priceUnits = (price * multiplier).toBigInt();
    final tickUnits = (tickSize * multiplier).toBigInt();
    final tickCount = (priceUnits + tickUnits - BigInt.one) ~/ tickUnits;
    return Decimal.parse(_formatScaledInteger(tickCount * tickUnits, scale));
  }

  static bool isValid({
    required Decimal price,
    required Decimal tickSize,
    required int precision,
  }) {
    if (price <= Decimal.zero || tickSize <= Decimal.zero || precision < 0) {
      return false;
    }
    if (price.scale > precision) return false;

    return isOnTick(price: price, tickSize: tickSize);
  }

  static bool isOnTick({
    required Decimal price,
    required Decimal tickSize,
  }) {
    if (price <= Decimal.zero || tickSize <= Decimal.zero) return false;
    final scale = price.scale > tickSize.scale ? price.scale : tickSize.scale;
    final multiplier = Decimal.fromBigInt(BigInt.from(10).pow(scale));
    final priceUnits = (price * multiplier).toBigInt();
    final tickUnits = (tickSize * multiplier).toBigInt();
    return priceUnits % tickUnits == BigInt.zero;
  }

  static String _formatScaledInteger(BigInt value, int scale) {
    final isNegative = value.isNegative;
    final digits = value.abs().toString().padLeft(scale + 1, '0');
    if (scale == 0) return '${isNegative ? '-' : ''}$digits';
    final split = digits.length - scale;
    final integerPart = digits.substring(0, split);
    final fractionalPart =
        digits.substring(split).replaceFirst(RegExp(r'0+$'), '');
    final decimalPart = fractionalPart.isEmpty ? '' : '.$fractionalPart';
    return '${isNegative ? '-' : ''}$integerPart$decimalPart';
  }
}
