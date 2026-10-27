import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_market/msx_module/msx_market_popup_tabs.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_common/msx_string_extension.dart';
import 'package:msx/msx_futures/msx_models/cex_futures_plate.dart';
import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_futures_asset.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_symbol_key.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_repository/msx_rwa_spot_quota_repository.dart';
import 'package:msx/msx_quota/msx_open_price/msx_open_price_manager.dart';
import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

export 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_symbol_key.dart';

/// RWA 合约 24 小时行情。涨跌幅用 RWA 今开表重算，不读普通合约今开。
class MSXRwaFuturesTicker {
  const MSXRwaFuturesTicker({
    required this.symbol,
    this.close,
    this.changeRate,
    this.volume,
  });

  final String symbol;
  final String? close;
  final String? changeRate;
  final String? volume;

  static MSXRwaFuturesTicker? fromJson(Map<String, dynamic> json) {
    final symbol = msxRwaFuturesSymbolKey(json['s']?.toString());
    if (symbol.isEmpty) {
      return null;
    }
    final close = _text(json['c']);
    return MSXRwaFuturesTicker(
      symbol: symbol,
      close: close,
      changeRate: MSXOpenPriceManager().getRwaFuturePriceChangeOrigin(
        symbol,
        close,
        _text(json['r']),
      ),
      volume: _text(json['v']),
    );
  }
}

/// 全部板块。自选目录和接口没返回板块时的兜底 Tab 都用这个 id。
bool msxRwaFuturesIsAllPlate(String plateId) {
  return plateId == msxRwaFuturesAllPlateId ||
      plateId == MSXQuotaItemIdEnum.all.value;
}

/// 把比值涨跌幅格式化成合约列表的 `+1.89%`。空价格或非法数字保持为空。
String? msxRwaFuturesFormatChange(String? value) {
  if (value == null || value.isEmpty || Decimal.tryParse(value) == null) {
    return null;
  }
  final sign = value.contains('-') ? '' : '+';
  return '$sign${value.getPercentValue()}%';
}

String? msxRwaFuturesFormatPrice(String? raw, int precision) {
  if (raw == null || raw.isEmpty) {
    return null;
  }
  return raw.toDecimalString(minDigits: precision) ?? raw;
}

/// 把最新价、涨跌幅、成交额和折合价写进行情行。HTTP 首屏和 WS 回写共用。
void msxRwaFuturesWriteQuote(
  MSXFuturesQuotaListBean item, {
  required String? close,
  required String? changeRate,
  required String? volume,
  String? convert,
}) {
  final precision = item.pricePrecision ?? 0;
  item
    ..realClose = close
    ..close = msxRwaFuturesFormatPrice(close, precision)
    ..realCr = changeRate
    ..cr = msxRwaFuturesFormatChange(changeRate)
    ..vol = volume;
  if (convert != null) {
    item.convert = convert;
  }
}

/// 行情页在接口一级板块前加「全部」。弹层顺序与现货一致：自选、全部、一级板块。
List<MSXQuotaItemModel> msxRwaFuturesQuotaTabs({
  required List<MSXQuotaItemModel> plates,
  required String allTabName,
  required bool isPopup,
}) {
  final markets =
      plates.where((plate) => plate.id != msxRwaFuturesAllPlateId).toList();
  final withAll = [
    MSXQuotaItemModel(name: allTabName, id: msxRwaFuturesAllPlateId),
    ...markets,
  ];
  if (isPopup) {
    return msxMarketPopupTabs(withAll);
  }
  return withAll;
}

/// 一级板块做 Tab。二级只保留接口返回的子板块，不再插入「全部」。
List<MSXQuotaItemModel> msxRwaFuturesPlateTabs({
  required List<CexFuturesPlate> plates,
}) {
  return [
    for (final plate in plates)
      MSXQuotaItemModel(
        name: plate.plate,
        id: plate.id.toString(),
        plateCode: plate.plateCode,
        subplates: _subplates(plate),
      ),
  ];
}

/// 解析板块接口。元素不是对象时跳过，避免一条脏数据丢掉整个 Tab。
List<CexFuturesPlate> msxRwaFuturesPlatesFromResponse(dynamic result) {
  if (result is! List) {
    return [];
  }
  final plates = <CexFuturesPlate>[];
  for (final item in result) {
    if (item is! Map) {
      continue;
    }
    plates.add(CexFuturesPlate.fromJson(Map<String, dynamic>.from(item)));
  }
  return plates;
}

