/// Canonical custom URI scheme and host used by Flutter internal routes.
class MSXRouteScheme {
  static const String scheme = 'msxpro';
  static const String authority = 'app.com';
  static const String baseUri = '$scheme://$authority';
  static const String helpUri = '$baseUri/help';
  static const String supportUri = '$baseUri/support';

  /// 推送链接与应用内部链接统一使用同一 Scheme。
  static const Set<String> acceptedSchemes = {scheme};

  static bool isInternalUri(Uri uri) =>
      uri.host == authority && acceptedSchemes.contains(uri.scheme);

  /// 旧版应用内链接前缀，需兼容转换为 [baseUri]
  static const String legacyBaseUri = 'jcappinternal://jcapp.com';

  /// 将旧版前缀 `jcappinternal://jcapp.com` 替换为 [baseUri]，其余部分（路径、参数）保持不变。
  /// 仅当前缀后紧跟 `/`、`?`、`#` 或已到结尾时替换，避免误转 `jcappinternal://jcapp.com.xxx`
  /// 这类 host 不同的链接；非旧版链接或 null 原样返回。
  static String? normalizeLegacyUri(String? uri) {
    if (uri == null || !uri.startsWith(legacyBaseUri)) {
      return uri;
    }
    final rest = uri.substring(legacyBaseUri.length);
    if (rest.isNotEmpty && !'/?#'.contains(rest[0])) {
      return uri;
    }
    return '$baseUri$rest';
  }
}
