class MSXAppVersionModel {
  static final _appStoreProductPath =
      RegExp(r'^/(?:[a-z]{2}/)?app/(?:[^/]+/)?(id[0-9]+)/?$');

  String? url;
  String? description;
  int? build;
  String? version;

  ///提示类型0-强制升级,1-提醒下载,2-无任何提示
  int? alertType;

  /// 后台仅在目标 build 已公开可下载时提供商店地址。
  final Uri? appStoreUpdateUri;

  MSXAppVersionModel({
    this.url,
    this.description,
    this.build,
    this.version,
    this.alertType,
    String? appStoreUrl,
  }) : appStoreUpdateUri = _parseAppStoreUrl(appStoreUrl);

  MSXAppVersionModel.fromMap(Map<String, dynamic> data)
      : appStoreUpdateUri = _parseAppStoreUrl(data['appStoreUrl']) {
    url = data['url'];
    description = data['description'];
    build = data['build'];
    version = data['version'];
    alertType = data['alertType'];
  }

  static Uri? _parseAppStoreUrl(Object? value) {
    if (value is! String) return null;
    final uri = Uri.tryParse(value.trim());
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host != 'apps.apple.com' ||
        uri.userInfo.isNotEmpty ||
        uri.hasPort) {
      return null;
    }

    final product = _appStoreProductPath.firstMatch(uri.path)?.group(1);
    if (product == null) return null;
    // 去掉地区、标题和推广参数，由 App Store 处理用户所在的商店。
    return Uri.https('apps.apple.com', '/app/$product');
  }
}
