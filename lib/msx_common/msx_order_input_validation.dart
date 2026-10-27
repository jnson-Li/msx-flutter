import 'package:decimal/decimal.dart';

/// 改单价格和数量必须为正数；调用方先将本地化小数和分组符转成提交格式。
/// 直接解析 Decimal，避免微小正数被误判为零；空值和未完成的数字均不放行。
bool msxHasInvalidOrderInput(String value) {
  final number = Decimal.tryParse(value.trim());
  return number == null || number <= Decimal.zero;
}
