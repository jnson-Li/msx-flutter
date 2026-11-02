import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 美股总览三大指数概览。公开接口，不需要登录。
const String msxQuotaIndexOverviewPath =
    '/ex/spot/market/public/stockhome/index_overview';

/// 卡片走势用 1 日。服务端收到非法 range 时也会退回 1d。
const String msxQuotaIndexRange = '1d';

const String msxQuotaIndexWsPath = '/ex/spot/market/public/ws/kline';

const List<String> msxQuotaIndexStreams = [
  'I:DJI@index_ticker',
  'I:COMP@index_ticker',
  'I:SPX@index_ticker',
];

/// 总览固定这三个位置，接口顺序不同也按这个排。
const List<String> msxQuotaIndexSymbols = ['I:DJI', 'I:COMP', 'I:SPX'];

typedef MSXQuotaIndexErrorReporter = void Function(
  String message,
  StackTrace stackTrace,
);

/// 走势上的一个采样点。概览按 5 分钟一档返回，推送按同样的时间接到后面。
class MSXQuotaIndexPoint {
  const MSXQuotaIndexPoint({required this.timestamp, required this.value});

  /// 毫秒。
  final int timestamp;
  final double value;
}

/// 一条指数报价。名称用接口的 name，走势先用 trend，再接上更新的推送点。
class MSXQuotaIndexQuote {
  const MSXQuotaIndexQuote({
    required this.symbol,
    required this.name,
    required this.price,
    required this.openPrice,
    required this.changeValue,
    required this.changePercent,
    required this.updatedAt,
    required this.points,
  });

  final String symbol;
  final String name;
  final Decimal? price;
  final Decimal? openPrice;
  final Decimal? changeValue;

  /// 涨跌幅，单位是百分点。-0.07 表示 -0.07%。
  final Decimal? changePercent;
  final int? updatedAt;

  /// 迷你走势。接口原顺序在前，更新的推送点接在后面。
  final List<MSXQuotaIndexPoint> points;

  List<double> get spark => [for (final point in points) point.value];

  /// 没有代码或点位的行丢掉，避免用 0 填出一个假报价。
  static MSXQuotaIndexQuote? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final symbol = _asString(map['symbol']).trim();
    final price = _asDecimal(map['price']);
    if (symbol.isEmpty || price == null) {
      return null;
    }
    return MSXQuotaIndexQuote(
      symbol: symbol,
      name: _asString(map['name']).trim(),
      price: price,
      openPrice: _asDecimal(map['openPrice']),
      changeValue: _asDecimal(map['changeValue']),
      changePercent: _asDecimal(map['changePercent']),
      updatedAt: _asInt(map['updatedAt']),
      points: _points(map['trend']),
    );
  }

  /// 某个位置还没有快照时，给推送垫一张空卡片。
  factory MSXQuotaIndexQuote.pending(String symbol) {
    return MSXQuotaIndexQuote(
      symbol: symbol,
      name: '',
      price: null,
      openPrice: null,
      changeValue: null,
      changePercent: null,
      updatedAt: null,
      points: const [],
    );
  }

  /// 推送只改报价。名称不动。新时间的价格接到走势后面，同一时间只改最后一个点。
  MSXQuotaIndexQuote applyTick(MSXQuotaIndexTick tick) {
    final timestamp = tick.updatedAt;
    return MSXQuotaIndexQuote(
      symbol: symbol,
      name: name,
      price: tick.price,
      openPrice: openPrice,
      changeValue: tick.changeValue ?? changeValue,
      changePercent: tick.changePercent ?? changePercent,
      updatedAt: timestamp ?? updatedAt,
      points: timestamp == null
          ? points
          : msxQuotaIndexAppendPoint(
              points,
              timestamp: timestamp,
              value: tick.price.toDouble(),
            ),
    );
  }
}

class MSXQuotaIndexOverview {
  const MSXQuotaIndexOverview({required this.range, required this.quotes});

  final String range;
  final List<MSXQuotaIndexQuote> quotes;

