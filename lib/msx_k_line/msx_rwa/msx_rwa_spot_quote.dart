import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_widgets/msx_stock_quote_info.dart';

/// 详情页已经拿到的实时行情。价格和涨跌来自 ticker，扩展指标来自 ext_info。
class MSXRwaSpotLiveQuote {
  const MSXRwaSpotLiveQuote({
    this.close,
    this.changeRate,
    this.changeValue,
    this.open,
    this.high,
    this.low,
    this.quantity,
    this.turnover,
    this.session,
    this.eventTime,
    this.quote,
    this.fiatPrice,
    this.pricePrecision = 2,
  });

  final String? close;
  final String? changeRate;
  final String? changeValue;
  final String? open;
  final String? high;
  final String? low;
  final String? quantity;
  final String? turnover;
  final String? session;
  final int? eventTime;
  final String? quote;
  final String? fiatPrice;
  final int pricePrecision;
}

/// 只替换行情块左上角的价格、涨跌幅和约等于。延长时段摘要仍用 ticker 最新价。
class MSXRwaQuoteMainPrice {
  const MSXRwaQuoteMainPrice({
    this.close,
    this.changeRate,
    this.fiatPrice,
  });

  final String? close;
  final String? changeRate;
  final String? fiatPrice;
}

class MSXRwaSpotQuoteView {
  const MSXRwaSpotQuoteView({
    required this.data,
    this.extended,
    this.session,
  });

  final MSXStockQuoteData data;
  final MSXStockExtendedQuote? extended;
  final MSXMarketSession? session;
}