/// 解析交易对配置。`/symbol/list` 直接返回数组，带 version 的接口把数组放在 `symbols`。
List<MSXFuturesSymbolModel> msxRwaFuturesSymbolsFromResponse(dynamic result) {
  final raw =
      result is List ? result : (result is Map ? result['symbols'] : null);
  if (raw is! List) {
    return [];
  }
  final symbols = <MSXFuturesSymbolModel>[];
  for (final item in raw) {
    if (item is! Map) {
      continue;
    }
    symbols.add(MSXFuturesSymbolModel.fromMap(_sanitizeSymbol(item)));
  }
  return symbols;
}

List<MSXRwaFuturesTicker> msxRwaFuturesTickersFromResponse(dynamic result) {
  if (result is! List) {
    return [];
  }
  final tickers = <MSXRwaFuturesTicker>[];
  for (final item in result) {
    if (item is! Map) {
      continue;
    }
    final ticker = MSXRwaFuturesTicker.fromJson(
      Map<String, dynamic>.from(item),
    );
    if (ticker != null) {
      tickers.add(ticker);
    }
  }
  return tickers;
}

/// 合约币种详情里的一条。图标不在这里，`spotCoin` 指向带 logo 的现货币种。
class MSXRwaFuturesCoin {
  const MSXRwaFuturesCoin({
    required this.coin,
    required this.spotCoin,
  });

  final String coin;
  final String spotCoin;
}

/// 解析 `/public/symbol/coin/detail`。空币种和脏数据跳过。
List<MSXRwaFuturesCoin> msxRwaFuturesCoinsFromResponse(dynamic result) {
  if (result is! List) {
    return const [];
  }
  final coins = <MSXRwaFuturesCoin>[];
  for (final item in result) {
    if (item is! Map) {
      continue;
    }
    final coin = item['coin']?.toString().trim() ?? '';
    if (coin.isEmpty) {
      continue;
    }
    coins.add(MSXRwaFuturesCoin(
      coin: coin,
      spotCoin: item['spotCoin']?.toString().trim() ?? '',
    ));
  }
  return coins;
}

/// 小写合约币种到现货币种。没有 spotCoin 的不进入表，调用方再回退交易对自身的字段。
Map<String, String> msxRwaFuturesCoinSpotMap(List<MSXRwaFuturesCoin> coins) {
  final map = <String, String>{};
  for (final coin in coins) {
    final key = coin.coin.toLowerCase();
    final spot = coin.spotCoin.trim();
    if (key.isEmpty || spot.isEmpty) {
      continue;
    }
    map[key] = spot;
  }
  return map;
}

/// 现货币种响应收成小写币种到 logo。没有 logo 的币种不占位，避免挡住后面的回退。
Map<String, String> msxRwaFuturesLogosFromCurrencies(dynamic result) {
  final logos = <String, String>{};
  for (final entry in msxRwaCurrencyMap(result).entries) {
    final logo = entry.value.logo?.trim() ?? '';
    if (logo.isEmpty) {
      continue;
    }
    logos[entry.key] = logo;
  }
  return logos;
}

/// 列表图标。先用币种详情的 spotCoin，再试交易对上的 spotCoin 和标的名。
String? msxRwaFuturesRowLogo({
  required String baseCoin,
  required String symbolSpotCoin,
  required Map<String, String> coinSpots,
  required String? Function(String currency) logoOf,
}) {
  final base = baseCoin.trim();
  final mapped = coinSpots[base.toLowerCase()]?.trim() ?? '';
  final names = <String>[mapped, symbolSpotCoin.trim(), base];
  final seen = <String>{};
  for (final name in names) {
    final key = name.toLowerCase();
    if (key.isEmpty || !seen.add(key)) {
      continue;
    }
    final logo = logoOf(name)?.trim() ?? '';
    if (logo.isNotEmpty) {
      return logo;
    }
  }
  return null;
}

