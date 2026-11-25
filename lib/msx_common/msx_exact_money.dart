import 'package:decimal/decimal.dart';

/// 按币种精度计算最小可提交单位：`10^(-precision)`。
///
/// 例如 precision=8 返回 `0.00000001`。不使用 `1.0 / pow(10, n)`，避免浮点误差。
Decimal msxMinUnitByPrecision(int precision) {
  final digits = precision < 0 ? 0 : precision;
  return (Decimal.one / Decimal.fromBigInt(BigInt.from(10).pow(digits)))
      .toDecimal();
}

/// 金额从十进制字符串或协议整数进入计算；拒绝已经丢失精度的浮点值。
Decimal? msxMoneyDecimal(Object? value) {
  if (value is Decimal) return value;
  if (value is! String && value is! int && value is! BigInt) return null;
  final raw = value.toString().trim();
  if (raw.contains(',') &&
      !RegExp(r'^[+-]?\d{1,3}(,\d{3})+(\.\d+)?$').hasMatch(raw)) {
    return null;
  }
  final text = raw.replaceAll(',', '');
  return text.isEmpty ? null : Decimal.tryParse(text);
}

/// 余额展示和提交共用同一上限：主币预留 gas，Token 不扣减其他币种的手续费。
Decimal? msxMaximumWithdrawal({
  required String? balance,
  required String? gasFee,
  required bool isMainCoin,
}) {
  final available = msxMoneyDecimal(balance);
  if (available == null || available < Decimal.zero) return null;
  if (!isMainCoin) return available;
  final gas = msxMoneyDecimal(gasFee);
  if (gas == null || gas < Decimal.zero) return null;
  final maximum = available - gas;
  return maximum < Decimal.zero ? Decimal.zero : maximum;
}

/// gas 保留最小单位整数的全部精度，展示舍入不能回流到提现余额校验。
String msxGasFeeDecimal({
  required BigInt gasLimit,
  required BigInt gasPrice,
  required int decimals,
}) {
  if (gasLimit.isNegative || gasPrice.isNegative) {
    throw const FormatException('Negative gas parameters');
  }
  _checkDecimals(decimals);
  final divisor = Decimal.fromBigInt(BigInt.from(10).pow(decimals));
  return (Decimal.fromBigInt(gasLimit * gasPrice) / divisor)
      .toDecimal()
      .toString();
}

/// 提交边界拒绝负数、超精度和 uint256 溢出，不把不足一个最小单位的金额舍入成交易。
BigInt msxMoneyToBaseUnits(String amount, int decimals) {
  _checkDecimals(decimals);
  final value = msxMoneyDecimal(amount);
  if (value == null || value < Decimal.zero) {
    throw const FormatException('Invalid transaction amount');
  }
  final scaled = value * Decimal.fromBigInt(BigInt.from(10).pow(decimals));
  final units = scaled.toBigInt();
  if (Decimal.fromBigInt(units) != scaled || units >= (BigInt.one << 256)) {
    throw const FormatException(
        'Transaction amount exceeds protocol precision');
  }
  return units;
}

void _checkDecimals(int decimals) {
  if (decimals < 0 || decimals > 255) {
    throw const FormatException('Invalid token decimals');
  }
}

/// 有理数在最终展示边界才取整；避免除法先转 double 导致费率或比例边界失真。
String? msxMoneyRatioFixed(String numerator, String denominator,
    {int digits = 2, bool ceiling = false}) {
  final first = msxMoneyDecimal(numerator);
  final second = msxMoneyDecimal(denominator);
  if (first == null || second == null || second == Decimal.zero) return null;
  _checkDecimals(digits);
  final ratio = first / second;
  final scaled = ratio.numerator * BigInt.from(10).pow(digits);
  var integer = scaled ~/ ratio.denominator;
  if (ceiling &&
      scaled > BigInt.zero &&
      scaled.remainder(ratio.denominator) != BigInt.zero) {
    integer += BigInt.one;
  }
  final negative = integer.isNegative ? '-' : '';
  final text = integer.abs().toString().padLeft(digits + 1, '0');
  if (digits == 0) return '$negative$text';
  final split = text.length - digits;
  return '$negative${text.substring(0, split)}.${text.substring(split)}';
}

/// 兑换率沿用截取两个非零小数位的展示规则，通过整数长除法保留极小报价。
String? msxMoneyRatioNonZeroDigits(String numerator, String denominator) {
  final first = msxMoneyDecimal(numerator);
  final second = msxMoneyDecimal(denominator);
  if (first == null ||
      second == null ||
      first <= Decimal.zero ||
      second <= Decimal.zero) {
    return null;
  }
  final ratio = first / second;
  final whole = ratio.numerator ~/ ratio.denominator;
  var remainder = ratio.numerator.remainder(ratio.denominator);
  if (remainder == BigInt.zero) return whole.toString();
  final fraction = StringBuffer();
  var nonZero = 0;
  // 限制异常报价的展示开销；超出支持范围时由调用方显示未知状态。
  for (var i = 0; i < 512 && remainder != BigInt.zero; i++) {
    remainder *= BigInt.from(10);
    final digit = remainder ~/ ratio.denominator;
    remainder = remainder.remainder(ratio.denominator);
    fraction.write(digit);
    if (digit != BigInt.zero && ++nonZero == 2) break;
  }
  if (nonZero < 2 && remainder != BigInt.zero) return null;
  return '$whole.$fraction';
}

