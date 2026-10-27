import 'package:decimal/decimal.dart';
import 'package:msx/msx_apis/msx_quota/msx_quota_repo.dart';
import 'package:msx/msx_common/msx_dateformat.dart';
import 'package:msx/msx_home/msx_model/msx_spot_market_config.dart';
import 'package:msx/msx_k_line/msx_model/msx_spot_model.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_mock.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_symbol_key.dart';
import 'package:msx/msx_market/msx_module/msx_spot/msx_model/cex_spot_market.dart';
import 'package:msx/msx_quota/msx_model/msx_spot_quota_model.dart';

export 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_symbol_key.dart';

/// 24h ticker 的原始字段。不走现货 ticker 模型，避免被普通现货开盘价缓存改写涨跌幅。
class MSXRwaSpotTicker {
  const MSXRwaSpotTicker({
    required this.symbol,
    this.close,
    this.changeRate,
    this.volume,
  });

  final String symbol;
  final String? close;
  final String? changeRate;
  final String? volume;

  static MSXRwaSpotTicker? fromJson(Map<String, dynamic> json) {
    final symbol = json['s']?.toString() ?? '';
    if (symbol.isEmpty) {
      return null;
    }
    return MSXRwaSpotTicker(
      symbol: symbol,
      close: json['c']?.toString(),
      changeRate: MSXSpotTicker24h.changeRateFromJson(json),
      volume: json['v']?.toString(),
    );
  }
}

/// 全部板块。行情 Tab 用现货的 all id，自选目录仍传 [MSXRwaSpotPlateId.all]。
bool msxRwaSpotIsAllPlate(String plateId) {
  return plateId == MSXRwaSpotPlateId.all ||
      plateId == MSXQuotaItemIdEnum.all.value;
}

/// 用时区开盘价重算涨跌幅。没有开盘价时保留 24h 涨跌幅，公式与现货开盘价管理一致。
String? msxRwaSpotChangeRate({
  required String? close,
  required String? openPrice,
  required String? changeRate24h,
}) {
  final openD = Decimal.tryParse(openPrice ?? '');
  final closeD = Decimal.tryParse(close ?? '');
  if (openD != null && closeD != null && openD > Decimal.zero) {
    return ((closeD - openD) / openD)
        .toDecimal(scaleOnInfinitePrecision: 5)
        .toString();
  }
  return changeRate24h;
}

/// 把比值涨跌幅格式化成现货列表的 `+1.20%`。
String? msxRwaSpotFormatChange(String? value) {
  if (value == null || value.isEmpty || Decimal.tryParse(value) == null) {
    return null;
  }
  final sign = value.contains('-') ? '' : '+';
  return '$sign${stringToPercentValue(value)}';
}

String? msxRwaSpotFormatPrice(String? raw, int precision) {
  if (raw == null || raw.isEmpty) {
    return null;
  }
  return raw.toDecimalString(minDigits: precision, scale: precision) ?? raw;
}

Map<String, String> msxRwaSpotOpenPriceMap(List<MSXOpenPriceBean> beans) {
  final map = <String, String>{};
  for (final item in beans) {
    final symbol = msxRwaSpotSymbolKey(item.symbol);
    final price = item.price;
    if (symbol.isEmpty || price == null || price.isEmpty) {
      continue;
    }
    map[symbol] = price;
  }
  return map;
}

/// 把最新价、涨跌幅、成交额和折合价写进行情行。HTTP 首屏和 WS 回写共用。
void msxRwaSpotWriteQuote(
  MSXSpotQuotaListModel item, {
  required String? close,
  required String? changeRate,
  required String? volume,
  required String? openPrice,
  String? convert,
}) {
  final realCr = msxRwaSpotChangeRate(
    close: close,
    openPrice: openPrice,
    changeRate24h: changeRate,
  );
  final precision = item.pricePrecision ?? 0;
  item
    ..realClose = close
    ..close = msxRwaSpotFormatPrice(close, precision) ?? close
    ..realCr = realCr
    ..cr = msxRwaSpotFormatChange(realCr)
    ..vol = volume;
  if (convert != null) {
    item.convert = convert;
  }
}

