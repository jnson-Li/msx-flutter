import 'package:msx/msx_biz/msx_main/msx_search/msx_search_item_widget.dart';
import 'package:msx/msx_biz/msx_main/msx_search/msx_search_pair.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';

/// 用 RWA 交易对和行情组装搜索行。热门按给定顺序，关键字搜索匹配交易对和展示名。
List<MSXSearchItemUiData> msxBuildRwaSearchItems({
  required List<MSXSpotMarketConfig> configs,
  required List<MSXRwaSpotTicker> tickers,
  required bool Function(MSXSpotMarketConfig config) visible,
  String keyword = '',
  List<String> orderedSymbols = const [],
  Map<String, String> logos = const {},
  Map<String, String> names = const {},
  Set<String> favorites = const {},
  bool hot = false,
  Map<String, String> livePrices = const {},
  Map<String, double> liveChanges = const {},
}) {
  final tickerMap = <String, MSXRwaSpotTicker>{};
  for (final ticker in tickers) {
    final key = msxRwaSpotSymbolKey(ticker.symbol);
    if (key.isNotEmpty) {
      tickerMap[key] = ticker;
    }
  }
  final configMap = <String, MSXSpotMarketConfig>{};
  for (final config in configs) {
    final key = msxRwaSpotSymbolKey(config.symbol);
    if (key.isNotEmpty && visible(config)) {
      configMap[key] = config;
    }
  }
  final keys = orderedSymbols.isNotEmpty
      ? [
          for (final symbol in orderedSymbols)
            if (configMap.containsKey(msxRwaSpotSymbolKey(symbol)))
              msxRwaSpotSymbolKey(symbol),
        ]
      : _keywordKeys(configMap, keyword);
  final items = <MSXSearchItemUiData>[];
  for (final key in keys) {
    final config = configMap[key];
    // 没有完整标的和报价时不展示，和现货、合约热门的空 `/` 规则一致。
    if (config == null ||
        !msxSearchPairIsDisplayable(
          base: config.baseCurrency,
          quote: config.quoteCurrency,
        )) {
      continue;
    }
    final ticker = tickerMap[key];
    final base = (config.baseCurrency ?? '').toLowerCase();
    items.add(MSXSearchItemUiData(
      MSXKlineMarketType.stock,
      config.symbol ?? key,
      config.symbol ?? key,
      livePrices[key] ?? _price(ticker?.close, config.pricePrecision),
      liveChanges[key] ?? double.tryParse(ticker?.changeRate ?? ''),
      '0',
      favorites.contains(key),
      hot,
      hot,
      items.length,
      names[base],
      logos[base],
      null,
      null,
    ));
  }
  return items;
}

/// 用推送覆盖已有搜索行的价格和涨跌幅，没匹配到的行保持原值。
List<MSXSearchItemUiData> msxApplySearchTickerPrices(
  List<MSXSearchItemUiData> items,
  Map<String, String> prices,
  Map<String, double> changes,
) {
  return [
    for (final item in items) _priced(item, prices, changes),
  ];
}

MSXSearchItemUiData _priced(
  MSXSearchItemUiData item,
  Map<String, String> prices,
  Map<String, double> changes,
) {
  final key = msxRwaSpotSymbolKey(item.symbol);
  final price = prices[key];
  final change = changes[key];
  if (price == null && change == null) {
    return item;
  }
  return MSXSearchItemUiData(
    item.marketType,
    item.symbol,
    item.marketName,
    price ?? item.price,
    change ?? item.ticker,
    item.marginNum,
    item.isFavorites,
    item.showIndex,
    item.showHotIcon,
    item.index,
    item.desc,
    item.imgUrl,
    item.contractAddress,
    item.chain,
    contractType: item.contractType,
  );
}

List<String> _keywordKeys(
  Map<String, MSXSpotMarketConfig> configs,
  String keyword,
) {
  final key = keyword.replaceAll('/', '_').trim().toLowerCase();
  if (key.isEmpty) {
    return const [];
  }
  final matched = configs.entries.where((entry) {
    final config = entry.value;
    final symbol = entry.key;
    final display = (config.displayName ?? '').toLowerCase();
    return symbol.contains(key) || display.contains(key);
  }).toList();
  matched.sort((a, b) {
    final weight =
        (b.value.displayWeight ?? 0).compareTo(a.value.displayWeight ?? 0);
    if (weight != 0) {
      return weight;
    }
    return a.key.compareTo(b.key);
  });
  return [for (final entry in matched) entry.key];
}

String _price(String? raw, int? precision) {
  if (raw == null || raw.isEmpty) {
    return '--';
  }
  final scale = precision ?? 2;
  return raw.toDecimalString(minDigits: scale, scale: scale) ?? raw;
}
