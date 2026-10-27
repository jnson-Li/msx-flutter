import 'package:msx/msx_market/msx_module/msx_rwa_spot/msx_data/msx_rwa_spot_market.dart';

/// 解析迷你走势。服务端按时间从新到旧返回，图表从左到右使用从旧到新的收盘价。
Map<String, List<double>> msxRwaSpotMiniCloses(dynamic data) {
  if (data is! Map) {
    return {};
  }
  final result = <String, List<double>>{};
  for (final entry in data.entries) {
    final key = msxRwaSpotSymbolKey(entry.key?.toString());
    final points = entry.value;
    if (key.isEmpty || points is! List) {
      continue;
    }
    final closes = <double>[];
    for (final point in points.reversed) {
      if (point is! Map) {
        continue;
      }
      final close = point['c'];
      final value = close is num
          ? close.toDouble()
          : double.tryParse(close?.toString() ?? '');
      if (value != null) {
        closes.add(value);
      }
    }
    if (closes.isNotEmpty) {
      result[key] = closes;
    }
  }
  return result;
}
