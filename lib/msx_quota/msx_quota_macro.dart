import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 美股总览精选宏观数据。公开接口，不需要登录，也没有 JSON Body。
const String msxQuotaMacroFeaturedPath =
    '/ex/spot/market/public/macro/featured';

/// 总览 Tab 的顺序，也是默认选中项。接口字段名和这个顺序不同。
enum MSXQuotaMacroKind { cpi, nonfarm, pce, retail }

/// 坐标数值的展示口径。中文金额用亿，人数用万；其它语言用 B/K。
enum MSXQuotaMacroAmountStyle {
  simplifiedChinese,
  traditionalChinese,
  compact,
}

/// 一条月度观测。左右两条线必须来自同一行，避免日期错位。
class MSXQuotaMacroPoint {
  const MSXQuotaMacroPoint({
    required this.date,
    required this.left,
    required this.right,
  });

  /// 接口日期，线上是 `YYYY-MM`。
  final String date;

  /// 零售销售是销售额；CPI、PCE、非农是 `previous_amout`（实际数）。
  final Decimal left;

  /// 零售销售是环比；另外三项是 `forecast_amout`（预测）。
  final Decimal right;
}

/// 四组精选宏观。某一组缺失或不是数组时，只让这一组为空。
class MSXQuotaMacroGroup {
  const MSXQuotaMacroGroup({
    required this.retail,
    required this.cpi,
    required this.nonfarm,
    required this.pce,
  });

  final List<MSXQuotaMacroPoint> retail;
  final List<MSXQuotaMacroPoint> cpi;
  final List<MSXQuotaMacroPoint> nonfarm;
  final List<MSXQuotaMacroPoint> pce;

  List<MSXQuotaMacroPoint> series(MSXQuotaMacroKind kind) {
    switch (kind) {
      case MSXQuotaMacroKind.retail:
        return retail;
      case MSXQuotaMacroKind.cpi:
        return cpi;
      case MSXQuotaMacroKind.nonfarm:
        return nonfarm;
      case MSXQuotaMacroKind.pce:
        return pce;
    }
  }

  /// `raw` 是响应里的 `data`。请求层已经剥掉 code 和 msg。
  static MSXQuotaMacroGroup parse(dynamic raw) {
    if (raw == null) {
      return const MSXQuotaMacroGroup(
        retail: [],
        cpi: [],
        nonfarm: [],
        pce: [],
      );
    }
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('macro featured is not an object');
    }
    return MSXQuotaMacroGroup(
      retail: _points(
        map['us_retail_sales'],
        leftKey: 'retail_sales',
        rightKey: 'mom',
      ),
      cpi: _points(
        map['cpi'],
        leftKey: 'previous_amout',
        rightKey: 'forecast_amout',
      ),
      nonfarm: _points(
        map['us_non_farm'],
        leftKey: 'previous_amout',
        rightKey: 'forecast_amout',
      ),
      pce: _points(
        map['pce'],
        leftKey: 'previous_amout',
        rightKey: 'forecast_amout',
      ),
    );
  }
}

/// 按住曲线时弹窗里的一行数据。文字已按展示单位换算，保留两位小数。
/// [left]、[right] 为空表示该点这条线没有数据（如 PCE 为 0），弹窗不显示该行。
class MSXQuotaMacroTip {
  const MSXQuotaMacroTip({required this.date, this.left, this.right});

  final String date;
  final String? left;
  final String? right;
}

/// 画图用的坐标。纵轴是包住数据的均匀刻度，线和文字用同一套边界。
class MSXQuotaMacroChartData {
  const MSXQuotaMacroChartData({
    this.tips = const [],
    required this.leftSeries,
    required this.rightSeries,
    required this.leftMin,
    required this.leftMax,
    required this.rightMin,
    required this.rightMax,
    required this.leftTicks,
    required this.rightTicks,
    required this.marks,
  });

  final List<double> leftSeries;
  final List<double> rightSeries;

  /// 与 [leftSeries] 下标一一对应的弹窗文案。
  final List<MSXQuotaMacroTip> tips;