  /// 解析解包后的 data。list 缺失时当成空列表，整个响应不是对象则抛出。
  static MSXQuotaIndexOverview parse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('index overview is not an object');
    }
    final rows = map['list'];
    final quotes = <MSXQuotaIndexQuote>[];
    if (rows is List) {
      for (final row in rows) {
        final quote = MSXQuotaIndexQuote.tryParse(row);
        if (quote != null) {
          quotes.add(quote);
        }
      }
    }
    return MSXQuotaIndexOverview(
      range: _asString(map['range']).trim(),
      quotes: quotes,
    );
  }
}

/// 按道琼斯、纳斯达克、标普 500 占三个位置。多余代码丢掉，重复代码留第一条。
List<MSXQuotaIndexQuote?> msxQuotaIndexPlace(MSXQuotaIndexOverview overview) {
  final bySymbol = <String, MSXQuotaIndexQuote>{};
  for (final quote in overview.quotes) {
    if (!msxQuotaIndexSymbols.contains(quote.symbol)) {
      continue;
    }
    bySymbol.putIfAbsent(quote.symbol, () => quote);
  }
  return [for (final symbol in msxQuotaIndexSymbols) bySymbol[symbol]];
}

/// 把一条推送叠到当前卡片上。更旧的 updatedAt 直接忽略。
MSXQuotaIndexQuote msxQuotaIndexMergeTick(
  MSXQuotaIndexQuote? current,
  MSXQuotaIndexTick tick,
) {
  final base = current ?? MSXQuotaIndexQuote.pending(tick.symbol);
  if (base.symbol != tick.symbol) {
    return base;
  }
  if (tick.updatedAt != null &&
      base.updatedAt != null &&
      tick.updatedAt! < base.updatedAt!) {
    return base;
  }
  return base.applyTick(tick);
}

/// 概览快照和已经显示的推送合成一张卡。名称用快照，更新的推送点接在快照走势后面。
MSXQuotaIndexQuote? msxQuotaIndexPreferSnapshot(
  MSXQuotaIndexQuote? live,
  MSXQuotaIndexQuote? snapshot,
) {
  if (snapshot == null) {
    return live;
  }
  if (live == null || live.price == null || live.symbol != snapshot.symbol) {
    return snapshot;
  }
  final liveIsNewer = live.updatedAt != null &&
      (snapshot.updatedAt == null || live.updatedAt! > snapshot.updatedAt!);
  if (!liveIsNewer) {
    return snapshot;
  }
  return MSXQuotaIndexQuote(
    symbol: snapshot.symbol,
    name: snapshot.name,
    price: live.price,
    openPrice: snapshot.openPrice,
    changeValue: live.changeValue ?? snapshot.changeValue,
    changePercent: live.changePercent ?? snapshot.changePercent,
    updatedAt: live.updatedAt,
    points: msxQuotaIndexExtend(snapshot.points, live.points),
  );
}

/// 同一毫秒只改最后一个点，更晚的价格接到序列后面。更早的时间不动。
List<MSXQuotaIndexPoint> msxQuotaIndexAppendPoint(
  List<MSXQuotaIndexPoint> points, {
  required int timestamp,
  required double value,
}) {
  if (points.isEmpty) {
    return [MSXQuotaIndexPoint(timestamp: timestamp, value: value)];
  }
  final last = points.last;
  if (timestamp < last.timestamp) {
    return points;
  }
  final point = MSXQuotaIndexPoint(timestamp: timestamp, value: value);
  if (timestamp == last.timestamp) {
    if (last.value == value) {
      return points;
    }
    return [...points.sublist(0, points.length - 1), point];
  }
  return [...points, point];
}

/// 把已经接到后面的推送点，按时间补到新的概览走势上。
List<MSXQuotaIndexPoint> msxQuotaIndexExtend(
  List<MSXQuotaIndexPoint> base,
  List<MSXQuotaIndexPoint> incoming,
) {
  var points = base;
  for (final point in incoming) {
    points = msxQuotaIndexAppendPoint(
      points,
      timestamp: point.timestamp,
      value: point.value,
    );
  }
  return points;
}

/// 一条 index_ticker。订阅确认和心跳不产生报价。
class MSXQuotaIndexTick {
  const MSXQuotaIndexTick({
    required this.symbol,
    required this.name,
    required this.price,
    required this.changeValue,
    required this.changePercent,
    required this.updatedAt,
  });

