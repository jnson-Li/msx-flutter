import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_quote.dart';
import 'package:msx/msx_widgets/msx_market_session_tag.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';

/// 涨跌方向：零值与无法解析时为 flat，展示中性色
enum MSXNewsPointTrend { up, down, flat }

/// 把接口数值字段转为十进制文本，非法值返回 null
///
/// `coins` 的价格与涨幅是 JSON number（服务端 float64），这里是唯一的解析边界：
/// 只取数值序列化后的十进制文本，后续正负判断与格式化全部使用 Decimal，不对 double 做运算。
/// 该文本只能保留接口返回的数值，无法恢复服务端舍入前的精度（见需求文档 6.6）。
String? msxNewsPointJsonDecimalText(dynamic raw) {
  final String text;
  if (raw is String) {
    text = raw.trim();
  } else if (raw is int) {
    text = raw.toString();
  } else if (raw is double && raw.isFinite) {
    text = raw.toString();
  } else {
    return null;
  }
  return Decimal.tryParse(text)?.toString();
}

/// 美股现货（RWA 现货）的标的类型码，跑马灯与自选只涉及该类型
const int kMSXNewsPointUsStockSpotCoinType = 1;

/// 行情缓存键：美股现货沿用归一化交易对（如 `aapl.m_usdt`），与自选、跑马灯一致；
/// 其他类型加类型码前缀（如 `3:googl`），避免同名的美股现货与美股合约共用一条报价
String msxNewsPointQuoteKey(String symbol, int coinType) {
  final key = msxRwaSpotSymbolKey(symbol);
  return coinType == kMSXNewsPointUsStockSpotCoinType ? key : '$coinType:$key';
}

/// 时段代码转为时段枚举；兼容 `AFTER_HOURS` / `after_hours` 与 `POST_MARKET`
MSXMarketSession? msxNewsPointSessionFromCode(String? code) {
  final normalized = code?.trim().toUpperCase();
  if (normalized == null || normalized.isEmpty) return null;
  if (normalized == 'AFTER_HOURS' ||
      normalized == 'AFTER-HOURS' ||
      normalized == 'AFTERHOURS') {
    return MSXMarketSession.afterHours;
  }
  return msxRwaSessionFromCode(normalized);
}

/// coin-data 请求的标的：代码 + 类型码
class MSXNewsPointCoinRef {
  /// 标的代码，接口 `coin` 原值
  final String symbol;

  /// 接口 `coin_type` 类型码（1 美股现货、2 加密合约、3 美股合约、5 币币现货）
  final int coinType;

  const MSXNewsPointCoinRef(this.symbol, this.coinType);

  /// 对应的行情缓存键
  String get quoteKey => msxNewsPointQuoteKey(symbol, coinType);
}

/// 麦点行情报价（跑马灯与文章关联标的共用）
///
/// 价格与涨跌幅保留接口原始十进制字符串，方向判断与格式化只用 Decimal，不经过 double。
class MSXNewsPointQuote {
  /// 归一化后的交易对键，如 `aapl.m_usdt`
  final String symbolKey;

  /// 常规时段价格原始字符串（coin-data `current_price`，盘前盘后为上一交易日收盘价）
  final String? close;

  /// 常规时段涨跌幅原始比值字符串，如 `-0.27` 表示 -27%
  final String? changeRate;

  /// 扩展时段（盘前 / 盘后）实时价格原始字符串，非扩展时段为 null
  final String? extendedClose;

  /// 扩展时段涨跌幅原始比值字符串，非扩展时段为 null
  final String? extendedChangeRate;

  /// 交易时段代码，如 `PRE_MARKET` / `REGULAR`
  final String? marketSession;

  /// 标的类型码，缺省为美股现货（跑马灯与 RWA 推送只有美股现货）
  final int coinType;

  /// 扩展行情所属的时段代码，如 `pre_market` / `after_hours`
  final String? extendedMarketSession;

  const MSXNewsPointQuote({
    required this.symbolKey,
    this.close,
    this.changeRate,
    this.marketSession,
    this.coinType = kMSXNewsPointUsStockSpotCoinType,
    this.extendedClose,
    this.extendedChangeRate,
    this.extendedMarketSession,
  });

