import 'package:decimal/decimal.dart';
import 'package:rational/rational.dart';

import 'k_line_entity.dart';

class InfoWindowEntity {
  KLineEntity? kLineEntity;
  // 滑动位置的Y轴价格
  double? crossPrice;
  bool isLeft;

  /// 同一绘制数据中的前一根收盘价；仅没有前一根时回退到当前开盘价。
  final double? previousClose;

  InfoWindowEntity(
    this.kLineEntity,
    this.crossPrice, {
    this.isLeft = false,
    this.previousClose,
  });

  double? get _referencePrice => previousClose ?? kLineEntity?.open;

  /// 把行情价格转为精确十进制。价格来自接口十进制字符串，`double.toString()`
  /// 给出的最短往返表示即原始价格，因此不会引入二进制浮点误差。
  /// 非有限值返回 null，由调用方显示未知。
  static Decimal? _toDecimal(double? value) {
    if (value == null || !value.isFinite) return null;
    return Decimal.tryParse(value.toString());
  }

  /// 以十进制精确计算的涨跌额，供展示和涨跌幅复用。
  Decimal? get _priceChangeDecimal {
    final close = _toDecimal(kLineEntity?.close);
    final reference = _toDecimal(_referencePrice);
    if (close == null || reference == null) return null;
    return close - reference;
  }

  // 浮窗统一按前收计算，避免实体中旧的 change/ratio 覆盖新的展示口径。
  // 首根按自身开盘计算；非法价格显示未知，零基准仍可计算涨跌额。
  // 用 Decimal 相减，避免 double 相减出现 15.599999999998545 这类误差，
  // 被截取格式化后少 0.01。
  double? get priceChange {
    final change = _priceChangeDecimal?.toDouble();
    return (change != null && change.isFinite) ? change : null;
  }

  /// 涨跌幅以百分数返回；无有效正基准时显示未知，防止除零或无限值。
  double? get priceChangePercent {
    final change = _priceChangeDecimal;
    final reference = _toDecimal(_referencePrice);
    if (change == null || reference == null || reference <= Decimal.zero) {
      return null;
    }
    // 先按有理数精确相除再换算百分数，仅在最终输出时转为 double。
    final percent = (change / reference) * Rational.fromInt(100);
    final value = percent.toDouble();
    return value.isFinite ? value : null;
  }
}
