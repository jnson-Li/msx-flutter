import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_news_point/views/msx_news_point_detail_page.dart';
import 'package:msx/msx_news_point/views/msx_news_point_page.dart';

/// 麦点模块路由管理器
/// 定义列表页与详情页内部路由及统一页面跳转方法
class MSXNewsPointRouters {
  MSXNewsPointRouters._();

  /// 麦点资讯列表页路由路径
  static const String newsPointPath = '/news_point';

  /// 麦点文章详情页路由路径（接收 query 参数 id）
  static const String newsPointDetailPath = '/news_point/detail';

  /// 麦点路由清单（供主路由注册使用）
  static final List<GoRoute> routersList = [
    GoRoute(
      path: newsPointPath,
      builder: (context, state) => const MSXNewsPointPage(),
    ),
    GoRoute(
      path: newsPointDetailPath,
      builder: (context, state) {
        final rawId = state.queryParams['id'] ?? '';
        final id = int.tryParse(rawId) ?? 0;
        return MSXNewsPointDetailPage(articleId: id);
      },
    ),
  ];

  /// 打开麦点资讯列表页
  static void open(BuildContext context) {
    context.push(newsPointPath);
  }

  /// 打开麦点文章详情页
  static void openDetail(BuildContext context, int articleId) {
    context.push('$newsPointDetailPath?id=$articleId');
  }
}
