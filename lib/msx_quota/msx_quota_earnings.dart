import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 财报范围。默认全部，不按自选或持仓收窄。
enum MSXQuotaEarningsScope {
  all,
  favorite,
  holding;

  String label(Lt l10n) {
    switch (this) {
      case MSXQuotaEarningsScope.all:
        return l10n.all;
      case MSXQuotaEarningsScope.favorite:
        return l10n.futures_favorites;
      case MSXQuotaEarningsScope.holding:
        return l10n.futures_position_name;
    }
  }

  /// 接口 scope。全部 ALL，自选 WATCH，持仓 POSITION。
  String get requestValue {
    switch (this) {
      case MSXQuotaEarningsScope.all:
        return 'ALL';
      case MSXQuotaEarningsScope.favorite:
        return 'WATCH';
      case MSXQuotaEarningsScope.holding:
        return 'POSITION';
    }
  }
}

/// 发布时间筛选。时间待定不属于这三项，只在「全部」里出现。
enum MSXQuotaEarningsRelease {
  all,
  preMarket,
  regular,
  afterHours;

  String label(Lt l10n) {
    switch (this) {
      case MSXQuotaEarningsRelease.all:
        return l10n.all;
      case MSXQuotaEarningsRelease.preMarket:
        return l10n.market_session_pre_market;
      case MSXQuotaEarningsRelease.regular:
        return l10n.market_session_regular;
      case MSXQuotaEarningsRelease.afterHours:
        return l10n.market_session_after_hours;
    }
  }

  /// 接口 session。全部 ALL，盘前 PRE_MARKET，盘中 REGULAR，盘后 AFTER_HOURS。
  String get requestValue {
    switch (this) {
      case MSXQuotaEarningsRelease.all:
        return 'ALL';
      case MSXQuotaEarningsRelease.preMarket:
        return 'PRE_MARKET';
      case MSXQuotaEarningsRelease.regular:
        return 'REGULAR';
      case MSXQuotaEarningsRelease.afterHours:
        return 'AFTER_HOURS';
    }
  }
}

/// 财报发布时间。盘前、盘中、盘后使用行情时段图标，时间待定只在「全部」里出现。
enum MSXQuotaEarningsSession {
  preMarket,
  regular,
  afterHours,
  pending;

  String label(Lt l10n) {
    switch (this) {
      case MSXQuotaEarningsSession.preMarket:
        return l10n.market_session_pre_market;
      case MSXQuotaEarningsSession.regular:
        return l10n.market_session_regular;
      case MSXQuotaEarningsSession.afterHours:
        return l10n.market_session_after_hours;
      case MSXQuotaEarningsSession.pending:
        return l10n.quota_earnings_time_pending;
    }
  }
}

/// 一条当日财报。字段和 `/earnings-calendar/day` 一致。
class MSXQuotaEarningsEvent {
  const MSXQuotaEarningsEvent({
    required this.displayName,
    required this.name,
    this.session,
    this.predictedRevenue,
    this.actualRevenue,
    this.watched,
    this.holding,
  });

  /// 列表主标题，例如代码 WAL。
  final String displayName;

  /// 副标题，例如公司名。
  final String name;

  /// 为空时不展示时段标签。
  final MSXQuotaEarningsSession? session;

  /// 预测营收。为空时营收行用破折号。
  final String? predictedRevenue;

  /// 实际营收。为空时营收行用破折号。
  final String? actualRevenue;

  /// 为空或 false 时不展示自选标签。
  final bool? watched;

  /// 为空或 false 时不展示持仓标签。
  final bool? holding;

  /// 主标题。没有 displayName 时退回 name。
  String get symbol {
    final title = displayName.trim();
    if (title.isNotEmpty) {
      return title;
    }
    return name.trim();
  }

  /// 和主标题不同的公司名。相同或为空时不单独占一行。
  String? get company {
    final value = name.trim();
    if (value.isEmpty || value == symbol) {
      return null;
    }
    return value;
  }

  bool get showWatched => watched == true;

  bool get showHolding => holding == true;

