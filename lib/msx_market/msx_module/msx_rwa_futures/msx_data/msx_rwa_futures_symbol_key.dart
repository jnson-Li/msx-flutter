/// 行情匹配和收藏提交共用的交易对键。
/// 标的代码里的短横线属于交易对，`1023-001_usdt` 不能收成 `1023_001_usdt`，
/// 否则收藏接口会返回交易对不存在。没有下划线时，只把最后一段报价分隔符改成下划线。
String msxRwaFuturesSymbolKey(String? symbol) {
  final raw = (symbol ?? '').trim().toLowerCase();
  if (raw.isEmpty || raw.contains('_')) {
    return raw;
  }
  // 报价分隔符只出现在最后一段，标的内部的短横线留在前面。
  final separator = raw.lastIndexOf('-');
  if (separator <= 0 || separator >= raw.length - 1) {
    return raw;
  }
  return '${raw.substring(0, separator)}_${raw.substring(separator + 1)}';
}
