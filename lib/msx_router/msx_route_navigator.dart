import 'package:flutter/material.dart';
import 'package:msx/msx_router/msx_uri_router_bridge.dart';
import 'package:go_router/go_router.dart';
import 'package:msx/msx_router/msx_route_mapping.dart';

/// 路由导航工具类
///
/// 提供便捷的导航方法，支持参数传递和类型安全
class MSXRouteNavigator {

  /// 全路径路由
  static void pushWithUri(String uri) {
      MSXUriRouterBridge.handleInternalUri(uri, false);
  }

  /// 导航到指定路径
  static void push(BuildContext context, String path, {Map<String, String>? queryParams}) {
    if (MSXRouteMapping.getRouteConfig(path) == null) {
      throw ArgumentError('Route not found: $path');
    }

    if (queryParams != null && queryParams.isNotEmpty) {
      final uri = Uri(
        path: path, queryParameters: queryParams,
      );
      context.push(uri.toString());
    } else {
      context.push(path);
    }
  }

  /// 替换当前路由
  static void replace(BuildContext context, String path, {Map<String, String>? queryParams}) {
    if (MSXRouteMapping.getRouteConfig(path) == null) {
      throw ArgumentError('Route not found: $path');
    }

    if (queryParams != null && queryParams.isNotEmpty) {
      final uri = Uri(path: path, queryParameters: queryParams);
      context.replace(uri.toString());
    } else {
      context.replace(path);
    }
  }
}