/// 按板块筛出可展示的 RWA 合约，并填上 24 小时行情。隐藏交易对不进列表。
List<MSXFuturesQuotaListBean> msxRwaFuturesQuotaRows({
  required List<MSXFuturesSymbolModel> symbols,
  required String plateId,
  required List<MSXRwaFuturesTicker> tickers,
  required Map<String, String> coinSpots,
  required String? Function(String currency) logoOf,
  required String? Function(String quote, String amount) convertOf,
  List<CexFuturesPlate> plates = const [],
}) {
  final matchingPlateIds = _matchingPlateIds(plateId, plates);
  final tickerMap = <String, MSXRwaFuturesTicker>{
    for (final ticker in tickers) ticker.symbol: ticker,
  };
  final rows = <MSXFuturesQuotaListBean>[];
  for (var index = 0; index < symbols.length; index++) {
    final symbol = symbols[index];
    final key = msxRwaFuturesSymbolKey(symbol.symbol);
    if (key.isEmpty ||
        !symbol.isDisplay ||
        !_matchesPlate(symbol, plateId, matchingPlateIds)) {
      continue;
    }
    final ticker = tickerMap[key];
    final close = ticker?.close;
    final row = MSXFuturesQuotaListBean(
      symbol: key,
      quoteCurrency: symbol.quoteCoin,
      baseCurrency: symbol.baseCoin,
      cnName: symbol.cnName,
      enName: symbol.enName,
      contractType: symbol.contractType,
      pair: symbol.pair,
      index: index,
      plates: symbol.plates.map((plate) => plate.toString()).toList(),
      isDisplay: symbol.isDisplay,
      isUcontract: true,
      logo: msxRwaFuturesRowLogo(
        baseCoin: symbol.baseCoin,
        symbolSpotCoin: symbol.spotCoin,
        coinSpots: coinSpots,
        logoOf: logoOf,
      ),
      pricePrecision: symbol.pricePrecision,
      onboardDate: symbol.onboardDate,
      deliveryDate: symbol.deliveryDate,
      labels: List<String>.from(symbol.labels),
      companyNameZh: symbol.companyNameZh,
      companyNameEn: symbol.companyNameEn,
      companyName: symbol.companyName,
    );
    if (ticker != null) {
      final convert = close == null || close.isEmpty
          ? null
          : convertOf(symbol.quoteCoin, close);
      msxRwaFuturesWriteQuote(
        row,
        close: close,
        changeRate: ticker.changeRate,
        volume: ticker.volume,
        convert: convert,
      );
    }
    rows.add(row);
  }
  return rows;
}

/// 二级板块只映射接口子板块。没有子板块时不展示这一行。
List<MSXQuotaItemModel>? _subplates(CexFuturesPlate plate) {
  final children = plate.subPlates;
  if (children == null || children.isEmpty) {
    return null;
  }
  return [
    for (final child in children)
      MSXQuotaItemModel(
        name: child.plate,
        id: child.id.toString(),
        plateCode: child.plateCode,
      ),
  ];
}

// 按父板块 id 查询时包含所有后代；子板块仅包含自身及其后代，不串入兄弟板块。
// 接口不保证交易对同时携带父 id，因此以板块树展开匹配集合，而不改写原始配置。
Set<String> _matchingPlateIds(String plateId, List<CexFuturesPlate> plates) {
  final ids = <String>{plateId};
  void visit(CexFuturesPlate plate, bool insideSelected) {
    final selected = insideSelected || plate.id.toString() == plateId;
    if (selected) ids.add(plate.id.toString());
    for (final child in plate.subPlates ?? const <CexFuturesPlate>[]) {
      visit(child, selected);
    }
  }

  for (final plate in plates) {
    visit(plate, false);
  }
  return ids;
}

bool _matchesPlate(MSXFuturesSymbolModel symbol, String plateId,
    Set<String> matchingPlateIds) {
  if (msxRwaFuturesIsAllPlate(plateId)) {
    return true;
  }
  return symbol.plates
      .any((plate) => matchingPlateIds.contains(plate.toString()));
}

/// 配置里的开关有时是 0/1。缺省展示，只有明确关闭才从行情列表去掉。
Map<String, dynamic> _sanitizeSymbol(Map<dynamic, dynamic> raw) {
  final map = Map<String, dynamic>.from(raw);
  for (final key in const [
    'tradeSwitch',
    'openSwitch',
    'isCollection',
    'isOpenApi',
  ]) {
    if (map.containsKey(key) && map[key] != null) {
      map[key] = _bool(map[key], fallback: false);
    }
  }
  map['isDisplay'] =
      map['isDisplay'] == null ? true : _bool(map['isDisplay'], fallback: true);
  return map;
}

bool _bool(dynamic value, {required bool fallback}) {
  if (value is bool) {
    return value;
  }
  if (value is num) {
    return value != 0;
  }
  final text = value?.toString().toLowerCase();
  if (text == 'true' || text == '1') {
    return true;
  }
  if (text == 'false' || text == '0') {
    return false;
  }
  return fallback;
}

String? _text(dynamic value) {
  final text = value?.toString().trim() ?? '';
  if (text.isEmpty) {
    return null;
  }
  return text;
}