/// 金额输入按币种精度校验，科学计数法不作为表单金额，限额比较保留全部精度。
bool msxValidMoneyInput(String input, int decimals,
    {String? minimum, String? maximum}) {
  if (decimals < 0 || decimals > 255) return false;
  final value = msxMoneyDecimal(input);
  final raw = input.trim().replaceAll(',', '');
  if (value == null ||
      value <= Decimal.zero ||
      !RegExp(r'^\d+(\.\d*)?$').hasMatch(raw)) {
    return false;
  }
  final parts = raw.split('.');
  if (parts.length > 1 && parts[1].length > decimals) return false;
  final min = minimum == null ? null : msxMoneyDecimal(minimum);
  final max = maximum == null ? null : msxMoneyDecimal(maximum);
  if (minimum != null && (min == null || value < min)) return false;
  if (maximum != null && (max == null || value > max)) return false;
  return true;
}

/// 无效金额不能被当成零余额而放行付款。
bool msxMoneyCovers(String balance, String amount) {
  final available = msxMoneyDecimal(balance);
  final requested = msxMoneyDecimal(amount);
  return available != null &&
      requested != null &&
      available >= Decimal.zero &&
      requested >= Decimal.zero &&
      available >= requested;
}

/// 充值预览同时返回限额后的本金、手续费和到账额，防止页面各自使用浮点换算。
MSXRechargePreview? msxRechargePreview(
    String input, String balance, String rate) {
  final amount = msxMoneyDecimal(input);
  final available = msxMoneyDecimal(balance);
  final feeRate = msxMoneyDecimal(rate);
  if (amount == null ||
      available == null ||
      feeRate == null ||
      amount < Decimal.zero ||
      available < Decimal.zero ||
      feeRate < Decimal.zero ||
      feeRate > Decimal.one) {
    return null;
  }
  final capped = amount > available ? available : amount;
  final fee = capped * feeRate;
  return MSXRechargePreview(capped, fee, capped - fee);
}

/// 充值计算结果只携带精确十进制值，页面不能把展示舍入反写到本金。
class MSXRechargePreview {
  final Decimal amount;
  final Decimal fee;
  final Decimal received;

  MSXRechargePreview(this.amount, this.fee, this.received);
}

/// 资产展示保留十进制输入；大额缩写也在最终展示边界截断，不走浮点除法。
String msxMoneyDisplay(String? input, {int digits = 2, bool fixed = false}) {
  final value = msxMoneyDecimal(input);
  if (value == null) return '--';
  final absolute = value.abs();
  final divisor = absolute >= Decimal.fromInt(1000000000)
      ? '1000000000'
      : absolute >= Decimal.fromInt(10000000)
          ? '1000000'
          : '1';
  final suffix = divisor == '1000000000'
      ? 'b'
      : divisor == '1000000'
          ? 'm'
          : '';
  var text = msxMoneyRatioFixed(value.toString(), divisor, digits: digits)!;
  if (!fixed && text.contains('.')) {
    text =
        text.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
  }
  final parts = text.split('.');
  parts[0] = parts[0]
      .replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]},');
  return '${parts.join('.')}$suffix';
}

/// 显示输入按配置分隔符还原为协议十进制；先验证分组，避免把小数误当千分位。
Decimal? msxMoneyInputDecimal(String input,
    {String decimalSeparator = '.', String groupingSeparator = ','}) {
  final text = input.trim();
  if (text.isEmpty ||
      decimalSeparator.isEmpty ||
      decimalSeparator == groupingSeparator) {
    return null;
  }
  final parts = text.split(decimalSeparator);
  if (parts.length > 2) return null;
  var integer = parts.first;
  var sign = '';
  if (integer.startsWith('-') || integer.startsWith('+')) {
    sign = integer[0];
    integer = integer.substring(1);
  }
  if (groupingSeparator.isNotEmpty && integer.contains(groupingSeparator)) {
    final grouping = RegExp.escape(groupingSeparator);
    if (!RegExp('^\\d{1,3}($grouping\\d{3})+\$').hasMatch(integer)) return null;
    integer = integer.replaceAll(groupingSeparator, '');
  }
  if (integer.isEmpty && parts.length == 2) integer = '0';
  if (!RegExp(r'^\d+$').hasMatch(integer)) return null;
  if (parts.length == 2 && !RegExp(r'^\d*$').hasMatch(parts[1])) return null;
  return msxMoneyDecimal(
      '$sign$integer${parts.length == 2 ? '.${parts[1]}' : ''}');
}
