import 'package:intl/intl.dart';

/// 列表每页条数。接口默认 20，详情页按产品要求固定请求 10 条。
const int msxRwaContentPageSize = 10;

/// 距离底部小于这个距离时加载下一页，避免必须停在最后一个像素。
const double msxRwaContentLoadMoreExtent = 48;

const String msxRwaSpotContentPagePath =
    '/ex/spot/market/public/rwa/content/page';
const String msxRwaSpotContentDetailPath =
    '/ex/spot/market/public/rwa/content/detail';
const String msxRwaFuturesContentPagePath =
    '/ex/future-u/market/public/rwa/content/page';
const String msxRwaFuturesContentDetailPath =
    '/ex/future-u/market/public/rwa/content/detail';

/// 新闻和研报共用列表、详情结构，只靠这个参数分开查询。
enum MSXRwaContentKind {
  news('NEWS'),
  research('RESEARCH');

  const MSXRwaContentKind(this.apiValue);

  final String apiValue;
}

/// 现货和合约的字段相同，路径不同。
enum MSXRwaContentMarket { spot, futures }

/// K 线股票页走现货内容，RWA 合约页走合约内容。
MSXRwaContentMarket msxRwaContentMarketOf({required bool futures}) {
  if (futures) {
    return MSXRwaContentMarket.futures;
  }
  return MSXRwaContentMarket.spot;
}

String msxRwaContentPagePath(MSXRwaContentMarket market) {
  switch (market) {
    case MSXRwaContentMarket.spot:
      return msxRwaSpotContentPagePath;
    case MSXRwaContentMarket.futures:
      return msxRwaFuturesContentPagePath;
  }
}

String msxRwaContentDetailPath(MSXRwaContentMarket market) {
  switch (market) {
    case MSXRwaContentMarket.spot:
      return msxRwaSpotContentDetailPath;
    case MSXRwaContentMarket.futures:
      return msxRwaFuturesContentDetailPath;
  }
}

/// 列表接近底部。没有可滚动距离时不算，避免首屏把后面的页一次性拉完。
bool msxRwaContentNearBottom({
  required double pixels,
  required double maxScrollExtent,
}) {
  if (maxScrollExtent <= 0) {
    return false;
  }
  return pixels >= maxScrollExtent - msxRwaContentLoadMoreExtent;
}

/// 列表还没撑出滚动范围，用户已经停在底部，可以继续要下一页。
bool msxRwaContentViewportUnfilled(double maxScrollExtent) {
  return maxScrollExtent <= 0;
}

/// 满页并且已加载条数还没到总数时，才还有下一页。总数缺失时只看这一页是否满页。
bool msxRwaContentHasMore({
  required int loadedCount,
  required int? total,
  required int pageSize,
  required int returnedCount,
}) {
  if (returnedCount <= 0 || returnedCount < pageSize) {
    return false;
  }
  if (total != null && loadedCount >= total) {
    return false;
  }
  return true;
}

/// 详情正文优先用接口 `body`。正文为空时回退列表摘要。
String msxRwaContentDetailText({String? body, required String summary}) {
  final text = body?.trim() ?? '';
  if (text.isNotEmpty) {
    return text;
  }
  return summary.trim();
}

String msxRwaContentTimeText(int publishedAt) {
  if (publishedAt <= 0) {
    return '--';
  }
  return DateFormat('yyyy-MM-dd HH:mm').format(
    DateTime.fromMillisecondsSinceEpoch(publishedAt),
  );
}

/// 新闻、研报列表中的一条。详情正文不在列表接口里。
class MSXRwaContentItem {
  const MSXRwaContentItem({
    required this.id,
    required this.contentType,
    required this.title,
    required this.summary,
    required this.source,
    required this.author,
    required this.publisher,
    required this.sourceUrl,
    required this.imageUri,
    required this.publishedAt,
  });

  final int id;
  final String contentType;
  final String title;
  final String summary;
  final String source;
  final String author;
  final String publisher;
  final String sourceUrl;
  final String imageUri;
  final int publishedAt;

  String get timeText => msxRwaContentTimeText(publishedAt);