  /// 展示内容是否一致：用于轮询结果去重，避免无变化时刷新界面
  bool sameContentAs(MSXNewsPointQuote other) =>
      close == other.close &&
      changeRate == other.changeRate &&
      marketSession == other.marketSession &&
      extendedClose == other.extendedClose &&
      extendedChangeRate == other.extendedChangeRate &&
      extendedMarketSession == other.extendedMarketSession;

  /// 行情缓存键：按类型 + 代码区分，见 [msxNewsPointQuoteKey]
  String get quoteKey => coinType == kMSXNewsPointUsStockSpotCoinType
      ? symbolKey
      : '$coinType:$symbolKey';

  /// 当前交易时段；coin-data 返回小写（如 `pre_market`），兼容 `after_hours` 写法
  MSXMarketSession? get session => msxNewsPointSessionFromCode(marketSession);

  /// 扩展行情所属时段：优先取 extendedMarketSession，缺失时回退主时段 marketSession
  MSXMarketSession? get extendedSession =>
      msxNewsPointSessionFromCode(extendedMarketSession) ?? session;

  /// 是否处于盘前时段（优先按扩展行情所属时段判断）
  bool get isPreMarket {
    if (session == MSXMarketSession.preMarket) return true;
    if ((session == MSXMarketSession.closed || session == null) &&
        extendedSession == MSXMarketSession.preMarket &&
        extendedClose != null) {
      return true;
    }
    return false;
  }

  /// 是否处于盘后时段（优先按扩展行情所属时段判断）
  bool get isAfterHours {
    if (session == MSXMarketSession.afterHours) return true;
    if ((session == MSXMarketSession.closed || session == null) &&
        extendedSession == MSXMarketSession.afterHours &&
        extendedClose != null) {
      return true;
    }
    return false;
  }

  /// 是否处于扩展时段（盘前或盘后）：文章关联标的在主行情下方展示扩展时段行情
  bool get isExtendedSession => isPreMarket || isAfterHours;

  /// 扩展时段价格展示文案，缺失时为 `--`
  String get extendedPriceText => _priceText(extendedClose);

  /// 扩展时段涨跌幅展示文案，缺失时为 `--`
  String get extendedChangeRateText =>
      msxRwaSpotFormatChange(extendedChangeRate) ?? '--';

  /// 涨跌方向：按涨跌幅符号判断
  MSXNewsPointTrend get trend {
    final rate = Decimal.tryParse(changeRate ?? '');
    if (rate == null || rate == Decimal.zero) return MSXNewsPointTrend.flat;
    return rate > Decimal.zero ? MSXNewsPointTrend.up : MSXNewsPointTrend.down;
  }

  /// 常规时段价格展示文案：原样展示接口字符串，缺失时为 `--`
  String get priceText => _priceText(close);

  /// 跑马灯价格文案：按涨跌方向在价格前加 `+` / `-`（如 `+350.53`、`-180.49`），
  /// 平盘不加符号，价格缺失时为 `--`；价格原样展示，符号只表示涨跌方向
  String get signedPriceText {
    final price = priceText;
    if (price == '--') return price;
    switch (trend) {
      case MSXNewsPointTrend.up:
        return '+$price';
      case MSXNewsPointTrend.down:
        return '-$price';
      case MSXNewsPointTrend.flat:
        return price;
    }
  }

