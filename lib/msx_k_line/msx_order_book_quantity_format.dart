import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_dateformat.dart';

/// 订单簿统一使用千进位缩写；原始数量只在展示边界截取，不回写缓存。
String? formatOrderBookQuantity(
  String? raw, {
  int minDigits = 0,
  int scale = 18,
  required String mDecimalSeparator,
  required String mGroupingSeparator,
  MSXRoundingMode mode = MSXRoundingMode.truncate,
  Map<int, String>? abbreviations,
}) {
  final value = Decimal.tryParse(raw ?? '');
  if (value == null) return null;
  for (final entry in (abbreviations ?? const {9: 'B', 6: 'M', 3: 'K'}).entries) {
    if (value.abs() >= Decimal.one.shift(entry.key)) {
      final text = value.shift(-entry.key).toString().toDecimalString(
            scale: 1,
            mDecimalSeparator: mDecimalSeparator,
            mGroupingSeparator: mGroupingSeparator,
          );
      return '$text${entry.value}';
    }
  }
  return value.toString().toDecimalString(
        minDigits: minDigits,
        scale: scale,
        mode: mode,
        mDecimalSeparator: mDecimalSeparator,
        mGroupingSeparator: mGroupingSeparator,
      );
}
