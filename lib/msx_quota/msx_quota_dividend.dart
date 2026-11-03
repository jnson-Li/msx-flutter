import 'package:decimal/decimal.dart';
import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

/// 一条当日派息。字段和 `/dividend-calendar/day` 约定一致。
/// 没有盘前、盘中、盘后。watched、holding 缺省时不展示对应标签。
class MSXQuotaDividendEvent {
  const MSXQuotaDividendEvent({
    required this.displayName,
    required this.name,
    this.pair = '',
    this.watched,
    this.holding,
    this.regularDividendPerShare,
    this.specialDividendPerShare,
    this.currency,
  });

  /// 列表主标题，例如富途代码 AAPL。
  final String displayName;

  /// 公司名。接口没有时为空字符串。
  final String name;

  /// 交易对，例如 aapl_usdt。点进 K 线使用这个字段。
  final String pair;

  /// 为空或 false 时不展示自选标签。未传 user-id 时接口不返回。
  final bool? watched;

  /// 为空或 false 时不展示持仓标签。未传 user-id 和 account-id 时接口不返回。
  final bool? holding;

  /// 普通现金，每股。接口为空时不返回，展示时不补一行。
  final String? regularDividendPerShare;

  /// 特别现金，每股。接口为空时不返回，展示时不补一行。
  final String? specialDividendPerShare;

  /// 派息币种，例如 USD。为空时接口不返回。
  final String? currency;

  /// 主标题。优先用富途代码，其次公司名，最后才用交易对。
  String get symbol {
    final title = displayName.trim();
    if (title.isNotEmpty) {
      return title;
    }
    final companyName = name.trim();
    if (companyName.isNotEmpty) {
      return companyName;
    }
    return pair.trim();
  }

  /// 进入 K 线的交易对。接口给了 symbol 就用它，否则按展示代码补 `_usdt`。
  String? get spotSymbol {
    final raw = pair.trim();
    if (raw.isNotEmpty) {
      return msxQuotaEarningsRwaSpotSymbol(raw);
    }
    return msxQuotaEarningsRwaSpotSymbol(symbol);
  }

  /// 和主标题不同的公司名。相同或为空时为空。
  String? get company {
    final value = name.trim();
    if (value.isEmpty || value == symbol) {
      return null;
    }
    return value;
  }

  /// 副标题。name 没有数据时用 `--`，列表始终保留这一行。
  String get nameLabel {
    final value = name.trim();
    if (value.isEmpty) {
      return msxQuotaEarningsMissing;
    }
    return value;
  }

  bool get showWatched => watched == true;

  bool get showHolding => holding == true;

  /// 有金额时使用的币种。币种没返回时用 `--`，不默认写成 USD。
  String get currencyLabel {
    final value = currency?.trim() ?? '';
    if (value.isEmpty) {
      return msxQuotaEarningsMissing;
    }
    return value;
  }

  /// 名称下方的派息说明。只展示接口实际返回的普通现金和特别现金。
  List<String> dividendLines(Lt l10n) {
    final lines = <String>[];
    final regular = _presentAmount(regularDividendPerShare);
    if (regular != null) {
      lines.add(
        l10n.quota_dividend_per_share(
          l10n.quota_dividend_ordinary,
          regular,
          currencyLabel,
        ),
      );
    }
    final special = _presentAmount(specialDividendPerShare);
    if (special != null) {
      lines.add(
        l10n.quota_dividend_per_share(
          l10n.quota_dividend_special,
          special,
          currencyLabel,
        ),
      );
    }
    return lines;
  }

