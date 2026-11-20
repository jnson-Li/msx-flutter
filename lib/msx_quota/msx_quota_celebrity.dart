import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

const String msxQuotaCelebrityListPath =
    '/ex/spot/market/public/celebrity/list';
const String msxQuotaCelebrityChartPath =
    '/ex/spot/market/public/celebrity/holdingChart';

/// 名人持仓 H5 列表页，不含语言段。
/// 调用方按当前 App 语言拼前缀，例如简体中文得到 /zh-CN/market/chance-list?hidNav=true。
/// hidNav=true 让 App 隐藏原生导航栏，由 H5 自绘头部。
const String msxQuotaCelebrityListH5Path = 'market/chance-list?hidNav=true';

/// 名人持仓 H5 详情页。id 是列表接口的名人 id，例如 42 → market/chance-details/42?hidNav=true。
String msxQuotaCelebrityDetailH5Path(int id) =>
    'market/chance-details/$id?hidNav=true';

/// 美股总览只展示前两位名人。
const int msxQuotaCelebrityPageSize = 2;

/// 列表接口的 status 过滤参数，固定传 1（只返回上线的人物）。
const int msxQuotaCelebrityListStatus = 1;

/// 卡片是 250 日收益，曲线按同样天数请求。
const int msxQuotaCelebrityChartDays = 250;

/// 名人持仓列表中的一条。总览卡片只用头像、名称和 250 日收益。
class MSXQuotaCelebrity {
  const MSXQuotaCelebrity({
    required this.id,
    required this.avatar,
    required this.name,
    required this.rate250d,
  });

  final int id;
  final String avatar;
  final String name;

  /// 250 日收益，单位是百分点，例如 64.13 表示 64.13%。缺失或非法时为 null。
  final Decimal? rate250d;

  static MSXQuotaCelebrity? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final id = _asInt(map['id']);
    if (id == null || id <= 0) {
      return null;
    }
    return MSXQuotaCelebrity(
      id: id,
      avatar: _asString(map['avatar']).trim(),
      name: _asString(map['name']).trim(),
      rate250d: Decimal.tryParse(_asString(map['rate_250d']).trim()),
    );
  }

  /// 解析分页响应的 `list`，跳过无效行并按 id 去重。
  static List<MSXQuotaCelebrity> parseList(dynamic raw) {
    if (raw == null) {
      return const [];
    }
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('celebrity list is not an object');
    }
    final rows = map['list'];
    if (rows is! List) {
      return const [];
    }
    final items = <MSXQuotaCelebrity>[];
    final seen = <int>{};
    for (final row in rows) {
      final item = tryParse(row);
      if (item != null && seen.add(item.id)) {
        items.add(item);
      }
    }
    return items;
  }
}

/// 一条收益曲线上的点。迷你图按接口返回顺序，用 change_rate 从左到右画。
class MSXQuotaCelebrityChartPoint {
  const MSXQuotaCelebrityChartPoint({
    required this.date,
    required this.changeRate,
  });

  final String date;

  /// 涨跌幅，单位是百分点。
  final Decimal changeRate;

  /// 只读 points 里的 date 和 change_rate。
  static MSXQuotaCelebrityChartPoint? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final rate = Decimal.tryParse(_asString(map['change_rate']).trim());
    if (rate == null) {
      return null;
    }
    return MSXQuotaCelebrityChartPoint(
      date: _asString(map['date']).trim(),
      changeRate: rate,
    );
  }
}

class MSXQuotaCelebrityChart {
  const MSXQuotaCelebrityChart({required this.points});

  final List<MSXQuotaCelebrityChartPoint> points;

  /// 按点序取出 change_rate。不足两个点时总览改画平线，不在这里补点。
  List<double> get spark =>
      [for (final point in points) point.changeRate.toDouble()];

  static MSXQuotaCelebrityChart parse(dynamic raw) {
    if (raw == null) {
      return const MSXQuotaCelebrityChart(points: []);
    }
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('celebrity chart is not an object');
    }
    final rows = map['points'];
    if (rows is! List) {
      return const MSXQuotaCelebrityChart(points: []);
    }
    final points = <MSXQuotaCelebrityChartPoint>[];
    for (final row in rows) {
      final point = MSXQuotaCelebrityChartPoint.tryParse(row);
      if (point != null) {
        points.add(point);
      }
    }
    return MSXQuotaCelebrityChart(points: points);
  }
}

/// 百分点格式化成带符号、两位小数的百分比。缺失时显示 `--`。
String msxQuotaCelebrityRateText(Decimal? rate) {
  if (rate == null) {
    return '--';
  }
  final text = rate.abs().round(scale: 2).toStringAsFixed(2);
  if (rate > Decimal.zero) {
    return '+$text%';
  }
  if (rate < Decimal.zero) {
    return '-$text%';
  }
  return '0.00%';
}

abstract class MSXQuotaCelebritySource {
  Future<List<MSXQuotaCelebrity>> fetchTop();

  /// 拉取一位名人 days=250 的收益曲线。
  Future<MSXQuotaCelebrityChart> fetchChart({required int id});
}

typedef MSXQuotaCelebrityGet = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

Future<dynamic> _msxQuotaCelebrityHttpGet({
  required String path,
  Map<String, dynamic>? queryParameters,
}) {
  return MSXRequest().get(path: path, queryParameters: queryParameters);
}

/// 名人持仓公开接口，不需要登录。总览固定取第一页前两条，再按每条 id 要 250 日曲线。
class MSXQuotaCelebrityRepository implements MSXQuotaCelebritySource {
  MSXQuotaCelebrityRepository({MSXQuotaCelebrityGet? get})
      : _get = get ?? _msxQuotaCelebrityHttpGet;

  final MSXQuotaCelebrityGet _get;

  @override
  Future<MSXQuotaCelebrityChart> fetchChart({required int id}) async {
    final raw = await _get(
      path: msxQuotaCelebrityChartPath,
      queryParameters: {
        'id': id,
        'days': msxQuotaCelebrityChartDays,
      },
    );
    return MSXQuotaCelebrityChart.parse(raw);
  }

  @override
  Future<List<MSXQuotaCelebrity>> fetchTop() async {
    final raw = await _get(
      path: msxQuotaCelebrityListPath,
      queryParameters: {
        'pageSize': msxQuotaCelebrityPageSize,
        'pageIndex': 1,
        'status': msxQuotaCelebrityListStatus,
      },
    );
    return MSXQuotaCelebrity.parseList(raw)
        .take(msxQuotaCelebrityPageSize)
        .toList();
  }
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

int? _asInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}

String _asString(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}
