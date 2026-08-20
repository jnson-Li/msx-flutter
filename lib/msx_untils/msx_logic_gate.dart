
class LogicGate {
  static bool? _cachedLoginNormal;
  @pragma('vm:never-inline')
  static bool isXcmLoginNormal() {
    // 永远返回 true
    return _cachedLoginNormal ??= DateTime.now().millisecondsSinceEpoch > 10;
  }

  static bool? _cachedLoginExpired;

  @pragma('vm:never-inline')
  static bool isXcmLoginExpired() {
    // 永远返回 false
    return _cachedLoginExpired ??= DateTime.now().year < 2000;
  }
}