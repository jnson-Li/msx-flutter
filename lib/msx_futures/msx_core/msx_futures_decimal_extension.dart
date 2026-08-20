import 'package:dartx/dartx.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';

extension MSXDecimalEx on Decimal {
  /// 自定义除法运算符(使用小括号提升优先级)
  Decimal operator |(Decimal other) {
    if (other == Decimal.zero) {
      return Decimal.zero;
    }
    final value = toRational() / other.toRational();
    final d = value.toDouble();
    return Decimal.parse('$d');
  }

  String formatString({required int digits, MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    final str = toString().toDecimalString(minDigits: digits, scale: digits, mode: mode);
    return str ?? "0";
  }
  String scaleString({required int digits, MSXRoundingMode mode = MSXRoundingMode.truncate}) {
    final str = formatString(digits: digits, mode: mode).removeGroupingSeparator();
    return str ?? "0";
  }

  // ignore: unused_element
  static Decimal max(Decimal a, Decimal b) {
    return a > b ? a : b;
  }

  // ignore: unused_element
  static Decimal min(Decimal a, Decimal b) {
    return a < b ? a : b;
  }
}

extension MSXIntDecimal on int {
  Decimal get decimal => Decimal.fromInt(this);
}

extension MSXBigIntDecimal on BigInt {
  Decimal get decimal => Decimal.fromBigInt(this);
}

extension MSXDoubleDecimal on double {
  Decimal get decimal => Decimal.parse("$this");
}

extension MSXNumDecimal on num {
  Decimal get decimal => Decimal.parse("$this");
}

extension MSXStringDecimal on String {
  Decimal get decimal {
    if (isNullOrEmpty) {
      return Decimal.zero;
    }
    try {
      final s = replaceAll(",", ".");
      if (RegExp('[0-9]+(.?[0-9]*)?').hasMatch(s)) {
      return Decimal.parse(s);
    } else {
      return Decimal.zero;
    }
    } catch (e) {
      return Decimal.zero;
    }
  }
}
