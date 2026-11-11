import 'package:decimal/decimal.dart';

/// 后台展示格式化：全部基于原始十进制字符串和 Decimal，不经过 double。
///
/// 非法或缺失的输入统一展示为 [placeholder]，不当作 0 处理。
class MSXConsoleFormat {
  MSXConsoleFormat._();

  static const placeholder = '--';

  static Decimal? _parse(String? raw) {
    if (raw == null) {
      return null;
    }
    return Decimal.tryParse(raw.trim());
  }

  /// 金额：截断到 [scale] 位小数并补齐位数，整数部分加千分位，例如 12486.329 → 12,486.32。
  static String amount(String? raw, {int scale = 2}) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    return _group(value.truncate(scale: scale).toStringAsFixed(scale));
  }

  /// 带币种的金额，例如 12.80 USDT。
  static String amountWithUnit(String? raw, String unit, {int scale = 2}) {
    final text = amount(raw, scale: scale);
    return text == placeholder ? placeholder : '$text $unit';
  }

  /// 计数：去掉小数部分并加千分位，例如 1248632 → 1,248,632。
  static String count(String? raw) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    return _group(value.truncate().toStringAsFixed(0));
  }

  /// 比例转百分比：接口下发小数比例（0.58 表示 58%），乘 100 后截断两位小数，例如 0.58 → 58.00%。
  static String percent(String? raw, {int scale = 2}) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    final percent = (value * Decimal.fromInt(100)).truncate(scale: scale);
    return '${percent.toStringAsFixed(scale)}%';
  }

  /// 对应 Web bigFormat(value, maxScale)：截断到最多 [maxScale] 位小数，去掉末尾的 0，
  /// 整数部分加千分位，例如 12.50000009 → 12.5（maxScale 为 4）。
  static String truncated(String? raw, int maxScale) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    return _group(_plainString(value.truncate(scale: maxScale)));
  }

  /// 对应 Web thousandSeparator(value, fixed)，四舍五入并加千分位：
  /// 指定 [fixed] 时保留并补齐 [fixed] 位小数；未指定时大于 100 保留两位，否则保留原始小数位。
  static String separated(String? raw, {int? fixed}) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    final text = raw!.trim();
    final dot = text.indexOf('.');
    final originalScale = dot < 0 ? 0 : text.length - dot - 1;
    final scale = fixed ?? (value > _hundred ? 2 : originalScale);
    return _group(value.round(scale: scale).toStringAsFixed(scale));
  }

  /// 对应 Web 直接展示接口原值：不舍入、不加千分位；非法输入展示占位符。
  static String plain(String? raw) =>
      _parse(raw) == null ? placeholder : raw!.trim();

  /// 对应 Web num2Precent：比例乘 100 后四舍五入保留两位，例如 0.12345 → 12.35%。
  static String percentRounded(String? raw) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    final percent = (value * _hundred).round(scale: 2);
    return '${percent.toStringAsFixed(2)}%';
  }

  /// 对应 Web 创建邀请码的比例说明：比例乘 100 原样展示，不补零，例如 0.45 → 45%。
  static String percentPlain(String? raw) {
    final value = _parse(raw);
    if (value == null) {
      return placeholder;
    }
    return '${_plainString(value * _hundred)}%';
  }

  /// 已格式化的数值后面加单位；占位符不加单位。
  static String withUnit(String text, String unit) =>
      text == placeholder ? placeholder : '$text $unit';

  static final Decimal _hundred = Decimal.fromInt(100);

  /// Decimal 的最简十进制表示，去掉末尾多余的 0。
  static String _plainString(Decimal value) {
    final fixed = value.toStringAsFixed(value.scale);
    if (!fixed.contains('.')) {
      return fixed;
    }
    final trimmed = fixed.replaceFirst(RegExp(r'0+$'), '');
    return trimmed.endsWith('.')
        ? trimmed.substring(0, trimmed.length - 1)
        : trimmed;
  }

  /// 给定点数字符串的整数部分加千分位，保留符号和小数部分。
  static String _group(String fixed) {
    final negative = fixed.startsWith('-');
    final body = negative ? fixed.substring(1) : fixed;
    final dot = body.indexOf('.');
    final integer = dot < 0 ? body : body.substring(0, dot);
    final fraction = dot < 0 ? '' : body.substring(dot);
    final buffer = StringBuffer();
    for (var i = 0; i < integer.length; i++) {
      if (i > 0 && (integer.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(integer[i]);
    }
    final grouped = '$buffer$fraction';
    final isZero = Decimal.tryParse(body) == Decimal.zero;
    return negative && !isZero ? '-$grouped' : grouped;
  }
}
