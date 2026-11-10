import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'dart:convert';

import 'package:msx/msx_untils/msx_mmkv_util.dart';

import 'package:msx/msx_quota_futures/msx_model/msx_futures_quota_model.dart';

///合约行情相关存储
class MSXFuturesQuotaPrefs {
  /// U 本位继续读取既有收藏；其它市场独立存储，禁止隐式迁移 U 收藏。
  static String optionalKey(MSXKlineMarketType marketType) =>
      marketType == MSXKlineMarketType.uType ? 'optionalSymbolListFutures'
          : 'optionalSymbolListFutures-${marketType.value}';


  static const _cache = MSXFuturesQuotaCache(
    read: MSXMMKVUtil.getString,
    write: MSXMMKVUtil.setString,
  );

  static List<MSXOptionalFuturesSymbol> getSymbolOptional({
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) => _cache.load(marketType);

  static void setSymbolOptional(String symbol, {
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
    required int type,
    String? contractType,
    String? cnName,
    String? enName,
  }) {
    _cache.update(
      marketType,
      MSXOptionalFuturesSymbol(
        symbol: symbol,
        contractType: contractType,
        cnName: cnName,
        enName: enName,
      ),
      remove: type != 0,
    );
  }

  static List<MSXOptionalFuturesSymbol> toProxyDataLists(String jsonString) =>
      MSXFuturesQuotaCache.decode(jsonString);

  static void updateFuturesOptionalLists(
    List<MSXOptionalFuturesSymbol>? symbolList, {
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) => _cache.save(marketType, symbolList ?? []);

  static void setSingleDataTop(String symbol, String? contractType, {
    MSXKlineMarketType marketType = MSXKlineMarketType.uType,
  }) => _cache.moveToTop(marketType, symbol, contractType);
}

/// 按市场持久化合约自选，兼容旧版缺少名称的记录。
class MSXFuturesQuotaCache {
  const MSXFuturesQuotaCache({required this.read, required this.write});

  final String? Function(String) read;
  final bool Function(String, String) write;

  List<MSXOptionalFuturesSymbol> load(MSXKlineMarketType market) =>
      decode(read(MSXFuturesQuotaPrefs.optionalKey(market)) ?? '[]');

  void save(MSXKlineMarketType market, List<MSXOptionalFuturesSymbol> entries) {
    write(MSXFuturesQuotaPrefs.optionalKey(market), jsonEncode(entries));
  }

  void update(
    MSXKlineMarketType market,
    MSXOptionalFuturesSymbol entry, {
    required bool remove,
  }) {
    final entries = load(market);
    if (remove) {
      entries.removeWhere((item) => item.symbol == entry.symbol);
    } else if (!entries.any((item) => item.symbol == entry.symbol)) {
      entries.insert(0, entry);
    }
    save(market, entries);
  }

  void moveToTop(MSXKlineMarketType market, String symbol, String? contractType) {
    final entries = load(market);
    final index = entries.indexWhere((item) => item.symbol == symbol);
    final entry = index < 0
        ? MSXOptionalFuturesSymbol(symbol: symbol, contractType: contractType)
        : entries.removeAt(index);
    entry.contractType = contractType ?? entry.contractType;
    entries.insert(0, entry);
    save(market, entries);
  }

  static List<MSXOptionalFuturesSymbol> decode(String source) {
    final Object? decoded;
    try {
      decoded = jsonDecode(source);
    } on FormatException {
      return [];
    }
    if (decoded is! List) return [];
    final entries = <MSXOptionalFuturesSymbol>[];
    final symbols = <String>{};
    for (final item in decoded.whereType<Map<String, dynamic>>()) {
      final symbol = item['symbol'];
      if (symbol is! String || symbol.trim().isEmpty || !symbols.add(symbol)) {
        continue;
      }
      entries.add(MSXOptionalFuturesSymbol(
        symbol: symbol,
        contractType: _stringOrNull(item['contractType']),
        cnName: _stringOrNull(item['cnName']),
        enName: _stringOrNull(item['enName']),
      ));
    }
    return entries;
  }

  static String? _stringOrNull(Object? value) => value is String ? value : null;
}
