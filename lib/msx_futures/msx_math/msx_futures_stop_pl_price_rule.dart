import 'package:decimal/decimal.dart';

/// 市价开仓和持仓的触发边界：多单止盈、空单止损在当前价之上，反之在其下。
class MSXFuturesStopPLPriceRule {
  static bool accepts({
    required Decimal trigger,
    required Decimal reference,
    required bool isBuyLong,
    required bool isProfit,
  }) {
    if (trigger <= Decimal.zero || reference <= Decimal.zero) return false;
    return isBuyLong == isProfit ? trigger > reference : trigger < reference;
  }
}
