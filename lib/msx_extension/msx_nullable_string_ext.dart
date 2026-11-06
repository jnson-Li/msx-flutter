/// 支付和安全中心共用的可空字符串判断，从已退役的 DApp 导航模块迁出。
extension StrNullExt on String? {
  bool get isEmptyOrNull => this == null || this!.isEmpty;

  bool get isNotEmpty => this != null && this!.isNotEmpty;
}
