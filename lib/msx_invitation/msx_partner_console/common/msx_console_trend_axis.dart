import 'package:decimal/decimal.dart';

/// 趋势图 Y 轴刻度：用 Decimal 计算「好看」的上限和刻度文案，避免浮点误差进入展示。
///
/// 刻度固定为 [segments] 段（默认 4 段，即 5 个刻度值）；
/// 只有绘图坐标才转换成 double，刻度文案始终来自精确值。
class MSXConsoleTrendAxis {
  MSXConsoleTrendAxis._(this.step, this.segments);

  /// 根据所有系列的原始十进制字符串计算刻度；非法值按 0 处理，全为 0 时刻度为 0~4。
  factory MSXConsoleTrendAxis.fromValues(
    Iterable<String> values, {
    int segments = 4,
  }) {
    var max = Decimal.zero;
    for (final raw in values) {
      final value = Decimal.tryParse(raw.trim());
      if (value != null && value > max) {
        max = value;
      }
    }
    if (max == Decimal.zero) {
      return MSXConsoleTrendAxis._(Decimal.one, segments);
    }
    final rawStep = (max / Decimal.fromInt(segments))
        .toDecimal(scaleOnInfinitePrecision: 12);
    return MSXConsoleTrendAxis._(niceCeil(rawStep), segments);
  }

  /// 相邻刻度的差值
  final Decimal step;
  final int segments;

  Decimal get max => step * Decimal.fromInt(segments);

  /// 从 0 到上限的刻度值
  List<Decimal> get ticks =>
      [for (var i = 0; i <= segments; i++) step * Decimal.fromInt(i)];

  /// 刻度文案，从 0 开始，例如 0、50K、100K
  List<String> get labels => ticks.map(formatCompact).toList(growable: false);

  static final Decimal _ten = Decimal.fromInt(10);
  static final Decimal _tenth = Decimal.parse('0.1');

  /// 取不小于 [value] 的 1、2、2.5、5 × 10^n 中最小的一个。
  static Decimal niceCeil(Decimal value) {
    if (value <= Decimal.zero) {
      return Decimal.one;
    }
    var magnitude = Decimal.one;
    while (magnitude * _ten <= value) {
      magnitude *= _ten;
    }
    while (magnitude > value) {
      magnitude *= _tenth;
    }
    for (final factor in ['1', '2', '2.5', '5', '10']) {
      final candidate = magnitude * Decimal.parse(factor);
      if (candidate >= value) {
        return candidate;
      }
    }
    return magnitude * _ten;
  }

  /// 紧凑格式：千用 K、百万用 M、十亿用 B，最多保留两位小数并去掉末尾 0。
  static String formatCompact(Decimal value) {
    const units = {'B': 1000000000, 'M': 1000000, 'K': 1000};
    for (final entry in units.entries) {
      final unit = Decimal.fromInt(entry.value);
      if (value >= unit) {
        return '${_trim((value / unit).toDecimal(scaleOnInfinitePrecision: 2))}'
            '${entry.key}';
      }
    }
    return _trim(value);
  }

  static String _trim(Decimal value) {
    final rounded = value.round(scale: 2);
    return rounded.toString();
  }
}
