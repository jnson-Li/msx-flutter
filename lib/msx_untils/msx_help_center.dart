import 'package:msx/msx_common/msx_app_info_manager.dart';

class MSXHelpCenter {
  MSXHelpCenter._();

  static String get helpCenterUrl {
    final appInfo = MSXAppInfoManager();
    return '${appInfo.getScheme()}://${appInfo.h5Host}/${appInfo.getHelpCenterLang()}/help-center?hidNav=true';
  }

  static final _localeSegment = RegExp(r'^[a-z]{2,3}(?:-[A-Za-z0-9]{2,8})*$');

  /// 仅当前线路的站内帮助中心可分享，页面语言可以与当前 App 语言不同。
  static bool isHelpCenterPage(Uri uri) {
    final appInfo = MSXAppInfoManager();
    final segments = uri.pathSegments;
    return uri.scheme == appInfo.getScheme() &&
        uri.hasAuthority &&
        uri.origin == '${appInfo.getScheme()}://${appInfo.h5Host}' &&
        segments.length >= 2 &&
        _localeSegment.hasMatch(segments[0]) &&
        segments[1] == 'help-center';
  }

  /// 搜索公告使用接口提供的三个路径段；缺失或非法值不能拼成详情地址。
  static String? announcementUrl(Map<String, dynamic> metadata) {
    final segments = <String>[];
    for (final field in ['categoryUrlSlug', 'urlSlug', 'uniqueId']) {
      final value = metadata[field];
      if (value is! String && !(field == 'uniqueId' && value is int)) {
        return null;
      }
      final segment = value.toString().trim();
      if (segment.isEmpty || segment == '.' || segment == '..' ||
          RegExp(r'[\x00-\x1f\x7f]').hasMatch(segment)) {
        return null;
      }
      segments.add(segment);
    }
    // 沿用帮助中心的线路、语言与导航配置，各字段独立编码以隔离路径和查询字符。
    final base = Uri.parse(helpCenterUrl);
    return base.replace(pathSegments: [
      ...base.pathSegments,
      'announcement',
      ...segments,
    ]).toString();
  }
}
