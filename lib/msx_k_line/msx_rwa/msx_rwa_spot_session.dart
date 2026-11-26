import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';

/// RWA 现货交易时段。详情页标签和弹窗只读这条接口，不再使用 ticker 的 `ss`。
const String msxRwaSpotSessionPath =
    '/ex/spot/rwa-price/public/rwa/spot/session';

/// 停牌没有结束时间，页面停留期间按这个间隔重新请求。
const Duration rwaSpotSessionHaltedRefresh = Duration(seconds: 60);

/// 最后一段已经结束、或本次请求失败时，隔这段时间再请求，避免每秒重入。
const Duration rwaSpotSessionRetryDelay = Duration(seconds: 15);

/// 接口 `sessions` 中的一段。结束时间不含在本段内。
class MSXRwaSpotSessionWindow {
  const MSXRwaSpotSessionWindow({
    required this.session,
    required this.startAt,
    required this.endAt,
    required this.tradable,
  });

  final MSXMarketSession session;
  final DateTime startAt;
  final DateTime endAt;
  final bool tradable;
}

/// `/rwa/spot/session` 的一次快照。时间表用绝对时间，休市可以跨过周末。
class MSXRwaSpotSession {
  const MSXRwaSpotSession({
    required this.symbolId,
    required this.state,
    required this.serverTime,
    required this.receivedAtMillis,
    required this.sessions,
    this.productType,
    this.nextOpenTime,
    this.nextCloseTime,
    this.timezone,
    this.reason,
    this.source,
    this.tradingDate,
    this.canPlaceOrder = false,
    this.canCancel = false,
    this.isDst = false,
  });

  final int symbolId;
  final String? productType;

  /// PRE_MARKET / REGULAR / POST_MARKET / CLOSED / HALTED。
  final String state;
  final DateTime? nextOpenTime;
  final DateTime? nextCloseTime;
  final String? timezone;
  final String? reason;
  final String? source;

  /// 最近一个美股交易日，周末仍是上一个交易日，不是自然日。
  final String? tradingDate;
  final DateTime serverTime;
  final bool canPlaceOrder;
  final bool canCancel;
  final bool isDst;
  final List<MSXRwaSpotSessionWindow> sessions;

  /// 本地收到响应的毫秒时间，用来把 [serverTime] 往后推。
  final int receivedAtMillis;

  bool get isHalted => state.toUpperCase() == 'HALTED';

  /// 用服务器时钟校正后的当前时间。手机时间和服务器有偏差时，倒计时仍跟着服务器走。
  DateTime now([int? localNowMillis]) {
    final local = localNowMillis ?? DateTime.now().millisecondsSinceEpoch;
    final elapsed = local - receivedAtMillis;
    return serverTime.toUtc().add(Duration(milliseconds: elapsed));
  }

  /// 弹窗沿用原来的时段卡片。流动性档位接口没下发，按时段保持原有档位。
  MSXMarketSessionSchedule toSchedule() {
    return MSXMarketSessionSchedule(
      daylightSaving: isDst,
      periods: [
        for (final window in sessions)
          MSXMarketSessionPeriod(
            session: window.session,
            start: Duration.zero,
            end: Duration.zero,
            startAt: window.startAt,
            endAt: window.endAt,
            liquidity: _liquidityOf(window.session),
          ),
      ],
    );
  }

  static MSXRwaSpotSession? parse(
    dynamic result, {
    required int receivedAtMillis,
  }) {
    final json = _sessionMap(result);
    if (json == null) {
      return null;
    }
    final state = json['state']?.toString().trim() ?? '';
    if (state.isEmpty) {
      return null;
    }
    final serverTime = _dateTime(json['serverTime']) ??
        DateTime.fromMillisecondsSinceEpoch(receivedAtMillis, isUtc: true);
    return MSXRwaSpotSession(
      symbolId: _int(json['symbolId']) ?? 0,
      productType: _text(json['productType']),
      state: state,
      nextOpenTime: _dateTime(json['nextOpenTime']),
      nextCloseTime: _dateTime(json['nextCloseTime']),
      timezone: _text(json['timezone']),
      reason: _text(json['reason']),
      source: _text(json['source']),
      tradingDate: _text(json['tradingDate']),
      serverTime: serverTime.toUtc(),
      receivedAtMillis: receivedAtMillis,
      canPlaceOrder: json['canPlaceOrder'] == true,
      canCancel: json['canCancel'] == true,
      isDst: json['isDst'] == true,
      sessions: _windows(json['sessions']),
    );
  }
}