  static MSXRwaContentItem? tryParse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      return null;
    }
    final id = _asInt(map['id']);
    if (id == null || id <= 0) {
      return null;
    }
    return MSXRwaContentItem(
      id: id,
      contentType: _asString(map['contentType']),
      title: _asString(map['title']),
      summary: _asString(map['summary']),
      source: _asString(map['source']),
      author: _asString(map['author']),
      publisher: _asString(map['publisher']),
      sourceUrl: _asString(map['sourceUrl']),
      imageUri: _asString(map['imageUri']),
      publishedAt: _asInt(map['publishedAt']) ?? 0,
    );
  }
}

class MSXRwaContentPage {
  const MSXRwaContentPage({
    required this.total,
    required this.page,
    required this.size,
    required this.list,
    required this.returnedCount,
  });

  final int? total;
  final int page;
  final int size;
  final List<MSXRwaContentItem> list;

  /// 响应 `list` 的原始行数，包含被跳过的无效行，用来判断这一页是否满页。
  final int returnedCount;

  static MSXRwaContentPage parse(
    dynamic raw, {
    int page = 1,
    int size = msxRwaContentPageSize,
  }) {
    if (raw == null) {
      return MSXRwaContentPage(
        total: 0,
        page: page,
        size: size,
        list: const [],
        returnedCount: 0,
      );
    }
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('rwa content page is not an object');
    }
    final rows = map['list'];
    final items = <MSXRwaContentItem>[];
    final seen = <int>{};
    var returnedCount = 0;
    if (rows is List) {
      returnedCount = rows.length;
      for (final row in rows) {
        final item = MSXRwaContentItem.tryParse(row);
        if (item != null && seen.add(item.id)) {
          items.add(item);
        }
      }
    }
    return MSXRwaContentPage(
      total: map.containsKey('total') ? _asInt(map['total']) : null,
      page: _asInt(map['page']) ?? page,
      size: _asInt(map['size']) ?? size,
      list: items,
      returnedCount: returnedCount,
    );
  }
}

class MSXRwaContentDetail {
  const MSXRwaContentDetail({
    required this.item,
    required this.body,
    required this.symbols,
  });

  final MSXRwaContentItem item;
  final String body;
  final List<String> symbols;

  static MSXRwaContentDetail parse(dynamic raw) {
    final map = _asMap(raw);
    if (map == null) {
      throw const FormatException('rwa content detail is not an object');
    }
    final item = MSXRwaContentItem.tryParse(map);
    if (item == null) {
      throw const FormatException('rwa content detail missing id');
    }
    return MSXRwaContentDetail(
      item: item,
      body: _asString(map['body']),
      symbols: _asStringList(map['symbols']),
    );
  }
}

/// 下一页拼到已有列表后面，并按内容 id 去掉重复行。
List<MSXRwaContentItem> msxRwaContentAppend(
  List<MSXRwaContentItem> current,
  List<MSXRwaContentItem> incoming,
) {
  if (incoming.isEmpty) {
    return current;
  }
  final seen = <int>{for (final item in current) item.id};
  final next = <MSXRwaContentItem>[...current];
  for (final item in incoming) {
    if (seen.add(item.id)) {
      next.add(item);
    }
  }
  return next;
}

abstract class MSXRwaContentSource {
  Future<MSXRwaContentPage> fetchPage({
    required MSXRwaContentMarket market,
    required String symbol,
    required MSXRwaContentKind kind,
    required int page,
    int size = msxRwaContentPageSize,
  });

  Future<MSXRwaContentDetail> fetchDetail({
    required MSXRwaContentMarket market,
    required int id,
  });
}

Map<String, dynamic>? _asMap(dynamic raw) {
  if (raw is Map<String, dynamic>) {
    return raw;
  }
  if (raw is Map) {
    return Map<String, dynamic>.from(raw);
  }
  return null;
}

int? _asInt(dynamic value) {
  if (value is int) {
    return value;
  }
  if (value is num) {
    return value.toInt();
  }
  if (value is String) {
    return int.tryParse(value.trim());
  }
  return null;
}

String _asString(dynamic value) {
  if (value == null) {
    return '';
  }
  return value.toString();
}

List<String> _asStringList(dynamic raw) {
  if (raw is! List) {
    return const [];
  }
  final values = <String>[];
  for (final item in raw) {
    final text = item?.toString().trim() ?? '';
    if (text.isNotEmpty) {
      values.add(text);
    }
  }
  return values;
}
