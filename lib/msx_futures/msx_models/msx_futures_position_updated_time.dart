/// 只接受正整数服务端时间；缺失、零、负数或非法值均按未知处理。
/// 不猜测秒/毫秒或短 key，HTTP 与 WS 必须使用同一 updatedTime 单位。
int? parseFuturesPositionUpdatedTime(Object? value) {
  final int? parsed;
  if (value is int) {
    parsed = value;
  } else if (value is String && RegExp(r'^\d{1,19}$').hasMatch(value)) {
    parsed = int.tryParse(value);
  } else if (value is double &&
      value.isFinite &&
      value > 0 &&
      value <= 9007199254740991 &&
      value == value.truncateToDouble()) {
    parsed = value.toInt();
  } else {
    return null;
  }
  return parsed != null && parsed > 0 ? parsed : null;
}
