import 'package:decimal/decimal.dart';
import 'package:flutter/widgets.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 美股总览精选宏观数据。公开接口，不需要登录，也没有 JSON Body。
const String msxQuotaMacroFeaturedPath =
    '/ex/spot/market/public/macro/featured';

/// 坐标从上到下五档，和通栏图的五条虚线对齐。
const int msxQuotaMacroTickCount = 5;

/// 总览 Tab 的顺序。接口字段名和这个顺序不同。
enum MSXQuotaMacroKind { retail, cpi, nonfarm, pce }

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

/// 画图用的坐标。刻度由数据的最小最大值均分，线和文字用同一套边界。
class MSXQuotaMacroChartData {
  const MSXQuotaMacroChartData({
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

/// 把一组月度观测换成通栏图。零售左轴是金额、右轴是环比；其余左右都是实际和预测。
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
  return MSXQuotaMacroChartData(
    leftSeries: [for (final value in left) value.toDouble()],
    rightSeries: [for (final value in right) value.toDouble()],
    leftMin: _bound(left, highest: false),
    leftMax: _bound(left, highest: true),
    rightMin: _bound(right, highest: false),
    rightMax: _bound(right, highest: true),
    leftTicks: _tickLabels(left, leftKind, style),
    rightTicks: _tickLabels(right, rightKind, style),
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

List<String> _tickLabels(
  List<Decimal> values,
  _MSXQuotaMacroValueKind kind,
  MSXQuotaMacroAmountStyle style,
) {
  if (values.isEmpty) {
    return const [];
  }
  final min = values.reduce((a, b) => a < b ? a : b);
  final max = values.reduce((a, b) => a > b ? a : b);
  final peak = min.abs() > max.abs() ? min.abs() : max.abs();
  return [
    for (var i = 0; i < msxQuotaMacroTickCount; i++)
      _format(_tickAt(min, max, i), kind, style, peak),
  ];
}

/// 第 0 档是最大值，最后一档是最小值，中间按档数均分。
Decimal _tickAt(Decimal min, Decimal max, int index) {
  if (min == max || msxQuotaMacroTickCount <= 1) {
    return max;
  }
  final steps = Decimal.fromInt(msxQuotaMacroTickCount - 1);
  final span = max - min;
  final offset = (span * Decimal.fromInt(index) / steps)
      .toDecimal(scaleOnInfinitePrecision: 16);
  return max - offset;
}

String _format(
  Decimal value,
  _MSXQuotaMacroValueKind kind,
  MSXQuotaMacroAmountStyle style,
  Decimal peak,
) {
  switch (kind) {
    case _MSXQuotaMacroValueKind.money:
      return _money(value, style, peak);
    case _MSXQuotaMacroValueKind.headcount:
      return _headcount(value, style);
    case _MSXQuotaMacroValueKind.percent:
      return '${_fixed(value)}%';
  }
}

/// 中文金额固定折成亿。其它语言按这一组的最大绝对值选 B/M/K，避免同一根轴混用单位。
String _money(Decimal value, MSXQuotaMacroAmountStyle style, Decimal peak) {
  switch (style) {
    case MSXQuotaMacroAmountStyle.simplifiedChinese:
      return '${_divided(value, 100000000)}亿';
    case MSXQuotaMacroAmountStyle.traditionalChinese:
      return '${_divided(value, 100000000)}億';
    case MSXQuotaMacroAmountStyle.compact:
      if (peak >= Decimal.fromInt(1000000000)) {
        return '${_divided(value, 1000000000)}B';
      }
      if (peak >= Decimal.fromInt(1000000)) {
        return '${_divided(value, 1000000)}M';
      }
      if (peak >= Decimal.fromInt(1000)) {
        return '${_divided(value, 1000)}K';
      }
      return _fixed(value);
  }
}

/// 非农实际和预测都是人数。中文用万，其它语言用 K。
String _headcount(Decimal value, MSXQuotaMacroAmountStyle style) {
  switch (style) {
    case MSXQuotaMacroAmountStyle.simplifiedChinese:
      return '${_divided(value, 10000)}万';
    case MSXQuotaMacroAmountStyle.traditionalChinese:
      return '${_divided(value, 10000)}萬';
    case MSXQuotaMacroAmountStyle.compact:
      return '${_divided(value, 1000)}K';
  }
}

String _divided(Decimal value, int unit) {
  final scaled =
      (value / Decimal.fromInt(unit)).toDecimal(scaleOnInfinitePrecision: 12);
  return _fixed(scaled);
}

String _fixed(Decimal value) {
  return value.round(scale: 2).toStringAsFixed(2);
}

double _bound(List<Decimal> values, {required bool highest}) {
  if (values.isEmpty) {
    return 0;
  }
  final bound = values.reduce((a, b) {
    if (highest) {
      return a > b ? a : b;
    }
    return a < b ? a : b;
  });
  return bound.toDouble();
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