  static MSXQuotaEarningsEvent? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final displayName = _asText(map['displayName']);
    final name = _asText(map['name']);
    if (displayName.isEmpty && name.isEmpty) {
      return null;
    }
    return MSXQuotaEarningsEvent(
      displayName: displayName,
      name: name,
      session: _parseSession(map['session']),
      predictedRevenue: _nullableText(map['predictedRevenue']),
      actualRevenue: _nullableText(map['actualRevenue']),
      watched: _parseBool(map['watched']),
      holding: _parseBool(map['holding']),
    );
  }

  /// 结果可能是列表，或带 list / records / items 的对象。
  static List<MSXQuotaEarningsEvent> parseList(dynamic raw) {
    final rows = _asRows(raw);
    final items = <MSXQuotaEarningsEvent>[];
    for (final row in rows) {
      final item = tryParse(row);
      if (item != null) {
        items.add(item);
      }
    }
    return items;
  }
}

/// 筛选后的当日列表。超过 [limit] 时只露出前几条，总数留给查看更多。
class MSXQuotaEarningsSlice {
  const MSXQuotaEarningsSlice({
    required this.visible,
    required this.total,
  });

  final List<MSXQuotaEarningsEvent> visible;
  final int total;

  bool get hasMore => total > visible.length;
}

/// 日历页默认只露出 5 条。
const int msxQuotaEarningsPreviewLimit = 5;

const String msxQuotaEarningsMissing = '—';

/// 设计稿示例。接口接入后替换，不再把这 8 条当作真实财报。
const List<MSXQuotaEarningsEvent> msxQuotaEarningsPreview = [
  MSXQuotaEarningsEvent(
    displayName: 'WAL',
    name: '西部联盟银行',
    session: MSXQuotaEarningsSession.preMarket,
    predictedRevenue: '9.87亿',
    watched: true,
  ),
  MSXQuotaEarningsEvent(
    displayName: 'CLF',
    name: '克利夫兰克里夫斯',
    session: MSXQuotaEarningsSession.preMarket,
    predictedRevenue: '48.20亿',
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    displayName: 'STLD',
    name: '钢铁动力',
    session: MSXQuotaEarningsSession.afterHours,
    predictedRevenue: '42.36亿',
    watched: true,
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    displayName: 'FITB',
    name: '五三银行',
    session: MSXQuotaEarningsSession.preMarket,
    predictedRevenue: '22.15亿',
    actualRevenue: '22.48亿',
  ),
  MSXQuotaEarningsEvent(
    displayName: 'WRB',
    name: '伯克利保险',
    session: MSXQuotaEarningsSession.afterHours,
    watched: true,
  ),
  MSXQuotaEarningsEvent(
    displayName: 'CCK',
    name: '皇冠控股',
    session: MSXQuotaEarningsSession.afterHours,
    predictedRevenue: '31.24亿',
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    displayName: 'ZION',
    name: '锡安银行',
    session: MSXQuotaEarningsSession.pending,
    predictedRevenue: '8.12亿',
    watched: true,
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    displayName: 'WTFC',
    name: '赢信金融',
    session: MSXQuotaEarningsSession.afterHours,
    predictedRevenue: '7.36亿',
  ),
];

/// 按范围和发布时间过滤，再按上限截断。顺序保持原列表。
MSXQuotaEarningsSlice msxQuotaEarningsSlice({
  required List<MSXQuotaEarningsEvent> events,
  required MSXQuotaEarningsScope scope,
  required MSXQuotaEarningsRelease release,
  int? limit,
}) {
  final filtered = [
    for (final event in events)
      if (_matchesScope(event, scope) && _matchesRelease(event, release)) event,
  ];
  final capped = limit != null && filtered.length > limit;
  return MSXQuotaEarningsSlice(
    visible: capped ? filtered.sublist(0, limit) : filtered,
    total: filtered.length,
  );
}

bool _matchesScope(MSXQuotaEarningsEvent event, MSXQuotaEarningsScope scope) {
  switch (scope) {
    case MSXQuotaEarningsScope.all:
      return true;
    case MSXQuotaEarningsScope.favorite:
      return event.showWatched;
    case MSXQuotaEarningsScope.holding:
      return event.showHolding;
  }
}

