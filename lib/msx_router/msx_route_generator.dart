import 'package:go_router/go_router.dart';
import 'package:msx/msx_router/msx_route_mapping.dart';

/// 路由生成器
/// 
/// 将路由映射转换为 GoRoute 列表，支持登录重定向
class MSXRouteGenerator {
  /// 生成所有路由
  static List<GoRoute> generateRoutes() {
    final routes = <GoRoute>[];
    
    // 从路由映射生成 GoRoute
    for (final entry in MSXRouteMapping.allRoutes.entries) {
      final path = entry.key;
      final config = entry.value;
      
      routes.add(
        GoRoute(
          path: path,
          builder: config.builder,
          redirect: MSXRouteRedirectHandler.handleRedirect,
        ),
      );
    }
    
    return routes;
  }
  
  /// 生成特定路径的路由
  static GoRoute? generateRoute(String path) {
    final config = MSXRouteMapping.getRouteConfig(path);
    if (config == null) return null;
    
    return GoRoute(
      path: path,
      builder: config.builder,
      redirect: MSXRouteRedirectHandler.handleRedirect,
    );
  }
  
  /// 检查路径是否存在
  static bool hasRoute(String path) {
    return MSXRouteMapping.getRouteConfig(path) != null;
  }
  
  /// 获取所有可用路径
  static List<String> getAllPaths() {
    return MSXRouteMapping.allRoutes.keys.toList();
  }
  
  /// 获取需要认证的路径
  static List<String> getAuthRequiredPaths() {
    return MSXRouteMapping.allRoutes.entries
        .where(
          (entry) => entry.value.requiresAuth,
        )
        .map((entry) => entry.key)
        .toList();
  }
} 