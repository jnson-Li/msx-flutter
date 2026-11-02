import 'package:decimal/decimal.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 美股总览三大指数概览。公开接口，不需要登录。
const String msxQuotaIndexOverviewPath =
    '/ex/spot/market/public/stockhome/index_overview';

/// 卡片走势用 1 日。服务端收到非法 range 时也会退回 1d。
const String msxQuotaIndexRange = '1d';

/// 总览固定这三个位置，接口顺序不同也按这个排。
const List<String> msxQuotaIndexSymbols = ['I:DJI', 'I:COMP', 'I:SPX'];

typedef MSXQuotaIndexErrorReporter = void Function(
  String message,
  StackTrace stackTrace,
);

/// 一条指数报价。名称用接口的 name，走势按 trend 原顺序。
class MSXQuotaIndexQuote {
  const MSXQuotaIndexQuote({
    required this.symbol,
    required this.name,
    required this.price,
    required this.openPrice,
    required this.changeValue,
    required this.changePercent,
    required this.updatedAt,
    required this.spark,
  });

  final String symbol;
  final String name;
  final Decimal? price;
  final Decimal? openPrice;
  final Decimal? changeValue;

  /// 涨跌幅，单位是百分点。-0.07 表示 -0.07%。
  final Decimal? changePercent;
  final int? updatedAt;

  /// 迷你走势。不按 timestamp 重排，缺 value 的点跳过。
  final List<double> spark;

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
      spark: _spark(map['trend']),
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

List<double> _spark(dynamic raw) {
  if (raw is! List) {
    return const [];
  }
  final values = <double>[];
  for (final point in raw) {
    final map = _asMap(point);
    if (map == null) {
      continue;
    }
    final value = _asDecimal(map['value']);
    if (value == null) {
      continue;
    }
    values.add(value.toDouble());
  }
  return values;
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
