import 'package:msx/l10n/generated/l10n.dart';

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

/// 一条当日财报。营收文案由接口格式化好再传入，缺失时为空。
class MSXQuotaEarningsEvent {
  const MSXQuotaEarningsEvent({
    required this.symbol,
    required this.company,
    required this.session,
    this.forecast,
    this.actual,
    this.favorite = false,
    this.holding = false,
  });

  final String symbol;
  final String company;
  final MSXQuotaEarningsSession session;

  /// 已带单位的预测营收，例如 9.87亿。
  final String? forecast;

  /// 已带单位的实际营收。
  final String? actual;
  final bool favorite;
  final bool holding;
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
    symbol: 'WAL',
    company: '西部联盟银行',
    session: MSXQuotaEarningsSession.preMarket,
    forecast: '9.87亿',
    favorite: true,
  ),
  MSXQuotaEarningsEvent(
    symbol: 'CLF',
    company: '克利夫兰克里夫斯',
    session: MSXQuotaEarningsSession.preMarket,
    forecast: '48.20亿',
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    symbol: 'STLD',
    company: '钢铁动力',
    session: MSXQuotaEarningsSession.afterHours,
    forecast: '42.36亿',
    favorite: true,
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    symbol: 'FITB',
    company: '五三银行',
    session: MSXQuotaEarningsSession.preMarket,
    forecast: '22.15亿',
    actual: '22.48亿',
  ),
  MSXQuotaEarningsEvent(
    symbol: 'WRB',
    company: '伯克利保险',
    session: MSXQuotaEarningsSession.afterHours,
    favorite: true,
  ),
  MSXQuotaEarningsEvent(
    symbol: 'CCK',
    company: '皇冠控股',
    session: MSXQuotaEarningsSession.afterHours,
    forecast: '31.24亿',
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    symbol: 'ZION',
    company: '锡安银行',
    session: MSXQuotaEarningsSession.pending,
    forecast: '8.12亿',
    favorite: true,
    holding: true,
  ),
  MSXQuotaEarningsEvent(
    symbol: 'WTFC',
    company: '赢信金融',
    session: MSXQuotaEarningsSession.afterHours,
    forecast: '7.36亿',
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
      return event.favorite;
    case MSXQuotaEarningsScope.holding:
      return event.holding;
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
    event.forecast ?? msxQuotaEarningsMissing,
    event.actual ?? msxQuotaEarningsMissing,
  );
}