/// 把 ticker 和 ext_info 收成行情组件需要的文案。ext_info 为 0 时改用 ticker 的最高、最低、今开和成交。
MSXRwaSpotQuoteView buildRwaSpotQuote({
  required MSXRwaSpotLiveQuote live,
  MSXRwaSpotExtInfo? ext,
  required bool chinese,
  MSXRwaQuoteMainPrice? mainPrice,
}) {
  final metricsExt = ext != null && ext.isValid ? ext : null;
  final precision = live.pricePrecision < 0 ? 0 : live.pricePrecision;
  final session = msxRwaSessionFromCode(live.session);
  // mainPrice 只覆盖左上角。盘前盘后摘要继续用 live 里的最新价和涨跌。
  final headlineClose = mainPrice == null ? live.close : mainPrice.close;
  final headlineRate = mainPrice == null ? live.changeRate : mainPrice.changeRate;
  final headlineFiat = mainPrice == null ? live.fiatPrice : mainPrice.fiatPrice;
  final price = msxRwaFormatPrice(headlineClose, precision) ?? '';
  final livePrice = msxRwaFormatPrice(live.close, precision) ?? '';
  final changePercent = msxRwaFormatChangeRate(headlineRate);
  final liveChangePercent = msxRwaFormatChangeRate(live.changeRate);
  final metrics = <MSXStockQuoteMetric, String>{};
  // 最高、最低、今开优先用有效的扩展快照，否则用实时 ticker，和现货详情同一套行情字段。
  _put(
      metrics,
      MSXStockQuoteMetric.high,
      _price(metricsExt?.highPrice, precision) ??
          msxRwaFormatPrice(live.high, precision));
  _put(
      metrics,
      MSXStockQuoteMetric.low,
      _price(metricsExt?.lowPrice, precision) ??
          msxRwaFormatPrice(live.low, precision));
  _put(
      metrics,
      MSXStockQuoteMetric.open,
      _price(metricsExt?.openPrice, precision) ??
          msxRwaFormatPrice(live.open, precision));
  _put(metrics, MSXStockQuoteMetric.prevClose,
      _price(metricsExt?.prevClosePrice, precision));
  _put(
      metrics,
      MSXStockQuoteMetric.turnover,
      msxRwaFormatAmount(metricsExt?.turnover, chinese: chinese) ??
          msxRwaFormatAmount(_number(live.turnover), chinese: chinese));
  _put(
      metrics,
      MSXStockQuoteMetric.volume,
      msxRwaFormatAmount(metricsExt?.volume, chinese: chinese) ??
          msxRwaFormatAmount(_number(live.quantity), chinese: chinese));
  _put(metrics, MSXStockQuoteMetric.turnoverRate,
      msxRwaFormatRatio(metricsExt?.turnoverRate));
  _put(metrics, MSXStockQuoteMetric.week52High,
      _price(metricsExt?.highest52WeeksPrice, precision));
  _put(metrics, MSXStockQuoteMetric.week52Low,
      _price(metricsExt?.lowest52WeeksPrice, precision));
  _put(metrics, MSXStockQuoteMetric.allTimeHigh,
      _price(metricsExt?.highestHistoryPrice, precision));
  _put(metrics, MSXStockQuoteMetric.allTimeLow,
      _price(metricsExt?.lowestHistoryPrice, precision));
  _put(metrics, MSXStockQuoteMetric.peTtm,
      msxRwaFormatDecimal(metricsExt?.peTtm));
  _put(metrics, MSXStockQuoteMetric.peStatic,
      msxRwaFormatDecimal(metricsExt?.peRatio));
  _put(metrics, MSXStockQuoteMetric.pb,
      msxRwaFormatDecimal(metricsExt?.pbRatio));
  _put(metrics, MSXStockQuoteMetric.bidAskRatio,
      msxRwaFormatRatio(metricsExt?.bidAskRatio));
  _put(metrics, MSXStockQuoteMetric.volumeRatio,
      msxRwaFormatDecimal(metricsExt?.volumeRatio));
  _put(metrics, MSXStockQuoteMetric.avgPrice,
      _price(metricsExt?.avgPrice, precision));
  _put(metrics, MSXStockQuoteMetric.dividendYieldTtm,
      msxRwaFormatRatio(metricsExt?.dividendRatioTtm));
  _put(metrics, MSXStockQuoteMetric.marketCap,
      msxRwaFormatAmount(metricsExt?.totalMarketVal, chinese: chinese));
  _put(metrics, MSXStockQuoteMetric.totalShares,
      msxRwaFormatAmount(metricsExt?.issuedShares, chinese: chinese));
  _put(metrics, MSXStockQuoteMetric.floatCap,
      msxRwaFormatAmount(metricsExt?.circularMarketVal, chinese: chinese));
  _put(metrics, MSXStockQuoteMetric.floatShares,
      msxRwaFormatAmount(metricsExt?.outstandingShares, chinese: chinese));
  _put(metrics, MSXStockQuoteMetric.amplitude,
      msxRwaFormatRatio(metricsExt?.amplitude));
  _put(metrics, MSXStockQuoteMetric.dividendTtm,
      msxRwaFormatDecimal(metricsExt?.dividendTtm));

  final quote = (live.quote ?? '').toUpperCase();
  final eventTime = live.eventTime;
  return MSXRwaSpotQuoteView(
    session: session,
    data: MSXStockQuoteData(
      price: price,
      fiatPrice: headlineFiat,
      changePercent: changePercent,
      trend: msxRwaTrendOf(headlineRate),
      metrics: metrics,
    ),
    extended: session == null || livePrice.isEmpty
        ? null
        : MSXStockExtendedQuote(
            session: session,
            price: livePrice,
            currency: quote.isEmpty ? null : quote,
            change: msxRwaFormatChangeValue(live.changeValue, precision),
            changePercent: liveChangePercent,
            trend: msxRwaTrendOf(live.changeRate),
            time: eventTime == null ? '--' : msxRwaEasternClock(eventTime),
          ),
  );
}

/// 详情 `state` 使用 PRE_MARKET / POST_MARKET，时间表使用 PRE / POST。
/// HALTED、UNKNOWN 没有独立图标，归到非交易时段。
MSXMarketSession? msxRwaSessionFromCode(String? code) {
  switch (code?.toUpperCase()) {
    case 'PRE_MARKET':
    case 'PRE':
      return MSXMarketSession.preMarket;
    case 'REGULAR':
      return MSXMarketSession.regular;
    case 'POST_MARKET':
    case 'POST':
      return MSXMarketSession.afterHours;
    case 'CLOSED':
      return MSXMarketSession.closed;
    case 'HALTED':
    case 'UNKNOWN':
      return MSXMarketSession.nonTrading;
    default:
      return null;
  }
}

