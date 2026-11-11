import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 麦点文章详情实体模型
class MSXNewsPointDetailModel {
  final int id;
  final String title;
  final String abstractText;
  final String contentHtml;
  final dynamic ctime;

  const MSXNewsPointDetailModel({
    required this.id,
    required this.title,
    required this.abstractText,
    required this.contentHtml,
    this.ctime,
  });

  /// 从多语言数组或直接字符串中安全提取第一项文本内容
  static String _extractFirstContent(dynamic field) {
    if (field == null) return '';
    if (field is String) return field.trim();
    if (field is List && field.isNotEmpty) {
      final first = field.first;
      if (first is Map) {
        return (first['content'] ?? '').toString().trim();
      }
      return first.toString().trim();
    }
    return '';
  }

  /// 从接口 JSON 解析文章详情，并完成 HTML 预清洗与 CDN 域名替换
  factory MSXNewsPointDetailModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['id'] ?? json['article_id'] ?? 0;
    final int articleId = rawId is int ? rawId : int.tryParse('$rawId') ?? 0;

    final title = _extractFirstContent(json['title']);
    final abstractText = _extractFirstContent(json['abstract']);
    final rawHtml = _extractFirstContent(json['content']);

    return MSXNewsPointDetailModel(
      id: articleId,
      title: title,
      abstractText: abstractText,
      contentHtml: MSXNewsPointHelper.normalizeContentHtml(rawHtml),
      ctime: json['ctime'],
    );
  }
}