  /// 纵轴边界，已经扩到均匀刻度的上下两端，只给折线定位。
  final double leftMin;
  final double leftMax;
  final double rightMin;
  final double rightMax;
  final List<String> leftTicks;
  final List<String> rightTicks;

  /// 横轴首、中、尾。年份不重复时只写年份，否则保留 `YYYY-MM`。
  final List<String> marks;
}

enum _MSXQuotaMacroValueKind { money, headcount, percent }

MSXQuotaMacroAmountStyle msxQuotaMacroAmountStyle(Locale locale) {
  if (locale.languageCode == 'zh') {
    final country = locale.countryCode?.toUpperCase();
    if (country == 'TW' || country == 'HK' || country == 'MO') {
      return MSXQuotaMacroAmountStyle.traditionalChinese;
    }
    return MSXQuotaMacroAmountStyle.simplifiedChinese;
  }
  return MSXQuotaMacroAmountStyle.compact;
}

/// 把一组月度观测换成通栏图。零售左轴是金额、右轴是环比。
/// CPI、非农、PCE 的实际和预测单位相同，两条线共用左轴，不画右轴。
MSXQuotaMacroChartData msxQuotaMacroChartData({
  required List<MSXQuotaMacroPoint> points,
  required MSXQuotaMacroKind kind,
  required MSXQuotaMacroAmountStyle style,
}) {
  final leftKind = kind == MSXQuotaMacroKind.retail
      ? _MSXQuotaMacroValueKind.money
      : kind == MSXQuotaMacroKind.nonfarm
          ? _MSXQuotaMacroValueKind.headcount
          : _MSXQuotaMacroValueKind.percent;
  final rightKind = kind == MSXQuotaMacroKind.retail
      ? _MSXQuotaMacroValueKind.percent
      : leftKind;
  final left = [for (final point in points) point.left];
  final right = [for (final point in points) point.right];
  final shareLeftAxis = kind != MSXQuotaMacroKind.retail;
  final axisValues = shareLeftAxis ? [...left, ...right] : left;
  final axisUnit = _unit(axisValues, leftKind, style);
  final axisScale = _integerScale(axisValues, axisUnit);
  final rightUnit = _unit(right, rightKind, style);
  final rightScale =
      shareLeftAxis ? axisScale : _integerScale(right, rightUnit);
  // 弹窗文案：用与纵轴相同的单位换算，保留原始精度后再舍入到两位小数。
  // CPI、PCE 的弹窗数值带正负号；零售、非农保持原样。
  final signedTip =
      kind == MSXQuotaMacroKind.cpi || kind == MSXQuotaMacroKind.pce;
  // CPI、非农、PCE 的右侧数据是预测值：预测为 0 视为暂无预测，
  // 曲线该点不绘制、弹窗不显示该行。零售的右侧是环比，0 是有效值，不隐藏。
  final hideZeroForecast = kind != MSXQuotaMacroKind.retail;
  final tips = [
    for (final point in points)
      MSXQuotaMacroTip(
        date: point.date,
        left: kind == MSXQuotaMacroKind.pce && point.left == Decimal.zero
            ? null
            : _tipText(point.left, axisUnit, plusSign: signedTip),
        right: hideZeroForecast && point.right == Decimal.zero
            ? null
            : _tipText(
                point.right,
                shareLeftAxis ? axisUnit : rightUnit,
                plusSign: signedTip,
              ),
      ),
  ];
  return MSXQuotaMacroChartData(
    tips: tips,
    // PCE 为 0 的观测视为无数据，用 NaN 占位，折线在该点不绘制。
    leftSeries: [
      for (final value in left)
        kind == MSXQuotaMacroKind.pce && value == Decimal.zero
            ? double.nan
            : value.toDouble(),
    ],
    rightSeries: [
      for (final value in right)
        hideZeroForecast && value == Decimal.zero
            ? double.nan
            : value.toDouble(),
    ],
    leftMin: axisScale.min.toDouble(),
    leftMax: axisScale.max.toDouble(),
    rightMin: rightScale.min.toDouble(),
    rightMax: rightScale.max.toDouble(),
    // CPI、PCE 的百分比刻度正数带 `+`；零售右轴的环比不带。
    leftTicks: _tickLabels(
      axisScale,
      axisUnit.suffix,
      plusSign: leftKind == _MSXQuotaMacroValueKind.percent && shareLeftAxis,
    ),
    rightTicks:
        shareLeftAxis ? const [] : _tickLabels(rightScale, rightUnit.suffix),
    marks: _marks([for (final point in points) point.date]),
  );
}

