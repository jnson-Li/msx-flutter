import 'package:msx/msx_futures/msx_models/msx_futures_symbol_model.dart';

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
