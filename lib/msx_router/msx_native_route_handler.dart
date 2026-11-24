import 'dart:async';

import 'package:go_router/go_router.dart';
import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_futures/msx_core/msx_futures_core.dart';
import 'package:msx/msx_router/msx_route_scheme.dart';
import 'package:msx/msx_routers_host.dart';
import 'package:msx/msx_uri_routers.dart';
import 'package:msx/msx_router/msx_route_mapping.dart';

/// 路由处理器
/// 
/// 负责处理从原生端传来的 URI 路由
/// 支持 msxpro://app.com/ 格式的 URI
/// 直接使用现有的 MSXRouteMapping 系统，避免重复配置
class MSXNativeRouteHandler {
  
  /// 处理原生 URI 路由
  /// 
  /// [uri] 完整的 URI 字符串，格式如: msxpro://app.com/path?param=value
  /// [context] 构建上下文
  /// [isPresent] 是否使用 present 模式（iOS 特有）
  static void handleNativeUri(BuildContext context, String uri, {bool isPresent = false}) {
    try {
      final uriObj = Uri.parse(MSXRouteScheme.normalizeLegacyUri(uri)!);
      if (MSXRouteScheme.isInternalUri(uriObj)) {
        switch (uriObj.path) {
          case '/help':
          case '/help/':
            pushToHelpCenter();
            return;
          case '/support':
          case '/support/':
            unawaited(pushToIntercom());
            return;
        }
      }
      final path = uriObj.path;
      final queries = uriObj.queryParameters;
      
      _handlePath(context, path, queries, isPresent);
    } catch (e) {
    }
  }
  
  /// 处理路径
  static void _handlePath(BuildContext context, String path, Map<String, String> queries, bool isPresent) {
    
    // 1. 直接使用原路径（现在大部分路径都可以直接使用）
    if (MSXRouteMapping.getRouteConfig(path) != null) {
      _handleMappedPath(context, path, queries, isPresent);
      return;
    }
    
    // 2. 使用 MSXUriRouter 降级解析
    try {
      final uriRouter = MSXUriRouter();
      uriRouter.parse(context, path, queries: queries);
      return;
    } catch (e) {
    }

    XCMToast.error(context.l10n().current_version_not_support);
    // 4. 路径未找到
  }
  
  /// 处理映射路径
  static void _handleMappedPath(BuildContext context, String path, Map<String, String> queries, bool isPresent) {
    final routeConfig = MSXRouteMapping.getRouteConfig(path);
    if (routeConfig == null) {
      return;
    }
    
    // 检查登录状态
    if (routeConfig.requiresAuth && !MSXUserInfoManager().isLogin()) {
      // 重定向到登录页面，并保存原始路径
      final redirectPath = Uri.encodeComponent(path);
      final queryString = queries.isNotEmpty ? '&${Uri(queryParameters: queries).query}' : '';
      try {
        context.push('/account/login?redirect=$redirectPath$queryString');
      } catch (e) {
      }
      return;
    }
    
    // 构建查询参数
    final queryString = queries.isNotEmpty ? '?${Uri(queryParameters: queries).query}' : '';
    final fullPath = '$path$queryString';

    try {
      context.push(fullPath);
    } catch (e) {
    }
  }

}