  final String symbol;
  final String name;
  final Decimal price;
  final Decimal? changeValue;
  final Decimal? changePercent;
  final int? updatedAt;

  /// 首包没有顶层 symbol，实时包没有 type/message。两种都从 event 和 data 读。
  static MSXQuotaIndexTick? tryParseMessage(Map<String, dynamic> message) {
    if (message['event'] != 'index_ticker') {
      return null;
    }
    final data = _asMap(message['data']);
    if (data == null) {
      return null;
    }
    final nested = _asString(data['symbol']).trim();
    final symbol =
        nested.isEmpty ? _asString(message['symbol']).trim() : nested;
    final price = _asDecimal(data['price']);
    if (symbol.isEmpty || price == null) {
      return null;
    }
    return MSXQuotaIndexTick(
      symbol: symbol,
      name: _asString(data['name']).trim(),
      price: price,
      changeValue: _asDecimal(data['changeValue']),
      changePercent: _asDecimal(data['changePercent']),
      updatedAt: _asInt(data['updatedAt']),
    );
  }
}

abstract class MSXQuotaIndexSocket {
  Stream<MSXQuotaIndexTick> get ticks;

  Future<void> start();

  Future<void> stop();
}

/// 注入了概览、但没注入行情连接时使用，避免测试去握手。
class MSXQuotaIndexNoopSocket implements MSXQuotaIndexSocket {
  const MSXQuotaIndexNoopSocket();

  @override
  Stream<MSXQuotaIndexTick> get ticks =>
      const Stream<MSXQuotaIndexTick>.empty();

  @override
  Future<void> start() async {}

  @override
  Future<void> stop() async {}
}

/// 点位显示成千分位、两位小数。没有点位时是 `--`。
String msxQuotaIndexPriceText(Decimal? price) {
  if (price == null) {
    return '--';
  }
  return price.toString().toDecimalString(
            minDigits: 2,
            scale: 2,
            mode: MSXRoundingMode.round,
          ) ??
      '--';
}

abstract class MSXQuotaIndexSource {
  Future<MSXQuotaIndexOverview> fetchOverview();
}

typedef MSXQuotaIndexGet = Future<dynamic> Function({
  required String path,
  Map<String, dynamic>? queryParameters,
});

Future<dynamic> _msxQuotaIndexHttpGet({
  required String path,
  Map<String, dynamic>? queryParameters,
}) {
  return MSXRequest().get(path: path, queryParameters: queryParameters);
}

/// 三大指数公开概览。语言沿用请求层已有的 my-stonks-lang。
class MSXQuotaIndexRepository implements MSXQuotaIndexSource {
  MSXQuotaIndexRepository({MSXQuotaIndexGet? get})
      : _get = get ?? _msxQuotaIndexHttpGet;

  final MSXQuotaIndexGet _get;

  @override
  Future<MSXQuotaIndexOverview> fetchOverview() async {
    final raw = await _get(
      path: msxQuotaIndexOverviewPath,
      queryParameters: const {'range': msxQuotaIndexRange},
    );
    return MSXQuotaIndexOverview.parse(raw);
  }
}

List<MSXQuotaIndexPoint> _points(dynamic raw) {
  if (raw is! List) {
    return const [];
  }
  final points = <MSXQuotaIndexPoint>[];
  for (final point in raw) {
    final map = _asMap(point);
    if (map == null) {
      continue;
    }
    final value = _asDecimal(map['value']);
    final timestamp = _asInt(map['timestamp']);
    if (value == null || timestamp == null) {
      continue;
    }
    points.add(MSXQuotaIndexPoint(
      timestamp: timestamp,
      value: value.toDouble(),
    ));
  }
  return points;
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

Decimal? _asDecimal(dynamic value) {
  if (value is Decimal) {
    return value;
  }
  if (value is int) {
    return Decimal.fromInt(value);
  }
  if (value is String) {
    return Decimal.tryParse(value.trim());
  }
  if (value is num) {
    return Decimal.tryParse(value.toString());
  }
  return null;
}

String _asString(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}
