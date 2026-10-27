/// Canonical custom URI scheme and host used by Flutter internal routes.
class MSXRouteScheme {
  static const String scheme = 'msxpro';
  static const String authority = 'app.com';
  static const String baseUri = '$scheme://$authority';

  /// 推送链接与应用内部链接统一使用同一 Scheme。
  static const Set<String> acceptedSchemes = {scheme};

  static bool isInternalUri(Uri uri) =>
      uri.host == authority && acceptedSchemes.contains(uri.scheme);
}
