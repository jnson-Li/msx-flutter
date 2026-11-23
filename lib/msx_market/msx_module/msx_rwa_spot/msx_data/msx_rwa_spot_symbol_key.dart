/// 行情匹配和收藏提交共用的交易对键。
/// 标的代码里的短横线属于交易对，`1023-001_usdt` 不能收成 `1023_001_usdt`，
/// 否则收藏接口会返回交易对不存在。没有下划线时，只把最后一段报价分隔符改成下划线。
/// 首尾空白先去掉，规则与 `msxRwaFuturesSymbolKey` 保持一致：
/// 否则带空白的脏数据会匹配不上行情，收藏接口也会收到带空白的交易对。
String msxRwaSpotSymbolKey(String? symbol) {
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