abstract class MSXQuotaMacroSource {
  Future<MSXQuotaMacroGroup> fetchFeatured();
}

typedef MSXQuotaMacroPost = Future<dynamic> Function({required String path});

Future<dynamic> _msxQuotaMacroHttpPost({required String path}) {
  return MSXRequest().post(path: path);
}

/// 精选宏观公开接口。语言沿用请求层已有的 my-stonks-lang，不另传 body。
class MSXQuotaMacroRepository implements MSXQuotaMacroSource {
  MSXQuotaMacroRepository({MSXQuotaMacroPost? post})
      : _post = post ?? _msxQuotaMacroHttpPost;

  final MSXQuotaMacroPost _post;

  @override
  Future<MSXQuotaMacroGroup> fetchFeatured() async {
    final raw = await _post(path: msxQuotaMacroFeaturedPath);
    return MSXQuotaMacroGroup.parse(raw);
  }
}

/// 跳过缺数字或没日期的行，同一月份只留第一条，再按日期从早到晚排。
List<MSXQuotaMacroPoint> _points(
  dynamic raw, {
  required String leftKey,
  required String rightKey,
}) {
  if (raw is! List) {
    return const [];
  }
  final byDate = <String, MSXQuotaMacroPoint>{};
  for (final row in raw) {
    final map = _asMap(row);
    if (map == null) {
      continue;
    }
    final date = _asString(map['date']).trim();
    if (date.isEmpty || byDate.containsKey(date)) {
      continue;
    }
    final left = _asDecimal(map[leftKey]);
    final right = _asDecimal(map[rightKey]);
    if (left == null || right == null) {
      continue;
    }
    byDate[date] = MSXQuotaMacroPoint(date: date, left: left, right: right);
  }
  final dates = byDate.keys.toList()..sort();
  return [for (final date in dates) byDate[date]!];
}

/// 一组纵轴。刻度是展示单位上的整数，最小最大值是换回原始单位后的首尾两档。
class _MSXQuotaMacroScale {
  const _MSXQuotaMacroScale({
    required this.min,
    required this.max,
    required this.ticks,
  });

  final Decimal min;
  final Decimal max;

  /// 从上到下的展示整数，还没拼单位。
  final List<Decimal> ticks;
}

/// 纵轴展示单位。原始值除以 [divisor] 后得到轴上的整数。
class _MSXQuotaMacroUnit {
  const _MSXQuotaMacroUnit(this.divisor, this.suffix);

  final Decimal divisor;
  final String suffix;
}

/// 刻度文字。[plusSign] 为真时正数前面带 `+`，0 和负数不带。
List<String> _tickLabels(
  _MSXQuotaMacroScale scale,
  String suffix, {
  bool plusSign = false,
}) {
  return [
    for (final tick in scale.ticks)
      '${plusSign && tick > Decimal.zero ? '+' : ''}'
          '${_integerText(tick)}$suffix',
  ];
}

_MSXQuotaMacroUnit _unit(
  List<Decimal> values,
  _MSXQuotaMacroValueKind kind,
  MSXQuotaMacroAmountStyle style,
) {
  switch (kind) {
    case _MSXQuotaMacroValueKind.money:
      return _moneyUnit(values, style);
    case _MSXQuotaMacroValueKind.headcount:
      return _headcountUnit(style);
    case _MSXQuotaMacroValueKind.percent:
      return _MSXQuotaMacroUnit(Decimal.one, '%');
  }
}

