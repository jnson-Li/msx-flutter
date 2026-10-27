import 'package:decimal/decimal.dart';

/// 限价单按成交额反算下单数量的精度计算。
class MSXSpotLimitAmountMath {
  /// 数量按交易步进向上取整，避免价格乘回数量后低于用户输入的成交额。
  static String? quantityFromQuote({
    required String quoteAmount,
    required String price,
    required int quantityScale,
    double? tickerSize,
  }) {
    final quote = Decimal.tryParse(quoteAmount);
    final priceDecimal = Decimal.tryParse(price);
    if (quote == null || priceDecimal == null || priceDecimal <= Decimal.zero) {
      return null;
    }
    if (quote <= Decimal.zero) {
      return '';
    }

    final step = _quantityStep(
      quantityScale: quantityScale,
      tickerSize: tickerSize,
    );
    final rawQuantity =
        (quote / priceDecimal).toDecimal(scaleOnInfinitePrecision: 24);
    final stepCount =
        (rawQuantity / step).toDecimal(scaleOnInfinitePrecision: 24).ceil();
    return (stepCount * step).toString();
  }

  static Decimal _quantityStep({
    required int quantityScale,
    double? tickerSize,
  }) {
    final tick = Decimal.tryParse(tickerSize?.toString() ?? '');
    if (tick != null && tick > Decimal.zero) {
      return tick;
    }
    if (quantityScale <= 0) {
      return Decimal.one;
    }
    return (Decimal.one / Decimal.fromInt(10).pow(quantityScale).toDecimal())
        .toDecimal(scaleOnInfinitePrecision: quantityScale);
  }
}
