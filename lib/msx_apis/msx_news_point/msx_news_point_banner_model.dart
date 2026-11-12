import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 麦点顶部 Hero 轮播图（`banner/page` 的 `BannerData`）
class MSXNewsPointBanner {
  final int id;

  /// 标题：接口已按请求语言返回 zh / en 文案，取第一项
  final String title;

  /// 中文（简 / 繁）界面使用的图片：H5 图优先
  final String? zhImageUrl;

  /// 其他语言界面使用的图片：英文 H5 图优先
  final String? enImageUrl;

  /// 分类英文名（接口 `class_name`），作为左上角标签展示
  final String? brand;

  /// 左下角胶囊按钮文案；当前接口不下发
  final String? actionText;

  /// App 专属跳转链接（接口 `app_link_url`）
  final String? appLinkUrl;

  /// Web / 网页跳转链接（接口 `link_url`）
  final String? linkUrl;

  /// 跳转链接：取 App 专属跳转链接（接口 `app_link_url`），缺失时回退 `link_url`
  final String? link;

  const MSXNewsPointBanner({
    required this.id,
    required this.title,
    this.zhImageUrl,
    this.enImageUrl,
    this.brand,
    this.actionText,
    this.appLinkUrl,
    this.linkUrl,
    String? link,
  }) : link = link ?? appLinkUrl ?? linkUrl;

  /// 按界面语言选择图片：中文界面优先中文图，其他语言优先英文图，缺失时互相回退
  String? imageUrlFor({required bool chinese}) {
    final primary = chinese ? zhImageUrl : enImageUrl;
    final secondary = chinese ? enImageUrl : zhImageUrl;
    return primary ?? secondary;
  }

  /// 解析单张 Banner，既无图片又无标题时返回 null 以便过滤
  static MSXNewsPointBanner? fromJson(Map json) {
    final title = _firstLangContent(json['title']);
    final zhImage = _image(json, const ['h5_img_url', 'img_url']);
    final enImage = _image(json, const ['en_h5_img_url', 'en_img_url']);
    if (title.isEmpty && zhImage == null && enImage == null) return null;

    final appLink = _cleanUrl(json['app_link_url']);
    final linkUrl = _cleanUrl(json['link_url']);
    final brand = json['class_name']?.toString().trim();
    return MSXNewsPointBanner(
      id: msxNewsPointParseInt(json['id']) ?? 0,
      title: title,
      zhImageUrl: zhImage,
      enImageUrl: enImage,
      brand: brand == null || brand.isEmpty ? null : brand,
      appLinkUrl: appLink,
      linkUrl: linkUrl,
      link: appLink ?? linkUrl,
    );
  }

  static String? _cleanUrl(dynamic raw) {
    final value = raw?.toString().trim();
    return (value == null || value.isEmpty) ? null : value;
  }

  /// 多语言数组（`[{lang_key, content}]`）取第一项内容，兼容直接字符串
  static String _firstLangContent(dynamic raw) {
    if (raw is String) return raw.trim();
    if (raw is List && raw.isNotEmpty && raw.first is Map) {
      return ((raw.first as Map)['content'] ?? '').toString().trim();
    }
    return '';
  }

  /// 按优先级取第一张非空图片并做 CDN 映射
  static String? _image(Map json, List<String> keys) {
    for (final key in keys) {
      final value = json[key]?.toString().trim();
      if (value != null && value.isNotEmpty) {
        return MSXNewsPointHelper.normalizeImageUrl(value);
      }
    }
    return null;
  }
}