/// 中文金额固定用亿。其它语言按这一组的最大绝对值选 B/M/K，避免同一根轴混用单位。
_MSXQuotaMacroUnit _moneyUnit(
  List<Decimal> values,
  MSXQuotaMacroAmountStyle style,
) {
  switch (style) {
    case MSXQuotaMacroAmountStyle.simplifiedChinese:
      return _MSXQuotaMacroUnit(Decimal.fromInt(100000000), '亿');
    case MSXQuotaMacroAmountStyle.traditionalChinese:
      return _MSXQuotaMacroUnit(Decimal.fromInt(100000000), '億');
    case MSXQuotaMacroAmountStyle.compact:
      final peak = _peak(values);
      if (peak >= Decimal.fromInt(1000000000)) {
        return _MSXQuotaMacroUnit(Decimal.fromInt(1000000000), 'B');
      }
      if (peak >= Decimal.fromInt(1000000)) {
        return _MSXQuotaMacroUnit(Decimal.fromInt(1000000), 'M');
      }
      if (peak >= Decimal.fromInt(1000)) {
        return _MSXQuotaMacroUnit(Decimal.fromInt(1000), 'K');
      }
      return _MSXQuotaMacroUnit(Decimal.one, '');
  }
}

/// 非农实际和预测都是人数。所有语言统一用缩写 K（千）。
_MSXQuotaMacroUnit _headcountUnit(MSXQuotaMacroAmountStyle style) {
  return _MSXQuotaMacroUnit(Decimal.fromInt(1000), 'K');
}

Decimal _peak(List<Decimal> values) {
  var peak = Decimal.zero;
  for (final value in values) {
    final absValue = value.abs();
    if (absValue > peak) {
      peak = absValue;
    }
  }
  return peak;
}

/// 纵轴刻度，参照设计稿动态分配：先换成展示单位，步长取整数的 1/2/5×10^n，
/// 刻度一般 4~6 段；数据贴着上下沿时多留一档，折线不会压在最上、最下的虚线上。
/// 左右两根轴各自分档，刻度个数可以不同。
_MSXQuotaMacroScale _integerScale(
  List<Decimal> values,
  _MSXQuotaMacroUnit unit,
) {
  if (values.isEmpty || unit.divisor <= Decimal.zero) {
    return _MSXQuotaMacroScale(
      min: Decimal.zero,
      max: Decimal.zero,
      ticks: const [],
    );
  }
  var min = _display(values.first, unit.divisor);
  var max = min;
  for (final value in values.skip(1)) {
    final display = _display(value, unit.divisor);
    if (display < min) {
      min = display;
    }
    if (display > max) {
      max = display;
    }
  }
  final bounds = _axisBounds(min, max);
  return _MSXQuotaMacroScale(
    min: bounds.min * unit.divisor,
    max: bounds.max * unit.divisor,
    ticks: [
      for (var index = 0; index <= bounds.intervals; index++)
        bounds.max - bounds.step * Decimal.fromInt(index),
    ],
  );
}

/// 展示单位上的轴范围：[min, max] 是首尾刻度，步长是相邻刻度的差。
class _MSXQuotaMacroBounds {
  const _MSXQuotaMacroBounds(this.min, this.max, this.step, this.intervals);

  final Decimal min;
  final Decimal max;
  final Decimal step;
  final int intervals;
}

/// 纵轴最少、最多的刻度段数。
const int _msxQuotaMacroMinIntervals = 4;
const int _msxQuotaMacroMaxIntervals = 6;

/// 弹窗数值：换算到展示单位，四舍五入保留两位小数，如 `5092.82亿`、`-0.64%`。
/// [plusSign] 为真时正数前面带 `+`（CPI、PCE 用），负数自带 `-`，0 不带符号。
String _tipText(
  Decimal value,
  _MSXQuotaMacroUnit unit, {
  bool plusSign = false,
}) {
  final rounded = _display(value, unit.divisor).round(scale: 2);
  final text = rounded.toStringAsFixed(2);
  final sign = plusSign && rounded > Decimal.zero ? '+' : '';
  return '$sign$text${unit.suffix}';
}

