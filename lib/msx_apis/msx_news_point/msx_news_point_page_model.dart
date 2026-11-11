import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';

/// 麦点分页结果
class MSXNewsPointPageResult<T> {
  final List<T> list;
  final int page;
  final bool hasMore;

  const MSXNewsPointPageResult({
    required this.list,
    required this.page,
    required this.hasMore,
  });

  /// 解析 `PageOK` 分页结构 `{list, count, pageIndex, pageSize}`
  ///
  /// - `count` 为总数，但接口超出末页时会返回 0，因此只用来判断「已加载到总数」，不单独判定结束；
  /// - 本页原始条数不足 [size] 时视为没有更多；
  /// - [itemParser] 返回 null 的条目会被过滤，但仍计入原始条数，避免误判没有更多。
  static MSXNewsPointPageResult<T> fromJson<T>(
    dynamic result, {
    required int page,
    required int size,
    required T? Function(Map<String, dynamic> json) itemParser,
  }) {
    List? rawList;
    int? count;
    if (result is Map) {
      rawList = result['list'] is List ? result['list'] as List : null;
      count = msxNewsPointParseInt(result['count']);
    } else if (result is List) {
      rawList = result;
    }

    final items = <T>[];
    for (final raw in rawList ?? const []) {
      if (raw is Map<String, dynamic>) {
        final item = itemParser(raw);
        if (item != null) items.add(item);
      }
    }

    final rawCount = rawList?.length ?? 0;
    final pageFull = size > 0 && rawCount >= size;
    final belowTotal = count == null || count <= 0 || page * size < count;
    return MSXNewsPointPageResult<T>(
      list: items,
      page: page,
      hasMore: pageFull && belowTotal,
    );
  }
}