/// 把页面上的时段枚举还原成详情接口的 `state` 代码。
String? msxRwaSessionCode(MSXMarketSession? session) {
  switch (session) {
    case MSXMarketSession.preMarket:
      return 'PRE_MARKET';
    case MSXMarketSession.regular:
      return 'REGULAR';
    case MSXMarketSession.afterHours:
      return 'POST_MARKET';
    case MSXMarketSession.closed:
      return 'CLOSED';
    case MSXMarketSession.nonTrading:
      return 'HALTED';
    case null:
      return null;
  }
}

MSXQuoteTrend msxRwaTrendOf(String? changeRate) {
  final value = double.tryParse(changeRate ?? '') ?? 0;
  if (value > 0) {
    return MSXQuoteTrend.up;
  }
  if (value < 0) {
    return MSXQuoteTrend.down;
  }
  return MSXQuoteTrend.flat;
}

/// 供应商事件时间转成美东 HH:mm，和延长时段行的时区文案一致。
String msxRwaEasternClock(int millis) {
  final utc = DateTime.fromMillisecondsSinceEpoch(millis, isUtc: true);
  final offset = MSXMarketSessionSchedule.isUsDaylightSaving(utc) ? 4 : 5;
  final eastern = utc.subtract(Duration(hours: offset));
  final hour = eastern.hour.toString().padLeft(2, '0');
  final minute = eastern.minute.toString().padLeft(2, '0');
  return '$hour:$minute';
}

String? msxRwaFormatPrice(String? raw, int precision) {
  return _formatNumber(_number(raw), precision);
}

String? msxRwaFormatDecimal(num? raw, {int scale = 2}) {
  return _formatNumber(raw?.toDouble(), scale);
}

String? msxRwaFormatRatio(num? raw) {
  final text = msxRwaFormatDecimal(raw);
  return text == null ? null : '$text%';
}

String? msxRwaFormatChangeRate(String? rate) {
  final value = double.tryParse(rate ?? '');
  if (value == null) {
    return null;
  }
  final text = _formatNumber(value * 100, 2);
  if (text == null) {
    return null;
  }
  return value < 0 ? '$text%' : '+$text%';
}

String? msxRwaFormatChangeValue(String? raw, int precision) {
  final value = _number(raw);
  final text = _formatNumber(value, precision);
  if (text == null || value == null) {
    return null;
  }
  return value < 0 ? text : '+$text';
}

String? msxRwaFormatAmount(num? raw, {required bool chinese}) {
  final value = raw?.toDouble();
  if (value == null || value == 0) {
    return null;
  }
  if (value.abs() >= 1000000000000) {
    final text = _formatNumber(value / 1000000000000, 2);
    if (text == null) {
      return null;
    }
    return chinese ? '$text万亿' : '${text}T';
  }
  return value.toAbbreviationString(
    isChineseLanguage: chinese,
    isChineseLanguageSimple: chinese,
    mDecimalSeparator: '.',
    mGroupingSeparator: ',',
  );
}

void _put(Map<MSXStockQuoteMetric, String> metrics, MSXStockQuoteMetric metric,
    String? value) {
  if (value != null && value.isNotEmpty) {
    metrics[metric] = value;
  }
}

String? _price(double? value, int precision) {
  return _formatNumber(value, precision);
}

String? _formatNumber(double? value, int scale) {
  if (value == null || value == 0) {
    return null;
  }
  return value.toString().toDecimalString(
        minDigits: scale,
        scale: scale,
        mode: MSXRoundingMode.round,
        isNeedGroupSeparator: false,
        mDecimalSeparator: '.',
        mGroupingSeparator: ',',
      );
}

double? _number(String? raw) {
  if (raw == null || raw.isEmpty) {
    return null;
  }
  return double.tryParse(raw);
}