Decimal _display(Decimal value, Decimal divisor) {
  return (value / divisor).toDecimal(scaleOnInfinitePrecision: 16);
}

/// 从小到大试 1/2/5×10^n 的整数步长，取第一个能把数据放进 6 段以内的。
/// - 最小值离下沿不到 1/4 档、最大值离上沿不到 1/10 档时，各多留一档。
/// - 段数不足 4 时交替向上、向下补档；非负数据不往 0 以下补。
_MSXQuotaMacroBounds _axisBounds(Decimal min, Decimal max) {
  final quarter = Decimal.parse('0.25');
  final tenth = Decimal.parse('0.1');
  _MSXQuotaMacroBounds? widest;
  for (var exponent = 0; exponent <= 24; exponent++) {
    for (final fraction in const [1, 2, 5]) {
      final step = Decimal.fromInt(fraction) * _pow10(exponent);
      var lower = (min / step).toDecimal(scaleOnInfinitePrecision: 28).floor();
      var upper = (max / step).toDecimal(scaleOnInfinitePrecision: 28).ceil();
      if (min - lower * step < step * quarter) {
        lower -= Decimal.one;
      }
      if (upper * step - max < step * tenth) {
        upper += Decimal.one;
      }
      var intervals = (upper - lower).toBigInt().toInt();
      widest = _MSXQuotaMacroBounds(
        lower * step,
        upper * step,
        step,
        intervals,
      );
      if (intervals > _msxQuotaMacroMaxIntervals) {
        continue;
      }
      var growTop = true;
      while (intervals < _msxQuotaMacroMinIntervals) {
        final canGrowBottom = lower > Decimal.zero || min < Decimal.zero;
        if (growTop || !canGrowBottom) {
          upper += Decimal.one;
        } else {
          lower -= Decimal.one;
        }
        growTop = !growTop;
        intervals++;
      }
      return _MSXQuotaMacroBounds(
        lower * step,
        upper * step,
        step,
        intervals,
      );
    }
  }
  return widest ?? _MSXQuotaMacroBounds(min, max, Decimal.one, 1);
}

Decimal _pow10(int exponent) {
  final ten = Decimal.fromInt(10);
  var value = Decimal.one;
  if (exponent >= 0) {
    for (var i = 0; i < exponent; i++) {
      value *= ten;
    }
    return value;
  }
  final tenth = Decimal.parse('0.1');
  for (var i = 0; i > exponent; i--) {
    value *= tenth;
  }
  return value;
}

String _integerText(Decimal value) {
  final text = value.round(scale: 0).toString();
  final dot = text.indexOf('.');
  if (dot < 0) {
    return text;
  }
  return text.substring(0, dot);
}

List<String> _marks(List<String> dates) {
  if (dates.isEmpty) {
    return const [];
  }
  final indexes = <int>{0, dates.length ~/ 2, dates.length - 1}.toList()
    ..sort();
  final labels = [for (final index in indexes) dates[index]];
  final years = labels.map(_year).toList();
  if (years.toSet().length == years.length) {
    return years;
  }
  return labels;
}

String _year(String date) {
  if (date.length >= 4 && int.tryParse(date.substring(0, 4)) != null) {
    return date.substring(0, 4);
  }
  return date;
}

Map<String, dynamic>? _asMap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  return null;
}

String _asString(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}

Decimal? _asDecimal(dynamic value) {
  if (value is Decimal) {
    return value;
  }
  if (value is int) {
    return Decimal.fromInt(value);
  }
  if (value is String) {
    final text = value.trim();
    if (text.isEmpty) {
      return null;
    }
    return Decimal.tryParse(text);
  }
  if (value is num) {
    final parsed = Decimal.tryParse(value.toString());
    if (parsed != null) {
      return parsed;
    }
    return Decimal.tryParse(value.toStringAsFixed(8));
  }
  return null;
}
