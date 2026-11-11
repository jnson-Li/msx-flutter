import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 麦点文章列表条目实体
class MSXNewsPointArticleItem {
  final int articleId;
  final String title;
  final String? abstractText;
  final String? coverImgUrl;
  final dynamic ctime;

  const MSXNewsPointArticleItem({
    required this.articleId,
    required this.title,
    this.abstractText,
    this.coverImgUrl,
    this.ctime,
  });

  /// 从 JSON 数据解析单篇文章，带有容错与图片 CDN 域名映射
  factory MSXNewsPointArticleItem.fromJson(Map<String, dynamic> json) {
    final rawId = json['article_id'] ?? json['id'] ?? 0;
    final int articleId = rawId is int ? rawId : int.tryParse('$rawId') ?? 0;

    final String rawTitle = (json['title'] ?? '').toString().trim();
    final String? rawAbstract = json['abstract']?.toString();
    final String? rawCover = json['h5_cover_img_url']?.toString();

    return MSXNewsPointArticleItem(
      articleId: articleId,
      title: rawTitle,
      abstractText: rawAbstract?.trim(),
      coverImgUrl: MSXNewsPointHelper.normalizeImageUrl(rawCover),
      ctime: json['ctime'],
    );
  }

  Map<String, dynamic> toJson() => {
        'article_id': articleId,
        'title': title,
        'abstract': abstractText,
        'h5_cover_img_url': coverImgUrl,
        'ctime': ctime,
      };
}

/// 麦点文章分类分组实体（包含分组标题与文章列表）
class MSXNewsPointSection {
  final String title;
  final List<MSXNewsPointArticleItem> articleList;

  const MSXNewsPointSection({
    required this.title,
    required this.articleList,
  });

  /// 从 JSON 解析分类分组，对缺少标题或文章全空的分类做丢弃容错
  static MSXNewsPointSection? fromJson(Map<String, dynamic> json) {
    // 1. 提取多语言分类标题：优先从 langs 数组的 content 中获取
    String sectionTitle = '';
    final langs = json['langs'];
    if (langs is List && langs.isNotEmpty) {
      final firstLang = langs.first;
      if (firstLang is Map) {
        sectionTitle = (firstLang['content'] ?? '').toString().trim();
      }
    }
    if (sectionTitle.isEmpty) {
      sectionTitle = (json['title'] ?? json['name'] ?? '').toString().trim();
    }

    // 2. 提取文章列表，过滤掉无有效标题的文章项
    final List<MSXNewsPointArticleItem> items = [];
    final rawArticleList = json['article_list'];
    if (rawArticleList is List) {
      for (final raw in rawArticleList) {
        if (raw is Map<String, dynamic>) {
          final item = MSXNewsPointArticleItem.fromJson(raw);
          if (item.title.isNotEmpty) {
            items.add(item);
          }
        }
      }
    }

    // 若分类标题为空或分类下没有任何有效文章，则返回 null 以便外层整体过滤丢弃
    if (sectionTitle.isEmpty || items.isEmpty) {
      return null;
    }

    return MSXNewsPointSection(
      title: sectionTitle,
      articleList: items,
    );
  }
}
