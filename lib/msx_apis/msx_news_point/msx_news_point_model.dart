import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_helper.dart';

/// 麦点文章列表条目实体
///
/// 兼容分类文章（`UserArticle`）、精选（`SelectedArticleData`）、搜索（`ArticleSearchData`）、
/// 相关与热搜（`ArticleRelatedData`）以及首页快讯（`HomeMarketArticle`）几种列表结构。
class MSXNewsPointArticleItem {
  final int articleId;
  final String title;
  final String? abstractText;
  final String? coverImgUrl;

  /// 展示时间（毫秒时间戳）：优先最后发布时间 `publish_time`，缺失时为 `ctime`
  final dynamic ctime;

  /// 来源名称，如 `MyStonks`；当前列表接口不下发，为空时 meta 行只显示时间
  final String? source;

  /// 作者名称与头像（交易员类栏目）；当前列表接口不下发
  final String? authorName;
  final String? authorAvatarUrl;

  /// 周期文案，如 `08.03-08.07`；由后端下发，端上不推算，当前列表接口不下发
  final String? periodText;

  /// 季度文案，如 `Q3 2025`；由后端下发，端上不推算，当前列表接口不下发
  final String? quarterText;

  /// 是否为快讯条目：快讯无独立详情页，点击进入快讯时间流
  final bool isFlash;

  const MSXNewsPointArticleItem({
    required this.articleId,
    required this.title,
    this.abstractText,
    this.coverImgUrl,
    this.ctime,
    this.source,
    this.authorName,
    this.authorAvatarUrl,
    this.periodText,
    this.quarterText,
    this.isFlash = false,
  });

  /// 从 JSON 数据解析单篇文章，带有容错与图片 CDN 域名映射
  ///
  /// [isFlash] 由调用方按接口来源指定（首页快讯接口的条目没有类型字段）。
  factory MSXNewsPointArticleItem.fromJson(Map<String, dynamic> json,
      {bool isFlash = false}) {
    final articleId =
        msxNewsPointParseInt(json['article_id'] ?? json['id']) ?? 0;

    final String rawTitle = (json['title'] ?? '').toString().trim();
    final String? rawAbstract = json['abstract']?.toString();
    final author = json['author'];

    return MSXNewsPointArticleItem(
      articleId: articleId,
      title: rawTitle,
      abstractText: rawAbstract?.trim(),
      coverImgUrl: MSXNewsPointHelper.normalizeImageUrl(_firstText(json, const [
        'h5_cover_img_url',
        'h5_cover_img',
        'cover_img_url',
        'handpick_img_url',
      ])),
      ctime: msxNewsPointResolveTime(json),
      source: _optionalText(json['source']),
      authorName: author is Map
          ? _optionalText(author['name'])
          : _optionalText(author),
      authorAvatarUrl: author is Map
          ? MSXNewsPointHelper.normalizeImageUrl(
              _optionalText(author['avatar']))
          : null,
      periodText: _optionalText(json['period']),
      quarterText: _optionalText(json['quarter']),
      isFlash: isFlash,
    );
  }

  /// 空白字符串统一视为缺失，避免渲染出只有分隔符的 meta 行
  static String? _optionalText(dynamic raw) {
    if (raw is! String && raw is! num) return null;
    final value = raw.toString().trim();
    return value.isEmpty ? null : value;
  }

  /// 按优先级取第一个非空字段
  static String? _firstText(Map<String, dynamic> json, List<String> keys) {
    for (final key in keys) {
      final value = _optionalText(json[key]);
      if (value != null) return value;
    }
    return null;
  }

  Map<String, dynamic> toJson() => {
        'article_id': articleId,
        'title': title,
        'abstract': abstractText,
        'h5_cover_img_url': coverImgUrl,
        'publish_time': ctime,
      };
}

/// 取文章展示时间：`publish_time` 为正数时优先，否则回退 `ctime`（均为毫秒时间戳）
dynamic msxNewsPointResolveTime(Map<String, dynamic> json) {
  final publishTime = json['publish_time'];
  if (publishTime is num && publishTime > 0) return publishTime;
  return json['ctime'];
}

/// 解析文章列表，过滤掉无有效标题的文章项；[raw] 为 null 时返回空列表
List<MSXNewsPointArticleItem> msxNewsPointParseArticleList(dynamic raw,
    {bool isFlash = false}) {
  final List<MSXNewsPointArticleItem> items = [];
  if (raw is List) {
    for (final element in raw) {
      if (element is Map<String, dynamic>) {
        final item = MSXNewsPointArticleItem.fromJson(element, isFlash: isFlash);
        if (item.title.isNotEmpty) {
          items.add(item);
        }
      }
    }
  }
  return items;
}

/// 麦点文章分类分组实体（包含分组标题、展示配置与文章列表）
class MSXNewsPointSection {
  final String title;
  final List<MSXNewsPointArticleItem> articleList;

  /// 分类 key，用于 More 跳转；为空时不展示 More（如精选区块）
  final String classKey;

  /// 区块展示配置，缺省使用默认右图卡配置
  final MSXNewsPointSectionConfig config;

  const MSXNewsPointSection({
    required this.title,
    required this.articleList,
    this.classKey = '',
    this.config = MSXNewsPointSectionConfig.fallback,
  });

  /// 按配置的最大条数截断后的展示列表
  List<MSXNewsPointArticleItem> get visibleArticles =>
      articleList.take(config.maxItems).toList();

  /// 是否可进入 More 列表
  bool get hasMore => classKey.isNotEmpty;

  /// 替换文章列表（Market News 区块由快讯接口补齐内容）
  MSXNewsPointSection copyWith({List<MSXNewsPointArticleItem>? articleList}) =>
      MSXNewsPointSection(
        title: title,
        articleList: articleList ?? this.articleList,
        classKey: classKey,
        config: config,
      );

  /// 从 `classify-position` 的分类项解析区块；缺少标题或 key 时返回 null
  ///
  /// 文章为空的区块也会返回，由调用方决定丢弃还是补齐（快讯分类的文章不在该接口内）。
  static MSXNewsPointSection? fromJson(Map<String, dynamic> json) {
    final classify = MSXNewsPointClassify.fromJson(json);
    if (classify == null) return null;
    return MSXNewsPointSection(
      title: classify.name,
      articleList: msxNewsPointParseArticleList(json['article_list']),
      classKey: classify.classKey,
      config: classify.config,
    );
  }
}