bool _matchesRelease(
  MSXQuotaEarningsEvent event,
  MSXQuotaEarningsRelease release,
) {
  switch (release) {
    case MSXQuotaEarningsRelease.all:
      return true;
    case MSXQuotaEarningsRelease.preMarket:
      return event.session == MSXQuotaEarningsSession.preMarket;
    case MSXQuotaEarningsRelease.regular:
      return event.session == MSXQuotaEarningsSession.regular;
    case MSXQuotaEarningsRelease.afterHours:
      return event.session == MSXQuotaEarningsSession.afterHours;
  }
}

/// 日期头，例如 10/19 星期一。星期文案由调用方按当前语言传入。
String msxQuotaEarningsDayLabel(DateTime day, String weekday) {
  return '${day.month}/${day.day} $weekday';
}

String msxQuotaEarningsRevenueText(Lt l10n, MSXQuotaEarningsEvent event) {
  return l10n.quota_earnings_revenue(
    event.predictedRevenue ?? msxQuotaEarningsMissing,
    event.actualRevenue ?? msxQuotaEarningsMissing,
  );
}

/// 日历日写成接口要求的 yyyy-MM-dd，使用日期自身的年月日。
String msxQuotaEarningsStartTime(DateTime day) {
  String two(int value) => value.toString().padLeft(2, '0');
  return '${day.year}-${two(day.month)}-${two(day.day)}';
}

const String msxQuotaEarningsDayPath =
    '/ex/stock-dividend/public/earnings-calendar/day';

typedef MSXQuotaEarningsGet = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

Future<dynamic> _msxQuotaEarningsHttpGet({
  required String path,
  Map<String, dynamic>? queryParameters,
}) {
  return MSXRequest().get(path: path, queryParameters: queryParameters);
}

abstract class MSXQuotaEarningsSource {
  Future<List<MSXQuotaEarningsEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
    required MSXQuotaEarningsRelease release,
  });
}

/// 公开财报日历。日期、范围、时段都来自当前选中。
class MSXQuotaEarningsRepository implements MSXQuotaEarningsSource {
  MSXQuotaEarningsRepository({MSXQuotaEarningsGet? get})
      : _get = get ?? _msxQuotaEarningsHttpGet;

  final MSXQuotaEarningsGet _get;

  @override
  Future<List<MSXQuotaEarningsEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
    required MSXQuotaEarningsRelease release,
  }) async {
    final raw = await _get(
      path: msxQuotaEarningsDayPath,
      queryParameters: {
        'startTime': msxQuotaEarningsStartTime(day),
        'scope': scope.requestValue,
        'session': release.requestValue,
      },
    );
    return MSXQuotaEarningsEvent.parseList(raw);
  }
}

List<dynamic> _asRows(dynamic raw) {
  if (raw is List) {
    return raw;
  }
  final map = _asMap(raw);
  if (map == null) {
    return const [];
  }
  for (final key in ['list', 'records', 'items', 'rows']) {
    final rows = map[key];
    if (rows is List) {
      return rows;
    }
  }
  return const [];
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

String _asText(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString().trim();
}

String? _nullableText(dynamic value) {
  final text = _asText(value);
  if (text.isEmpty || text.toLowerCase() == 'null') {
    return null;
  }
  return text;
}

/// 只认盘前、盘中、盘后和时间待定。null 或无法识别时不展示时段。
MSXQuotaEarningsSession? _parseSession(dynamic raw) {
  if (raw == null) {
    return null;
  }
  switch (_asText(raw).toUpperCase()) {
    case 'PRE_MARKET':
      return MSXQuotaEarningsSession.preMarket;
    case 'REGULAR':
      return MSXQuotaEarningsSession.regular;
    case 'AFTER_HOURS':
      return MSXQuotaEarningsSession.afterHours;
    case 'PENDING':
    case 'UNSCHEDULED':
    case 'TBD':
      return MSXQuotaEarningsSession.pending;
    default:
      return null;
  }
}

bool? _parseBool(dynamic raw) {
  if (raw == null) {
    return null;
  }
  if (raw is bool) {
    return raw;
  }
  if (raw is num) {
    return raw != 0;
  }
  switch (_asText(raw).toLowerCase()) {
    case 'true':
    case '1':
      return true;
    case 'false':
    case '0':
      return false;
    default:
      return null;
  }
}
