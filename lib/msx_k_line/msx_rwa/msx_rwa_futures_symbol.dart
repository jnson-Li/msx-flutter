import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';
import 'package:msx/msx_k_line/msx_rwa/msx_rwa_spot_symbol.dart';
import 'package:msx/msx_market/msx_module/msx_rwa_futures/msx_data/msx_rwa_futures_market.dart';

/// RWA 合约详情快照。交易对配置和 ext_info 都来自 `/public/symbol/detail`。
class MSXRwaFuturesSymbolSnapshot {
  const MSXRwaFuturesSymbolSnapshot({
    required this.symbol,
    this.ext,
  });

  final MSXFuturesSymbolModel symbol;
  final MSXRwaSpotExtInfo? ext;
}

/// 解析单个交易对详情。只接受请求的 symbol，秒级时间戳补成毫秒。
MSXRwaFuturesSymbolSnapshot? msxRwaFuturesSymbolDetailFromResponse(
  dynamic result,
  String symbol,
) {
  final json = _detailJson(result, symbol);
  if (json == null) {
    return null;
  }
  final models = msxRwaFuturesSymbolsFromResponse([json]);
  if (models.isEmpty) {
    return null;
  }
  return MSXRwaFuturesSymbolSnapshot(
    symbol: models.first,
    ext: _ext(json['ext_info']),
  );
}

Map<String, dynamic>? _detailJson(dynamic result, String symbol) {
  final target = msxRwaFuturesSymbolKey(symbol);
  if (target.isEmpty) {
    return null;
  }
  if (result is Map && result['symbol'] != null) {
    final json = Map<String, dynamic>.from(result);
    if (msxRwaFuturesSymbolKey(json['symbol']?.toString()) != target) {
      return null;
    }
    return json;
  }
  final raw =
      result is List ? result : (result is Map ? result['symbols'] : null);
  if (raw is! List) {
    return null;
  }
  for (final item in raw) {
    if (item is! Map) {
      continue;
    }
    final json = Map<String, dynamic>.from(item);
    if (msxRwaFuturesSymbolKey(json['symbol']?.toString()) == target) {
      return json;
    }
  }
  return null;
}

/// 详情里的获取时间有时是秒。小于 1e12 时按秒换成毫秒，供行情时间展示。
MSXRwaSpotExtInfo? _ext(dynamic value) {
  if (value is! Map) {
    return null;
  }
  final json = Map<String, dynamic>.from(value);
  final timestamp = json['timestamp'];
  final millis = timestamp is num
      ? timestamp.toInt()
      : int.tryParse(timestamp?.toString() ?? '');
  if (millis != null && millis > 0 && millis < 1000000000000) {
    json['timestamp'] = millis * 1000;
  }
  return MSXRwaSpotExtInfo.fromJson(json);
}
