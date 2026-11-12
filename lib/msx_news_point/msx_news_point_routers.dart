import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_apis/msx_news_point/msx_news_point_classify_model.dart';
import 'package:msx/msx_news_point/views/msx_news_point_detail_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_flash_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_search_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_section_page.dart';
import 'package:msx/msx_news_point/utils/msx_news_point_url_interceptor.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';

/// 麦点模块路由管理器
/// 定义首页、Section 列表、快讯时间流、搜索与详情页路由及统一页面跳转方法
class MSXNewsPointRouters {
  MSXNewsPointRouters._();

  /// 麦点首页路由路径（可选 query 参数 class_key）
  static const String newsPointPath = '/news_point';

  /// 麦点文章详情页路由路径（接收 query 参数 id）
  static const String newsPointDetailPath = '/news_point/detail';

  /// 麦点 Section 列表页路由路径（接收 query 参数 class_key，展示配置通过 extra 传入）
  static const String newsPointSectionPath = '/news_point/section';

  /// 麦点市场快讯时间流路由路径
  static const String newsPointFlashPath = '/news_point/flash';

  /// 麦点搜索页路由路径
  static const String newsPointSearchPath = '/news_point/search';

  /// 麦点路由清单（供主路由注册使用）
  static final List<GoRoute> routersList = [
    GoRoute(
      path: newsPointPath,
      builder: (context, state) {
        // 可选 class_key：外部直达某个分类，缺失或为空时为聚合分类
        return MSXNewsPointPage(
          initialClassKey: (state.queryParams['class_key'] ?? '').trim(),
        );
      },
    ),
    GoRoute(
      path: newsPointDetailPath,
      builder: (context, state) {
        final rawId = state.queryParams['id'] ?? '';
        final id = int.tryParse(rawId) ?? 0;
        return MSXNewsPointDetailPage(articleId: id);
      },
    ),
    GoRoute(
      path: newsPointSectionPath,
      builder: (context, state) {
        // class_key 缺失或为空时由页面展示错误态；深链没有 extra 时使用默认展示配置。
        // 精选标记随 extra 配置传入（首页 Featured 的 More）。
        final config = state.extra is MSXNewsPointSectionConfig
            ? state.extra as MSXNewsPointSectionConfig
            : MSXNewsPointSectionConfig.fallback;
        return MSXNewsPointSectionPage(
          classKey: (state.queryParams['class_key'] ?? '').trim(),
          config: config,
          isFeatured: config.isFeatured,
        );
      },
    ),
    GoRoute(
      path: newsPointFlashPath,
      builder: (context, state) => const MSXNewsPointFlashPage(),
    ),
    GoRoute(
      path: newsPointSearchPath,
      builder: (context, state) => const MSXNewsPointSearchPage(),
    ),
  ];

  /// 打开麦点首页（可选透传分类标识 `classKey`）
  static void open(BuildContext context, {String? classKey}) {
    final key = classKey?.trim() ?? '';
    if (key.isNotEmpty) {
      context.push('$newsPointPath?class_key=${Uri.encodeQueryComponent(key)}');
    } else {
      context.push(newsPointPath);
    }
  }

  /// 麦点首页的 App 内链：`msxpro://app.com/news_point`（可选带 `class_key`）
  static String newsPointAppUri({String? classKey}) {
    final key = classKey?.trim() ?? '';
    if (key.isNotEmpty) {
      return '${MSXRouteScheme.baseUri}$newsPointPath?class_key=${Uri.encodeQueryComponent(key)}';
    }
    return '${MSXRouteScheme.baseUri}$newsPointPath';
  }

  /// 供 App 统一路由（推送、Banner、Web、内链）打开麦点首页（可选透传 `class_key`）
  static void openFromLink(
    BuildContext context,
    Map<String, String>? queries,
  ) {
    final classKey = (queries?['class_key'] ?? '').trim();
    open(context, classKey: classKey.isNotEmpty ? classKey : null);
  }

  /// 打开麦点文章详情页
  static void openDetail(BuildContext context, int articleId) {
    context.push('$newsPointDetailPath?id=$articleId');
  }

  /// 解析 App 内链（`msxpro://app.com/news_point/detail?id=23`）携带的文章 ID，
  /// 缺失、非数字或非正整数时返回 null
  static int? parseDetailId(Map<String, String>? queries) {
    final id = int.tryParse((queries?['id'] ?? '').trim());
    return id != null && id > 0 ? id : null;
  }

  /// 文章详情的 App 内链：`msxpro://app.com/news_point/detail?id={id}`
  static String detailAppUri(int articleId) =>
      '${MSXRouteScheme.baseUri}$newsPointDetailPath?id=$articleId';

  /// 兼容网页文章详情路径，转换为文章详情 App 内链
  ///
  /// 支持 `/news-details/23`（可带 query）、`msxpro://app.com/news-details/23`
  /// 及旧版 `jcappinternal://jcapp.com/news-details/23`，统一转换为
  /// `msxpro://app.com/news_point/detail?id=23`；原链接中 id 以外的参数不保留。
  /// 非上述格式、指向其他域名或文章 ID 非法时返回 null。
  static String? convertLegacyDetailLink(String? link) {
    final raw = link?.trim() ?? '';
    if (raw.isEmpty) return null;
    final uri = Uri.tryParse(MSXRouteScheme.normalizeLegacyUri(raw) ?? raw);
    if (uri == null) return null;

    // 只接受站内相对路径或 App 内链，`//host/...`、http(s) 等其他域名链接不做转换
    final isRelativePath = !uri.hasScheme && uri.host.isEmpty;
    if (!isRelativePath && !MSXRouteScheme.isInternalUri(uri)) return null;

    final id = MSXNewsPointUrlInterceptor.articleIdFromPath(uri.path);
    return id == null ? null : detailAppUri(id);
  }

  /// 供 App 统一路由（推送、Banner、富文本中的 App 内链）打开文章详情；
  /// 文章 ID 非法时不跳转并返回 false，避免进入空白详情页
  static bool openDetailFromLink(
    BuildContext context,
    Map<String, String>? queries,
  ) {
    final id = parseDetailId(queries);
    if (id == null) return false;
    openDetail(context, id);
    return true;
  }

  /// 打开 Section 列表页，携带首页区块的展示配置
  static void openSection(
    BuildContext context, {
    required String classKey,
    MSXNewsPointSectionConfig config = MSXNewsPointSectionConfig.fallback,
  }) {
    context.push(
        '$newsPointSectionPath?class_key=${Uri.encodeQueryComponent(classKey)}',
        extra: config);
  }

  /// 打开市场快讯时间流
  static void openFlash(BuildContext context) {
    context.push(newsPointFlashPath);
  }

  /// 打开麦点搜索页
  static void openSearch(BuildContext context) {
    context.push(newsPointSearchPath);
  }
}
