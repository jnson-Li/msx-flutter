import 'package:flutter/foundation.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_banner_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_detail_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_flash_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_page_model.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_quote_model.dart';
import 'package:msx/msx_common/msx_request/msx_http_request.dart';

/// 麦点底层请求执行器签名（便于单元测试与 mock 数据注入）
typedef MSXNewsPointRequestExecutor = Future<dynamic> Function({
  required String path,
  dynamic data,
  bool Function(dynamic error)? apiErrorHandler,
});

/// 麦点网络数据仓库
///
/// 统一管理麦点分类、Banner、文章列表、快讯、详情与搜索的接口请求。
/// 接口契约见《麦点资讯接口文档》（2026-11-05）与需求文档第 6 节：
/// 分类以 `class_key` 标识，分页参数为 `pageIndex` / `pageSize`，语言由请求头 `lang` 决定。
class MSXNewsPointRepository {
  /// 单测专用的默认请求执行器：未显式注入 [requestExecutor] 时使用。
  ///
  /// 麦点数据全部走真实接口，生产环境该值始终为 null；仅单测在 setUp 中设置、tearDown 中清空，
  /// 让经路由直达创建的页面（未注入仓储）也能使用测试数据。
  @visibleForTesting
  static MSXNewsPointRequestExecutor? debugDefaultRequestExecutor;

  /// 市场快讯分类的固定 key
  static const String marketFlashClassKey = MSXNewsPointClassify.marketFlashKey;

  /// 全部分类接口
  static const String classifyListPath = '/api/v1/m_point/classify/page';

  /// 分类及其置顶文章接口（首页聚合模式普通区块）
  static const String classifyPositionPath =
      '/api/v1/m_point/classify/classify-position';

  /// 分类文章分页接口
  static const String classifyArticlesPath =
      '/api/v1/m_point/classify/classify-articles';

  /// 首页快讯摘要接口（Market News 要闻盒）
  static const String homeMarketFlashPath =
      '/api/v1/m_point/classify/home-market-classify';

  /// 市场快讯分页接口
  static const String marketFlashPagePath =
      '/api/v1/m_point/classify/market-classify-page';

  /// 精选文章接口（Featured Insights）
  static const String selectedArticlesPath = '/api/v1/m_point/article/selected';

  /// 顶部 Banner 接口
  static const String bannerPath = '/api/v1/m_point/banner/page';

  /// 麦点 Hero 使用的 Banner 位置（取值待后端确认，需求文档 Q17）
  static const String bannerPosition = '1';

  /// 文章详情接口
  static const String articleDetailPath = '/api/v1/m_point/article/detail';

  /// 详情浏览量统计渠道 key（App 渠道 key 待后端确认，需求文档 Q44）
  static const String detailChannelType = 'other';

  /// 相关文章接口
  static const String relatedArticlesPath = '/api/v1/m_point/article/related';

  /// 文章搜索接口
  static const String searchPath = '/api/v1/m_point/article/search';

  /// 搜索关键词最大长度（接口 trim 后截断到 50 个字符）
  static const int searchKeywordMaxLength = 50;

  /// 热门文章接口
  static const String hotSearchPath = '/api/v1/m_point/article/hot-search';

  /// 行情跑马灯标的接口（美股热门标的，GET；不在麦点接口文档内，临时接口后续会替换）
  static const String tickerSymbolsPath = '/api/v1/stockhome/hot_us';

  /// 麦点币对行情与时段专属接口
  static const String coinDataPath = '/api/v1/m_point/article/coin-data';

  /// 可选的底层请求执行器（便于单元测试 Mock 注入，默认使用 [MSXRequest().post]）
  final MSXNewsPointRequestExecutor? _requestExecutor;

  MSXNewsPointRepository({MSXNewsPointRequestExecutor? requestExecutor})
      : _requestExecutor = requestExecutor ?? debugDefaultRequestExecutor;

  Future<dynamic> _post({
    required String path,
    dynamic data,
    bool Function(dynamic error)? apiErrorHandler,
  }) async {
    final Map<String, dynamic>? postData = data == null
        ? null
        : (data is Map<String, dynamic>
            ? data
            : (data is Map ? Map<String, dynamic>.from(data) : null));
    if (_requestExecutor != null) {
      return _requestExecutor!(
        path: path,
        data: postData,
        apiErrorHandler: apiErrorHandler,
      );
    }
    return MSXRequest().post(
      path: path,
      data: postData,
      apiErrorHandler: apiErrorHandler,
    );
  }

