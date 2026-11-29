/// Normalizes successful order API payloads that may contain a boolean or order ID.
class MSXFuturesOrderResult {
  /// Recognizes explicit boolean values and positive decimal order IDs.
  static bool? parse(Object? result) {
    if (result is bool) return result;
    if (result is! String) return null;

    final value = result.trim().toLowerCase();
    if (value.isEmpty) return null;
    if (value == 'false' || value == '0') return false;
    if (value == 'true' || value == '1') return true;
    final orderId = BigInt.tryParse(value, radix: 10);
    return orderId != null && orderId > BigInt.zero ? true : null;
  }
}
