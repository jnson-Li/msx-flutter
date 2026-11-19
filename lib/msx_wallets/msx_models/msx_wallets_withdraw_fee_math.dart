import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_exact_money.dart';

/// 计算提现手续费与到账量，返回 `{'f': 手续费, 'a': 到账量}`。
///
/// [inputAmountNormal] 须为已去掉千分位、小数点规范化后的金额字符串。
Map<String, String> msxCalculateWithdrawFee({
  required bool isInnerTransfer,
  required String? inputAmountNormal,
  required bool hasFeeConfig,
  required bool isEscort,
  required String? escortFee,
  required String? fee,
  required String? feeRate,
  required String? currency,
  required String? feeCurrency,
  required int? feePrecision,
  required int? withdrawPrecision,
}) {
  if (isInnerTransfer) {
    return {'f': '0', 'a': inputAmountNormal ?? '0'};
  }

  final amountText = inputAmountNormal?.trim() ?? '';
  if (!hasFeeConfig || amountText.isEmpty) {
    if (hasFeeConfig) {
      final displayFee = isEscort ? (escortFee ?? '') : (fee ?? '');
      return {'f': displayFee, 'a': ''};
    }
    return {'f': '', 'a': ''};
  }

  final value = msxMoneyDecimal(amountText);
  if (value == null) {
    return {'f': '', 'a': ''};
  }

  final feeScale = feePrecision ?? 8;
  final withdrawScale = withdrawPrecision ?? 8;
  final feeString = isEscort ? (escortFee ?? '0') : (fee ?? '0');
  final feeRateString = isEscort ? '0' : (feeRate ?? '0');

  // 手续费币种与提现币种不同：只展示固定手续费，到账量不扣费。
  if (currency != feeCurrency) {
    final fixedFee = msxMoneyDecimal(feeString) ?? Decimal.zero;
    return {
      'f': _nonNegative(fixedFee).ceil(scale: feeScale).toString(),
      'a': value.floor(scale: withdrawScale).toString(),
    };
  }

  final Decimal computedFee;
  if (isEscort) {
    computedFee = msxMoneyDecimal(escortFee ?? '0') ?? Decimal.zero;
  } else {
    final base = msxMoneyDecimal(feeString) ?? Decimal.zero;
    final rate = msxMoneyDecimal(feeRateString) ?? Decimal.zero;
    computedFee = base + value * rate;
  }

  final feeCeil = _nonNegative(computedFee).ceil(scale: feeScale);
  var arrive = value - feeCeil;
  if (arrive < Decimal.zero) {
    arrive = Decimal.zero;
  }
  return {
    'f': feeCeil.toString(),
    'a': arrive.floor(scale: withdrawScale).toString(),
  };
}

Decimal _nonNegative(Decimal value) =>
    value < Decimal.zero ? Decimal.zero : value;
