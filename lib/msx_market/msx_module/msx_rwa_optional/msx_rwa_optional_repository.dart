import 'dart:convert';

import 'package:msx/msx_common/logger.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_optional/msx_rwa_optional_list.dart';
import 'package:msx/msx_untils/msx_mmkv_util.dart';

/// 本地自选读写。RWA 现货和 RWA 合约未登录时使用；已登录走各自的收藏接口。
abstract class MSXRwaOptionalStorage {
  List<String> read(MSXRwaOptionalMarket market);

  void write(MSXRwaOptionalMarket market, List<String> symbols);
}

class MSXRwaOptionalPrefs implements MSXRwaOptionalStorage {
  static const spotKey = 'rwaSpotOptionalSymbolList';
  static const futuresKey = 'rwaFuturesOptionalSymbolList';

  @override
  List<String> read(MSXRwaOptionalMarket market) {
    final raw = MSXMMKVUtil.getString(_key(market));
    if (raw == null || raw.isEmpty) {
      return [];
    }
    try {
      final decoded = json.decode(raw);
      if (decoded is! List) {
        return [];
      }
      return decoded.map((item) => item.toString()).toList();
    } catch (e, s) {
      logger.e('读取RWA自选失败 market=$market', error: e, stackTrace: s);
      return [];
    }
  }

  @override
  void write(MSXRwaOptionalMarket market, List<String> symbols) {
    MSXMMKVUtil.setString(_key(market), json.encode(symbols));
  }

  String _key(MSXRwaOptionalMarket market) {
    return market == MSXRwaOptionalMarket.spot ? spotKey : futuresKey;
  }
}

class MSXRwaOptionalRepository {
  static const spotEvent = 'rwaSpotList';
  static const futuresEvent = 'rwaFuturesList';

  MSXRwaOptionalRepository({
    required this.market,
    MSXRwaOptionalStorage? storage,
  }) : _storage = storage ?? MSXRwaOptionalPrefs();

  final MSXRwaOptionalMarket market;
  final MSXRwaOptionalStorage _storage;

  String get eventPage =>
      market == MSXRwaOptionalMarket.spot ? spotEvent : futuresEvent;

  List<String> symbols() => _storage.read(market);

  void add(String symbol) {
    _storage.write(market, addRwaOptionalSymbol(symbols(), symbol));
  }

  void remove(String symbol) {
    _storage.write(market, removeRwaOptionalSymbol(symbols(), symbol));
  }

  void top(String symbol) {
    _storage.write(market, topRwaOptionalSymbol(symbols(), symbol));
  }

  void replace(List<String> symbols) {
    _storage.write(
      market,
      symbols.where((symbol) => symbol.isNotEmpty).toList(),
    );
  }
}