/// 板块 Tab 与现货一致：前面固定「全部」，`new_list` 单独作为最新，其余带上三级板块。
List<MSXQuotaItemModel> msxRwaSpotPlateTabs({
  required String allTabName,
  required List<CexSpotPlate> plates,
}) {
  final tabs = <MSXQuotaItemModel>[
    MSXQuotaItemModel(name: allTabName, id: MSXQuotaItemIdEnum.all.value),
  ];
  for (final plate in plates) {
    if (plate.plateCode == 'new_list') {
      tabs.add(MSXQuotaItemModel(
        name: plate.plate,
        id: MSXQuotaItemIdEnum.newest.value,
        plateCode: plate.plateCode,
      ));
      continue;
    }
    final children = plate.subPlates;
    tabs.add(MSXQuotaItemModel(
      name: plate.plate,
      id: plate.id.toString(),
      plateCode: plate.plateCode,
      subplates: children == null || children.isEmpty
          ? null
          : [
              for (final child in children)
                MSXQuotaItemModel(
                  name: child.plate,
                  id: child.id.toString(),
                  plateCode: child.plateCode,
                ),
            ],
    ));
  }
  return tabs;
}

/// 按板块筛出可展示的交易对，并填上 24h 行情。可见性规则与现货 `meetWithConfig` 相同。
List<MSXSpotQuotaListModel> msxRwaSpotQuotaRows({
  required List<MSXSpotMarketConfig> configs,
  required String plateId,
  required List<MSXRwaSpotTicker> tickers,
  required List<MSXOpenPriceBean> openPrices,
  required int now,
  required String? Function(String currency) logoOf,
  required String? Function(String currency) currencyNameOf,
  required String? Function(String quote, String amount) convertOf,
}) {
  final quotaRepo = MSXQuotaRepo();
  final tickerMap = <String, MSXRwaSpotTicker>{};
  for (final ticker in tickers) {
    final key = msxRwaSpotSymbolKey(ticker.symbol);
    if (key.isNotEmpty) {
      tickerMap[key] = ticker;
    }
  }
  final openMap = msxRwaSpotOpenPriceMap(openPrices);
  final rows = <MSXSpotQuotaListModel>[];
  for (final config in configs) {
    if (!quotaRepo.meetWithConfig(config) ||
        !_matchesPlate(config, plateId, now)) {
      continue;
    }
    final symbol = config.symbol ?? '';
    final key = msxRwaSpotSymbolKey(symbol);
    final ticker = tickerMap[key];
    final close = ticker?.close;
    final row = MSXSpotQuotaListModel(
      symbol: config.symbol,
      quoteCurrency: config.quoteCurrency,
      baseCurrency: config.baseCurrency,
      weight: config.displayWeight,
      isOnLine: config.state == MSXSpotMarketState.online,
      state: config.state?.value,
      displayLevel: config.displayLevel?.value,
      type: config.type,
      baseCurrencyDisplayName: _currencyLabel(
        currencyNameOf(config.baseCurrency ?? ''),
        config.displayNameFirst,
        config.baseCurrency,
      ),
      quoteCurrencyDisplayName: _currencyLabel(
        currencyNameOf(config.quoteCurrency ?? ''),
        null,
        config.quoteCurrency,
      ),
      stateTime: config.stateTime,
      nextStateTime: config.nextStateTime,
      nextState: config.nextState?.value,
      logo: logoOf(config.baseCurrency ?? ''),
      pricePrecision: config.pricePrecision,
      isListing: config.isListing == 1,
      listingStartTime: config.listingStartTime,
      listingEndTime: config.listingEndTime,
      companyNameZh: config.companyNameZh,
      companyNameEn: config.companyNameEn,
    );
    if (ticker != null) {
      msxRwaSpotWriteQuote(
        row,
        close: close,
        changeRate: ticker.changeRate,
        volume: ticker.volume,
        openPrice: openMap[key],
        convert: convertOf(config.quoteCurrency ?? '', close ?? '0'),
      );
    }
    rows.add(row);
  }
  return rows;
}

const int _newestWindowMs = 30 * 24 * 60 * 60 * 1000;

/// 最新板块只保留 30 天内上线的交易对，和现货 newest 主列表的时间窗一致。
bool _matchesPlate(MSXSpotMarketConfig config, String plateId, int now) {
  if (msxRwaSpotIsAllPlate(plateId)) {
    return true;
  }
  if (plateId == MSXQuotaItemIdEnum.newest.value) {
    final stateTime = config.stateTime;
    return config.state == MSXSpotMarketState.online &&
        stateTime != null &&
        stateTime >= now - _newestWindowMs;
  }
  final plate = int.tryParse(plateId);
  if (plate == null) {
    return false;
  }
  return config.plates?.contains(plate) == true;
}

String? _currencyLabel(String? currencyName, String? displayName, String? raw) {
  if (currencyName != null && currencyName.isNotEmpty) {
    return currencyName;
  }
  if (displayName != null && displayName.isNotEmpty) {
    return displayName;
  }
  if (raw == null || raw.isEmpty) {
    return null;
  }
  return raw.toUpperCase();
}