  static String _priceText(String? raw) {
    final value = raw?.trim();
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
///
/// 标的列表来自 `GET /api/v1/stockhome/hot_us`（RN 中称「美股 7 姐妹」，临时接口，后续会替换），
/// 返回条目示例：
/// `{symbol: AAPL, zh_name: 苹果, en_name: Apple Inc., icon, icons: {light, dark},
///   price: 350.53, todaysChangePerc: 1.84, open_status: 1}`。
/// - 代码、名称、图标、价格与涨跌全部取自该接口，由首页控制器每 10 秒轮询，价格与涨跌见 [snapshot]；
/// - 不再请求 coin-data，替换接口时只需调整本类解析，轮询与展示逻辑不变。
class MSXNewsPointTickerSymbol {
  /// 标的代码（接口原始写法，如 `AAPL`），用于匹配行情与跳转 K 线
  final String symbol;

  /// 默认图标（接口 `icon`），浅色 / 深色图标缺失时使用
  final String? logoUrl;

  /// 浅色主题图标（接口 `icons.light`）
  final String? lightLogoUrl;

  /// 深色主题图标（接口 `icons.dark`）
  final String? darkLogoUrl;

  /// 中文名（接口 `zh_name`）
  final String? zhName;

  /// 英文名（接口 `en_name`）
  final String? enName;

  /// 接口返回的行情快照（`price` / `todaysChangePerc`），跑马灯价格与涨跌的唯一来源
  final MSXNewsPointQuote? snapshot;

  const MSXNewsPointTickerSymbol({
    required this.symbol,
    this.logoUrl,
    this.lightLogoUrl,
    this.darkLogoUrl,
    this.zhName,
    this.enName,
    this.snapshot,
  });

  String get symbolKey => msxRwaSpotSymbolKey(symbol);

  /// 跑马灯展示代码：hot_us 返回的是现货代码（如 `MSFT`），统一补 `.M` 后缀（`MSFT.M`）；
  /// 已带 `.M` 的写法（如 `AAPL.M-USDT`）不会重复追加
  String get displaySymbol {
    final base = msxNewsPointDisplaySymbol(symbol);
    return base.endsWith('.M') ? base : '$base.M';
  }

  /// 展示内容是否一致：用于轮询结果去重，避免标的与快照无变化时重复刷新跑马灯
  bool sameContentAs(MSXNewsPointTickerSymbol other) =>
      symbol == other.symbol &&
      logoUrl == other.logoUrl &&
      lightLogoUrl == other.lightLogoUrl &&
      darkLogoUrl == other.darkLogoUrl &&
      zhName == other.zhName &&
      enName == other.enName &&
      ((snapshot == null && other.snapshot == null) ||
          (snapshot != null &&
              other.snapshot != null &&
              snapshot!.sameContentAs(other.snapshot!)));

  /// 按主题选择图标：优先对应主题的图标，缺失时依次回退另一主题图标、默认图标
  String? logoFor({required bool dark}) {
    final preferred = dark ? darkLogoUrl : lightLogoUrl;
    return preferred ?? (dark ? lightLogoUrl : darkLogoUrl) ?? logoUrl;
  }

  /// 按语言选择名称：中文界面用中文名，其他语言用英文名，缺失时互相回退
  String? nameFor({required bool chinese}) =>
      chinese ? (zhName ?? enName) : (enName ?? zhName);

  static MSXNewsPointTickerSymbol? fromJson(dynamic json) {
    if (json is! Map) return null;
    final symbol = (json['symbol'] ?? json['s'] ?? '').toString().trim();
    if (symbol.isEmpty) return null;
    final icons = json['icons'];
    return MSXNewsPointTickerSymbol(
      symbol: symbol,
      logoUrl: _text(json['logo'] ?? json['icon']),
      lightLogoUrl: icons is Map ? _text(icons['light']) : null,
      darkLogoUrl: icons is Map ? _text(icons['dark']) : null,
      zhName: _text(json['zh_name']),
      enName: _text(json['en_name']),
      snapshot: _snapshot(json, msxRwaSpotSymbolKey(symbol)),
    );
  }

  /// 去掉首尾空格，空字符串视为缺失
  static String? _text(dynamic raw) {
    final value = raw?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }

  /// 接口快照：`price` 为最新价，`todaysChangePerc` 为百分数值（1.84 表示 +1.84%），
  /// 用 Decimal 除以 100 转为涨跌比；价格与涨幅同时为 0 或缺失时视为无快照
  static MSXNewsPointQuote? _snapshot(Map json, String symbolKey) {
    final price = _msxNewsPointNonZero(json['price']);
    final rate = _msxNewsPointNonZero(json['todaysChangePerc']);
    if (price == null && rate == null) return null;
    return MSXNewsPointQuote(
      symbolKey: symbolKey,
      close: price,
      changeRate: _msxNewsPointPercentToRatio(rate),
    );
  }
}

/// 从麦点专属 `POST /api/v1/m_point/article/coin-data` 响应条目（文章详情 `coins[]` 结构相同）解析行情与时段
///
/// - 主行情取 `current_price` / `current_rate`（常规时段价格；盘前盘后为上一交易日收盘价）；
/// - 盘前、盘后或休市时 `extended_quote` 为扩展时段报价（实时价或收盘价）：
///   解析其价格与所属时段，存入 [MSXNewsPointQuote.extendedClose] / [MSXNewsPointQuote.extendedChangeRate] / [MSXNewsPointQuote.extendedMarketSession]；
/// - 涨跌幅按百分数值解释（1.5 表示 +1.50%），用 Decimal 除以 100 转为涨跌比；
/// - 主行情与扩展行情都缺失（价格与涨幅同时为 0）是接口默认行情模式，返回 null，界面展示 `--`。
MSXNewsPointQuote? msxNewsPointQuoteFromCoinData(Map json) {
  final symbol = (json['coin'] ?? '').toString().trim();
  if (symbol.isEmpty) return null;
  final symbolKey = msxRwaSpotSymbolKey(symbol);
  final session = (json['market_session'] ?? '').toString().trim();
  final coinType = msxNewsPointParseInt(json['coin_type']) ??
      kMSXNewsPointUsStockSpotCoinType;

  final price = _msxNewsPointNonZero(json['current_price']);
  final rate = _msxNewsPointNonZero(json['current_rate']);
  final extended = _msxNewsPointExtendedQuote(json['extended_quote'], session);
  if (price == null && rate == null && extended == null) return null;

  return MSXNewsPointQuote(
    symbolKey: symbolKey,
    close: price,
    // 价格为 0 时不展示 0 价格；涨幅保留接口原值（含 0），缺失时为 null
    changeRate: _msxNewsPointPercentToRatio(
        msxNewsPointJsonDecimalText(json['current_rate'])),
    marketSession: session.isEmpty ? null : session,
    coinType: coinType,
    extendedClose: extended?.price,
    extendedChangeRate: _msxNewsPointPercentToRatio(extended?.ratePercent),
    extendedMarketSession: extended?.session,
  );
}

/// 十进制文本为非零有效数值时返回原文本，否则返回 null
String? _msxNewsPointNonZero(dynamic raw) {
  final text = msxNewsPointJsonDecimalText(raw);
  final value = text == null ? null : Decimal.tryParse(text);
  return value == null || value == Decimal.zero ? null : text;
}

/// 百分数值文本（1.5 表示 1.5%）转为涨跌比文本（0.015），非法时返回 null
String? _msxNewsPointPercentToRatio(String? percent) {
  final value = percent == null ? null : Decimal.tryParse(percent);
  if (value == null) return null;
  return (value / Decimal.fromInt(100)).toDecimal().toString();
}

/// 解析 `extended_quote`：
/// - 盘中常规时段（regular）不展示扩展行情；
/// - 盘前（pre_market）时段仅展示盘前扩展行情，丢弃旧盘后数据；
/// - 盘后（after_hours / post_market）时段仅展示盘后扩展行情，丢弃旧盘前数据；
/// - 休市（closed）或其他非盘中时段：若下发了非零有效价格的扩展行情（如上一交易日盘后收盘价），予以保留；
/// - 价格缺失或为 0 时返回 null，由上层按时段回退。
_MSXNewsPointExtendedQuote? _msxNewsPointExtendedQuote(
    dynamic raw, String marketSession) {
  if (raw is! Map) return null;
  final normalizedMarketSession = marketSession.trim().toLowerCase();
  if (normalizedMarketSession == 'regular') return null;

  final rawSession = (raw['session'] ?? '').toString().trim();
  final normalizedSession = rawSession.toLowerCase();

  // 盘前时段只展示盘前扩展行情
  if (normalizedMarketSession == 'pre_market' &&
      normalizedSession.isNotEmpty &&
      normalizedSession != 'pre_market') {
    return null;
  }
  // 盘后时段只展示盘后扩展行情
  if ((normalizedMarketSession == 'after_hours' ||
          normalizedMarketSession == 'post_market') &&
      normalizedSession.isNotEmpty &&
      normalizedSession != 'after_hours' &&
      normalizedSession != 'post_market') {
    return null;
  }

  final price = msxNewsPointJsonDecimalText(raw['price']);
  final priceValue = price == null ? null : Decimal.tryParse(price);
  if (price == null || priceValue == null || priceValue == Decimal.zero) {
    return null;
  }
  return _MSXNewsPointExtendedQuote(
    price: price,
    ratePercent: msxNewsPointJsonDecimalText(raw['rate']),
    session: rawSession.isNotEmpty ? rawSession : marketSession,
  );
}

/// 扩展时段报价的十进制文本（价格、百分数涨跌幅与所属时段）
class _MSXNewsPointExtendedQuote {
  final String price;
  final String? ratePercent;
  final String? session;

  const _MSXNewsPointExtendedQuote({
    required this.price,
    this.ratePercent,
    this.session,
  });
}
