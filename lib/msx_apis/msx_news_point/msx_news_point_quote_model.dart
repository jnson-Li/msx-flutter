import 'package:decimal/decimal.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';

/// 涨跌方向：零值与无法解析时为 flat，展示中性色
enum MSXNewsPointTrend { up, down, flat }

/// 麦点行情报价（跑马灯与文章关联标的共用）
///
/// 价格与涨跌幅保留接口原始十进制字符串，方向判断与格式化只用 Decimal，不经过 double。
class MSXNewsPointQuote {
  /// 归一化后的交易对键，如 `aapl.m_usdt`
  final String symbolKey;

  /// 最新价原始字符串
  final String? close;

  /// 涨跌幅原始比值字符串，如 `-0.27` 表示 -27%
  final String? changeRate;

  /// 交易时段代码，如 `PRE_MARKET` / `REGULAR`
  final String? marketSession;

  const MSXNewsPointQuote({
    required this.symbolKey,
    this.close,
    this.changeRate,
    this.marketSession,
  });

  /// 是否处于盘前时段（文章关联标的展示「盘前」标记）
  bool get isPreMarket =>
      msxRwaSessionFromCode(marketSession) == MSXMarketSession.preMarket;

  /// 涨跌方向：按涨跌幅符号判断
  MSXNewsPointTrend get trend {
    final rate = Decimal.tryParse(changeRate ?? '');
    if (rate == null || rate == Decimal.zero) return MSXNewsPointTrend.flat;
    return rate > Decimal.zero ? MSXNewsPointTrend.up : MSXNewsPointTrend.down;
  }

  /// 最新价展示文案：原样展示接口字符串，缺失时为 `--`
  String get priceText {
    final value = close?.trim();
    if (value == null || value.isEmpty || Decimal.tryParse(value) == null) {
      return '--';
    }
    return value;
  }

  /// 涨跌幅展示文案，如 `+7.00%` / `-27.00%`，缺失或非法时为 `--`
  String get changeRateText => msxRwaSpotFormatChange(changeRate) ?? '--';
}

/// 标的展示代码：`aapl.m_usdt` / `AAPL.M-USDT` → `AAPL.M`
String msxNewsPointDisplaySymbol(String symbol) {
  final key = msxRwaSpotSymbolKey(symbol);
  final separator = key.lastIndexOf('_');
  final base = separator > 0 ? key.substring(0, separator) : key;
  return base.toUpperCase();
}

/// 跑马灯展示的标的配置
class MSXNewsPointTickerSymbol {
  /// 交易对（接口原始写法），用于匹配行情与跳转 K 线
  final String symbol;
  final String? logoUrl;

  const MSXNewsPointTickerSymbol({required this.symbol, this.logoUrl});

  String get symbolKey => msxRwaSpotSymbolKey(symbol);

  String get displaySymbol => msxNewsPointDisplaySymbol(symbol);

  static MSXNewsPointTickerSymbol? fromJson(dynamic json) {
    if (json is! Map) return null;
    final symbol = (json['symbol'] ?? json['s'] ?? '').toString().trim();
    if (symbol.isEmpty) return null;
    final logo = (json['logo'] ?? json['icon'])?.toString().trim();
    return MSXNewsPointTickerSymbol(
      symbol: symbol,
      logoUrl: logo == null || logo.isEmpty ? null : logo,
    );
  }
}

/// 从 RWA 现货 24h 行情行（`s` / `c` / `r`）构造报价，复用 RWA 现货解析
MSXNewsPointQuote? msxNewsPointQuoteFromTicker(Map<String, dynamic> json) {
  final ticker = MSXRwaSpotTicker.fromJson(json);
  if (ticker == null) return null;
  return MSXNewsPointQuote(
    symbolKey: msxRwaSpotSymbolKey(ticker.symbol),
    close: ticker.close,
    changeRate: ticker.changeRate,
    // 只解析 RWA 附加字段取交易时段，不走现货 24h 模型（其构造会读取今开价缓存）
    marketSession: MSXRwaTickerExtra.fromJson(json).marketSession,
  );
}
