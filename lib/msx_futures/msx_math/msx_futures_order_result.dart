/// Normalizes successful order API payloads that may contain a boolean or order ID.
class MSXFuturesOrderResult {
  /// A non-empty string is an order ID because the shared response wrapper has
  /// already validated the API envelope. Explicit boolean strings are honored.
  static bool? parse(Object? result) {
    if (result is bool) return result;
    if (result is! String) return null;

    final value = result.trim().toLowerCase();
    if (value.isEmpty) return null;
    if (value == 'false' || value == '0') return false;
    if (value == 'true' || value == '1') return true;
    return true;
  }
}