  static MSXQuotaDividendEvent? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final pair = _asText(map['symbol']);
    final displayName = _asText(map['displayName']);
    final name = _asText(map['name']);
    if (displayName.isEmpty && name.isEmpty && pair.isEmpty) {
      return null;
    }
    return MSXQuotaDividendEvent(
      displayName: displayName,
      name: name,
      pair: pair,
      watched: _parseBool(map['watched']),
      holding: _parseBool(map['holding']),
      regularDividendPerShare: _amountText(map['regularDividendPerShare']),
      specialDividendPerShare: _amountText(map['specialDividendPerShare']),
      currency: _nullableText(map['currency']),
    );
  }

  /// 结果可能是列表，或带 list / records / items 的对象。
  static List<MSXQuotaDividendEvent> parseList(dynamic raw) {
    final rows = _asRows(raw);
    final items = <MSXQuotaDividendEvent>[];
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
class MSXQuotaDividendSlice {
  const MSXQuotaDividendSlice({
    required this.visible,
    required this.total,
  });

  final List<MSXQuotaDividendEvent> visible;
  final int total;

  bool get hasMore => total > visible.length;
}

/// 日历页默认只露出 5 条，和财报日历相同。
const int msxQuotaDividendPreviewLimit = 5;

/// 按范围过滤，再按上限截断。顺序保持原列表。分红没有发布时间。
MSXQuotaDividendSlice msxQuotaDividendSlice({
  required List<MSXQuotaDividendEvent> events,
  required MSXQuotaEarningsScope scope,
  int? limit,
}) {
  final filtered = [
    for (final event in events)
      if (_matchesScope(event, scope)) event,
  ];
  final capped = limit != null && filtered.length > limit;
  return MSXQuotaDividendSlice(
    visible: capped ? filtered.sublist(0, limit) : filtered,
    total: filtered.length,
  );
}

bool _matchesScope(MSXQuotaDividendEvent event, MSXQuotaEarningsScope scope) {
  switch (scope) {
    case MSXQuotaEarningsScope.all:
      return true;
    case MSXQuotaEarningsScope.favorite:
      return event.showWatched;
    case MSXQuotaEarningsScope.holding:
      return event.showHolding;
  }
}

/// 写入手机日历的全天派息。没有盘前盘后，不按时段拆时间窗。
MSXQuotaEarningsCalendarDraft msxQuotaDividendCalendarDraft({
  required Lt l10n,
  required DateTime day,
  required MSXQuotaDividendEvent event,
}) {
  final start = DateTime(day.year, day.month, day.day);
  return MSXQuotaEarningsCalendarDraft(
    title: l10n.quota_dividend_calendar_event_title(event.symbol),
    start: start,
    end: start.add(const Duration(days: 1)),
    allDay: true,
  );
}

const String msxQuotaDividendDayPath =
    '/ex/stock-dividend/public/dividend-calendar/day';

typedef MSXQuotaDividendGet = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

Future<dynamic> _msxQuotaDividendHttpGet({
  required String path,
  Map<String, dynamic>? queryParameters,
}) {
  return MSXRequest().get(path: path, queryParameters: queryParameters);
}

abstract class MSXQuotaDividendSource {
  Future<List<MSXQuotaDividendEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
  });
}

/// 公开派息日历。调用方式和财报日历相同，只传日期和范围，不传发布时间。
class MSXQuotaDividendRepository implements MSXQuotaDividendSource {
  MSXQuotaDividendRepository({MSXQuotaDividendGet? get})
      : _get = get ?? _msxQuotaDividendHttpGet;

  final MSXQuotaDividendGet _get;

  @override
  Future<List<MSXQuotaDividendEvent>> fetchDay({
    required DateTime day,
    required MSXQuotaEarningsScope scope,
  }) async {
    final raw = await _get(
      path: msxQuotaDividendDayPath,
      queryParameters: {
        'startTime': msxQuotaEarningsStartTime(day),
        'scope': scope.requestValue,
      },
    );
    return MSXQuotaDividendEvent.parseList(raw);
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
  if (text.isEmpty) {
    return null;
  }
  return text;
}

String? _presentAmount(String? raw) {
  final value = raw?.trim() ?? '';
  if (value.isEmpty) {
    return null;
  }
  return value;
}

/// 每股金额保留接口数值。缺字段、空串和非数字都不生成展示行。
String? _amountText(dynamic value) {
  if (value == null) {
    return null;
  }
  final Decimal? amount;
  if (value is int) {
    amount = Decimal.fromInt(value);
  } else if (value is String) {
    final text = value.trim();
    amount = text.isEmpty ? null : Decimal.tryParse(text);
  } else if (value is num) {
    amount = Decimal.tryParse(value.toString()) ??
        Decimal.tryParse(value.toStringAsFixed(8));
  } else {
    amount = null;
  }
  return amount?.toString();
}

/// 缺字段或无法识别时保持为空。列表只在值为 true 时展示标签。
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
