import 'package:decimal/decimal.dart';

/// 滑块仅使用十进制和有理数，数量向下对齐步进，绝不放大可用余额。
class MSXSpotSliderMath {
  static String? amount({
    required String? available,
    required String? price,
    required int percent,
    required bool isBuy,
    required bool quoteInput,
    required int quantityScale,
    required int quoteScale,
    double? tickerSize,
  }) {
    final balance = Decimal.tryParse(available ?? '');
    if (balance == null ||
        balance < Decimal.zero ||
        percent < 0 ||
        percent > 100) {
      return null;
    }
    final step = _quantityStep(quantityScale, tickerSize);
    var value = (balance * Decimal.fromInt(percent)) / Decimal.fromInt(100);
    if (isBuy != quoteInput) {
      final parsedPrice = Decimal.tryParse(price ?? '');
      if (parsedPrice == null || parsedPrice <= Decimal.zero) return null;
      if (isBuy) {
        value /= parsedPrice.toRational();
      } else {
        // 卖出成交额也先向下对齐基础币数量，避免少于一步进仍产生非零金额。
        final count = (value / step.toRational()).floor();
        value = (Decimal.fromBigInt(count) * step * parsedPrice).toRational();
      }
    }
    if (!quoteInput) {
      final count = (value / step.toRational()).floor();
      return (Decimal.fromBigInt(count) * step).toString();
    }
    if (!isBuy && balance < step) return '0';
    final factor = Decimal.fromInt(10).pow(quoteScale < 0 ? 0 : quoteScale);
    final rounded = (value * factor).floor();
    return (Decimal.fromBigInt(rounded) / factor.toDecimal())
        .toDecimal()
        .toString();
  }

  static Decimal _quantityStep(int quantityScale, double? tickerSize) {
    final precision = quantityScale < 0 ? 0 : quantityScale;
    final tick = Decimal.tryParse(tickerSize?.toString() ?? '');
    if (tick == null || tick <= Decimal.zero) {
      return Decimal.one.shift(-precision);
    }
    // 步进与小数精度同时满足：转为精确整数求最小公倍数，无截断或浮点运算。
    final scale = tick.scale > precision ? tick.scale : precision;
    final tickUnits = tick.shift(scale).toBigInt();
    final precisionUnits = BigInt.from(10).pow(scale - precision);
    final common = tickUnits ~/ tickUnits.gcd(precisionUnits) * precisionUnits;
    return Decimal.fromBigInt(common).shift(-scale);
  }
}