  /// GET 请求：注入执行器时同样走执行器，保证 mock 与单测覆盖
  Future<dynamic> _get({required String path}) async {
    if (_requestExecutor != null) {
      return _requestExecutor!(path: path);
    }
    return MSXRequest().get(path: path);
  }

  /// 从 `{key: [...]}` 或直接数组中取出原始列表；接口空结果可能是 null 或 []
  static List _extractList(dynamic result, {String key = 'list'}) {
    if (result is Map && result[key] is List) return result[key] as List;
    if (result is List) return result;
    return const [];
  }

  /// 获取全部分类（分类弹窗选项），按 `class_key` 去重
  Future<List<MSXNewsPointClassify>> getClassifyList() async {
    final result =
        await _post(path: classifyListPath, data: const <String, dynamic>{});
    final classifies = <MSXNewsPointClassify>[];
    for (final raw in _extractList(result)) {
      if (raw is Map) {
        final classify = MSXNewsPointClassify.fromJson(raw);
        if (classify != null &&
            classifies.every((e) => e.classKey != classify.classKey)) {
          classifies.add(classify);
        }
      }
    }
    return classifies;
  }

  /// 获取分类及其置顶文章（首页聚合模式普通区块）
  ///
  /// 返回的区块可能没有文章（快讯分类的文章不在该接口内），由调用方决定补齐或丢弃。
  /// [placeType] 位置类型，固定 1；[articleSize] 每个分类返回的最大文章数。
  Future<List<MSXNewsPointSection>> getClassifyPosition({
    int placeType = 1,
    int articleSize = 5,
  }) async {
    final result = await _post(
      path: classifyPositionPath,
      data: {'place_type': placeType, 'article_size': articleSize},
    );

    final List<MSXNewsPointSection> sections = [];
    for (final item in _extractList(result)) {
      if (item is Map) {
        final section = MSXNewsPointSection.fromJson(item);
        if (section != null &&
            sections.every((e) => e.classKey != section.classKey)) {
          sections.add(section);
        }
      }
    }
    return sections;
  }

  /// 获取精选文章（Featured Insights）；接口无默认条数，必须传正数
  Future<List<MSXNewsPointArticleItem>> getSelectedArticles(
      {int size = 5}) async {
    if (size <= 0) return const [];
    final result = await _post(path: selectedArticlesPath, data: {'size': size});
    return msxNewsPointParseArticleList(_extractList(result));
  }

  /// 获取首页快讯摘要（Market News 要闻盒），条目标记为快讯
  Future<List<MSXNewsPointArticleItem>> getHomeMarketFlashes(
      {int size = 5}) async {
    final result = await _post(
      path: homeMarketFlashPath,
      data: {'class_key': marketFlashClassKey, 'size': size},
    );
    return msxNewsPointParseArticleList(_extractList(result), isFlash: true);
  }

  /// 获取顶部 Hero 轮播图
  Future<List<MSXNewsPointBanner>> getBanners({int size = 10}) async {
    final result = await _post(
      path: bannerPath,
      data: {'position': bannerPosition, 'size': size},
    );
    final banners = <MSXNewsPointBanner>[];
    for (final raw in _extractList(result)) {
      if (raw is Map) {
        final banner = MSXNewsPointBanner.fromJson(raw);
        if (banner != null) banners.add(banner);
      }
    }
    return banners;
  }

  /// 分页获取分类文章（Section 列表页、首页单类目模式）；空 key 不发起请求
  Future<MSXNewsPointPageResult<MSXNewsPointArticleItem>> getClassifyArticles({
    required String classKey,
    required int page,
    int size = 20,
  }) async {
    if (classKey.trim().isEmpty) {
      return MSXNewsPointPageResult<MSXNewsPointArticleItem>(
          list: const [], page: page, hasMore: false);
    }
    final result = await _post(
      path: classifyArticlesPath,
      data: {'class_key': classKey, 'pageIndex': page, 'pageSize': size},
    );
    return MSXNewsPointPageResult.fromJson<MSXNewsPointArticleItem>(
      result,
      page: page,
      size: size,
      itemParser: (json) {
        final item = MSXNewsPointArticleItem.fromJson(json);
        return item.title.isEmpty ? null : item;
      },
    );
  }

