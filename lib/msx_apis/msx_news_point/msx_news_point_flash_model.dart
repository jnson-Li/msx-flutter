import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';

/// 麦点市场快讯条目（`market-classify-page` 的 `MarketArticleItem`）
///
/// 接口只返回纯文本摘要，没有 HTML 正文；收起态按 3 行截断，展开为本地切换显示完整摘要。
class MSXNewsPointFlash {
  final int id;
  final String title;

  /// 纯文本摘要（接口已清理实体标记）
  final String summary;

  /// 快讯时间（毫秒时间戳，取自快讯 `data_time`）
  final dynamic ctime;

  const MSXNewsPointFlash({
    required this.id,
    required this.title,
    required this.summary,
    this.ctime,
  });

  /// 解析单条快讯，缺少 ID 或标题时返回 null 以便过滤
  static MSXNewsPointFlash? fromJson(Map<String, dynamic> json) {
    final id = msxNewsPointParseInt(json['id'] ?? json['article_id']);
    final title = (json['title'] ?? '').toString().trim();
    if (id == null || id <= 0 || title.isEmpty) return null;

    return MSXNewsPointFlash(
      id: id,
      title: title,
      summary: (json['summary'] ?? '').toString().trim(),
      ctime: msxNewsPointResolveTime(json),
    );
  }
}
