import 'package:decimal/decimal.dart';

/// 从接口的十进制文本或精确整数解析券相关金额。
Decimal? parseCouponDecimal(Object? value) {
  if (value is String) return Decimal.tryParse(value.trim());
  if (value is int) return Decimal.fromInt(value);
  return null;
}

String formatCouponDeductionRatio(Decimal? ratio, {int scale = 0}) {
  if (ratio == null) return '-';
  final percentage = ratio.shift(2).truncate(scale: scale);
  return '${percentage.toStringAsFixed(scale)}%';
}

/// 先计算精确的完成比例，最后将绘制用的比例转换为 double。
double couponTaskProgress(Decimal? current, Decimal? target) {
  if (target == null || target == Decimal.zero) return 0;
  final progress = (current ?? Decimal.zero) / target;
  return progress
      .toDecimal(scaleOnInfinitePrecision: 18)
      .clamp(Decimal.zero, Decimal.one)
      .toDouble();
}