  /// 分页获取市场快讯（快讯时间流）
  Future<MSXNewsPointPageResult<MSXNewsPointFlash>> getMarketFlashPage({
    required int page,
    int size = 20,
  }) async {
    final result = await _post(
      path: marketFlashPagePath,
      data: {
        'class_key': marketFlashClassKey,
        'pageIndex': page,
        'pageSize': size,
      },
    );
    return MSXNewsPointPageResult.fromJson<MSXNewsPointFlash>(
      result,
      page: page,
      size: size,
      itemParser: MSXNewsPointFlash.fromJson,
    );
  }

  /// 获取文章详情；文章不存在（接口返回全零对象）时返回 null
  ///
  /// [id] 文章 ID；[channelType] 浏览量统计渠道 key，无法识别的渠道接口不计数
  Future<MSXNewsPointDetailModel?> getArticleDetail({
    required int id,
    String channelType = detailChannelType,
  }) async {
    if (id <= 0) return null;

    final result = await _post(
      path: articleDetailPath,
      data: {'id': id, 'channel_type': channelType},
      apiErrorHandler: (error) => true, // 详情加载失败由业务页面控制展示重试态
    );

    if (result is! Map) return null;
    return MSXNewsPointDetailModel.fromJson(result);
  }

  /// 获取相关文章（同分类最新文章），失败时由调用方隐藏该区块
  Future<List<MSXNewsPointArticleItem>> getRelatedArticles({
    required int articleId,
    int size = 5,
  }) async {
    if (articleId <= 0) return [];
    final result = await _post(
      path: relatedArticlesPath,
      data: {'id': articleId, 'size': size},
      apiErrorHandler: (error) => true, // 相关文章是辅助区块，失败不弹全局错误
    );
    return msxNewsPointParseArticleList(_extractList(result, key: 'articles'))
        .where((e) => e.articleId != articleId)
        .toList();
  }

  /// 搜索文章：接口按当前语言标题模糊匹配、不分页，只请求第 1 页
  ///
  /// 空关键词或 [page] 大于 1 时不发起请求；关键词超长时按接口规则截断到 50 个字符。
  Future<MSXNewsPointPageResult<MSXNewsPointArticleItem>> searchArticles({
    required String keyword,
    int page = 1,
    int size = 20,
  }) async {
    final trimmed = keyword.trim();
    if (trimmed.isEmpty || page > 1) {
      return MSXNewsPointPageResult<MSXNewsPointArticleItem>(
          list: const [], page: page, hasMore: false);
    }
    final runes = trimmed.runes;
    final limited = runes.length > searchKeywordMaxLength
        ? String.fromCharCodes(runes.take(searchKeywordMaxLength))
        : trimmed;
    final result = await _post(
      path: searchPath,
      data: {'keyword': limited, 'size': size},
    );
    return MSXNewsPointPageResult<MSXNewsPointArticleItem>(
      list: msxNewsPointParseArticleList(
          _extractList(result, key: 'articles')),
      page: page,
      hasMore: false,
    );
  }

  /// 获取行情跑马灯标的（`data` 为数组），按交易对去重，缺少 symbol 的条目丢弃
  Future<List<MSXNewsPointTickerSymbol>> getTickerSymbols() async {
    final result = await _get(path: tickerSymbolsPath);
    final symbols = <MSXNewsPointTickerSymbol>[];
    for (final raw in _extractList(result)) {
      final symbol = MSXNewsPointTickerSymbol.fromJson(raw);
      if (symbol != null &&
          symbols.every((e) => e.symbolKey != symbol.symbolKey)) {
        symbols.add(symbol);
      }
    }
    return symbols;
  }

  /// 获取热门文章（运营标记的热门，不是搜索词统计）
  Future<List<MSXNewsPointArticleItem>> getHotSearch({int size = 10}) async {
    final result = await _post(path: hotSearchPath, data: {'size': size});
    return msxNewsPointParseArticleList(_extractList(result));
  }

  /// 获取指定标的的最新行情与时段报价（麦点专属 HTTP 接口，轮询由行情控制器负责）
  Future<List<MSXNewsPointQuote>> getCoinData(
      List<Map<String, dynamic>> coins) async {
    if (coins.isEmpty) return const [];
    final result = await _post(
      path: coinDataPath,
      data: {'coins': coins},
      apiErrorHandler: (error) => true,
    );
    final rawList = _extractList(result);
    final quotes = <MSXNewsPointQuote>[];
    for (final raw in rawList) {
      if (raw is Map) {
        final quote = msxNewsPointQuoteFromCoinData(raw);
        if (quote != null) quotes.add(quote);
      }
    }
    return quotes;
  }
}