/// 拉取时刻先信 `state`。之后只沿时间表向后切，不回到更早的时段。
///
/// 停牌不在 `sessions` 里，保持停牌，直到下一次响应。
/// 当前段后面还有时段时，到 `endAt` 立刻切到下一段。
/// 已经是最后一段时，到点后继续显示这段，等下一次响应带上新交易日。
MSXMarketSession resolveRwaSpotSession(
  MSXRwaSpotSession data,
  DateTime now,
) {
  if (data.isHalted) {
    return MSXMarketSession.halted;
  }
  final window = currentRwaSpotSessionWindow(data, now);
  if (window == null) {
    return msxRwaSessionFromCode(data.state) ?? MSXMarketSession.closed;
  }
  final anchor = _anchorWindow(data);
  if (anchor != null && now.toUtc().isBefore(anchor.endAt.toUtc())) {
    return msxRwaSessionFromCode(data.state) ?? window.session;
  }
  return window.session;
}

/// 校正后的当前时刻落在哪一段。锚点之前保持锚点，锚点之后才进入后续时段。
MSXRwaSpotSessionWindow? currentRwaSpotSessionWindow(
  MSXRwaSpotSession data,
  DateTime now,
) {
  final anchor = _anchorWindow(data);
  if (anchor == null) {
    return null;
  }
  final nowUtc = now.toUtc();
  if (nowUtc.isBefore(anchor.endAt.toUtc())) {
    return anchor;
  }
  final index = data.sessions.indexOf(anchor);
  for (var i = index + 1; i < data.sessions.length; i++) {
    final window = data.sessions[i];
    if (nowUtc.isBefore(window.endAt.toUtc())) {
      return window;
    }
  }
  return data.sessions.last;
}

/// 下一次需要重新请求的时刻：停牌按固定间隔，其余取当前段结束时间。
DateTime nextRwaSpotSessionFetchAt(MSXRwaSpotSession data, DateTime now) {
  if (data.isHalted) {
    return now.toUtc().add(rwaSpotSessionHaltedRefresh);
  }
  final window = currentRwaSpotSessionWindow(data, now);
  if (window != null && now.toUtc().isBefore(window.endAt.toUtc())) {
    return window.endAt.toUtc();
  }
  return now.toUtc().add(rwaSpotSessionRetryDelay);
}

/// 用 `state` 找到本次响应所在的时段。同一代码有多段时，优先取包住服务器时间的那一段。
MSXRwaSpotSessionWindow? _anchorWindow(MSXRwaSpotSession data) {
  final target = msxRwaSessionFromCode(data.state);
  if (target == null ||
      target == MSXMarketSession.halted ||
      target == MSXMarketSession.nonTrading) {
    return null;
  }
  final server = data.serverTime.toUtc();
  MSXRwaSpotSessionWindow? fallback;
  for (final window in data.sessions) {
    if (window.session != target) {
      continue;
    }
    fallback ??= window;
    final start = window.startAt.toUtc();
    final end = window.endAt.toUtc();
    if (!server.isBefore(start) && server.isBefore(end)) {
      return window;
    }
  }
  return fallback;
}

int _liquidityOf(MSXMarketSession session) {
  switch (session) {
    case MSXMarketSession.preMarket:
      return 3;
    case MSXMarketSession.regular:
      return 4;
    case MSXMarketSession.afterHours:
      return 2;
    case MSXMarketSession.closed:
    case MSXMarketSession.halted:
    case MSXMarketSession.nonTrading:
      return 0;
  }
}

Map<String, dynamic>? _sessionMap(dynamic result) {
  if (result is! Map) {
    return null;
  }
  final json = Map<String, dynamic>.from(result);
  final nested = json['data'];
  if (json['state'] == null && nested is Map) {
    return Map<String, dynamic>.from(nested);
  }
  return json;
}

List<MSXRwaSpotSessionWindow> _windows(dynamic raw) {
  if (raw is! List) {
    return const [];
  }
  final windows = <MSXRwaSpotSessionWindow>[];
  for (final item in raw) {
    if (item is! Map) {
      continue;
    }
    final json = Map<String, dynamic>.from(item);
    final session = msxRwaSessionFromCode(json['session']?.toString());
    final start = _dateTime(json['startAt']);
    final end = _dateTime(json['endAt']);
    if (session == null ||
        session == MSXMarketSession.halted ||
        session == MSXMarketSession.nonTrading ||
        start == null ||
        end == null ||
        !end.isAfter(start)) {
      continue;
    }
    windows.add(MSXRwaSpotSessionWindow(
      session: session,
      startAt: start.toUtc(),
      endAt: end.toUtc(),
      tradable: json['tradable'] == true,
    ));
  }
  windows.sort((a, b) => a.startAt.compareTo(b.startAt));
  return windows;
}

DateTime? _dateTime(dynamic value) {
  final millis = _int(value);
  if (millis == null) {
    return null;
  }
  return DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
}

int? _int(dynamic value) {
  if (value is num) {
    return value.toInt();
  }
  final text = value?.toString() ?? '';
  if (text.isEmpty) {
    return null;
  }
  return int.tryParse(text);
}

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  return text.isEmpty ? null : text;
}
