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

  // 浮窗统一按前收计算，避免实体中旧的 change/ratio 覆盖新的展示口径。
  // 首根按自身开盘计算；非法价格显示未知，零基准仍可计算涨跌额。
  double? get priceChange {
    final close = kLineEntity?.close;
    final reference = _referencePrice;
    if (close == null ||
        reference == null ||
        !close.isFinite ||
        !reference.isFinite) {
      return null;
    }
    final change = close - reference;
    return change.isFinite ? change : null;
  }

  /// 涨跌幅以百分数返回；无有效正基准时显示未知，防止除零或无限值。
  double? get priceChangePercent {
    final change = priceChange;
    final reference = _referencePrice;
    if (change == null || reference == null || reference <= 0) return null;
    final percent = change / reference * 100;
    return percent.isFinite ? percent : null;
  }
}
