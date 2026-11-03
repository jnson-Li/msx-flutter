import 'package:msx/l10n/generated/l10n.dart';
import 'package:msx/msx_quota/msx_quota_earnings.dart';

/// 一条当日分红。版式对齐财报列表，不含盘前、盘中、盘后。
class MSXQuotaDividendEvent {
  const MSXQuotaDividendEvent({
    required this.displayName,
    required this.name,
    this.predictedRevenue,
    this.actualRevenue,
    this.watched,
    this.holding,
  });

  /// 列表主标题，例如代码 WAL。
  final String displayName;

  /// 副标题，例如公司名。
  final String name;

  /// 预测营收原始数值。展示时按概况金额缩写，为空时用 `--`。
  final String? predictedRevenue;

  /// 实际营收原始数值。展示时按概况金额缩写，为空时用 `--`。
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

/// 营收行和财报列表同一套文案、缩写。空值显示 `--`。
String msxQuotaDividendRevenueText(
  Lt l10n,
  MSXQuotaDividendEvent event, {
  required bool chinese,
}) {
  return l10n.quota_earnings_revenue(
    msxQuotaEarningsAmountText(event.predictedRevenue, chinese: chinese),
    msxQuotaEarningsAmountText(event.actualRevenue, chinese: chinese),
  );
}

/// 写入手机日历的全天分红。没有盘前盘后，不按时段拆时间窗。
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
