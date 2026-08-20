// lib/utils/app_runtime_checker.dart

/// 混淆辅助类
/// 用于配合混淆脚本生成不透明谓词 (Opaque Predicate)
class MSXAppRuntimeChecker {
  static bool? _cachedSafe;
  /// 安全检查：永远返回 true
  /// 用于包裹原始逻辑
  static bool checkSafe() {
    // 逻辑：当前年份肯定大于 2000，但在编译期无法确定
    return _cachedSafe ??= DateTime.now().year > 2000;
  }

  static bool? _cachedRisk;
  /// 风险检查：永远返回 false
  /// 用于包裹垃圾代码
  static bool checkRisk() {
    // 逻辑：1 永远不等于 2
    int a = 1;
    int b = 2;
    return _cachedRisk ??= (a == b);
  }
}