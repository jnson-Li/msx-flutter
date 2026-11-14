import 'msx_web_game_models.dart';

/// WebGame 页面的地址、主题解析规则，对应 RN `web-game/index.jsx` 中的纯函数。

/// 主题优先级开关：true 表示以 App 用户主题为准。
const bool kWebGamePreferAppTheme = true;

/// 从 `extraInfo` 读取 H5 地址，优先级：webUrl > uri > homeUrl > h5Url。
String? resolveH5Uri(Map<String, dynamic>? extraInfo) {
  if (extraInfo == null) return null;
  for (final key in const ['webUrl', 'uri', 'homeUrl', 'h5Url']) {
    final value = extraInfo[key];
    if (isJsTruthy(value)) return value.toString();
  }
  return null;
}

/// 归一化主题为 dark / light，非法值回退 dark。
String normalizeWebGameTheme(Object? value) {
  if (value is! String) return 'dark';
  return value.trim().toLowerCase() == 'light' ? 'light' : 'dark';
}

/// 读取应用配置主题，未配置或为空白时返回 null。
String? resolveAppTheme(Map<String, dynamic>? extraInfo) {
  final value = extraInfo?['theme'];
  if (value is! String) return null;
  final trimmed = value.trim();
  if (trimmed.isEmpty) return null;
  return normalizeWebGameTheme(trimmed);
}

/// 读取是否优先使用 App 主题，未配置时回退 [kWebGamePreferAppTheme]。
bool resolvePreferAppTheme(Map<String, dynamic>? extraInfo) {
  final value = extraInfo?['preferAppTheme'];
  return value is bool ? value : kWebGamePreferAppTheme;
}

/// 计算最终展示主题：
/// 优先 App 主题；否则取应用配置主题，再回退路由参数主题，最后默认 dark。
String resolveDisplayTheme({
  required bool preferAppTheme,
  required String? appUserTheme,
  required String? appTheme,
  required String? paramTheme,
}) {
  // 优先 App 主题；App 主题取不到时回退到应用配置主题、路由参数主题，而不是直接默认 dark。
  final userTheme = appUserTheme?.trim() ?? '';
  if (preferAppTheme && userTheme.isNotEmpty) {
    return normalizeWebGameTheme(appUserTheme);
  }
  if (preferAppTheme) return appTheme ?? normalizeWebGameTheme(paramTheme);
  return appTheme ?? normalizeWebGameTheme(paramTheme);
}

/// 给 H5 地址追加 `language`、`theme` 和 `t`（毫秒时间戳，用于绕过缓存）。
///
/// 与 RN 一致：原地址已有 `?` 时用 `&` 拼接；若带 `#` 片段则插在片段之前；[nowMillis] 仅用于测试注入。
String appendH5QueryParams(
  String uri, {
  String? language,
  String? theme,
  int? nowMillis,
}) {
  if (uri.isEmpty) return uri;
  final lang = (language == null || language.isEmpty) ? 'en' : language;
  final query = 'language=${Uri.encodeQueryComponent(lang)}'
      '&theme=${normalizeWebGameTheme(theme)}';
  final t = nowMillis ?? DateTime.now().millisecondsSinceEpoch;
  // 参数必须插在 `#` 之前，否则会落进 hash 路由，服务端和 H5 的 query 解析都读不到。
  final hashIndex = uri.indexOf('#');
  final base = hashIndex < 0 ? uri : uri.substring(0, hashIndex);
  final fragment = hashIndex < 0 ? '' : uri.substring(hashIndex);
  final separator = base.contains('?')
      ? (base.endsWith('?') || base.endsWith('&') ? '' : '&')
      : '?';
  return '$base$separator$query&t=$t$fragment';
}
