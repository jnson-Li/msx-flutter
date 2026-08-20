import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_invitation/msx_invitation_main.dart';
import 'package:msx/msx_k_line/msx_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_router/msx_generated_route_paths.dart';
import 'package:msx/msx_router/msx_generated_route_parameter_parser.dart';
import 'package:msx/msx_router/msx_route_config_manager.dart';

/// 路由映射配置
/// 
/// 统一管理所有路由映射，支持路径映射和登录重定向
/// 避免在多个地方定义相同的映射关系
class MSXRouteMapping {
  /// 路由映射表
  /// key: 路径, value: 路由配置
  static final Map<String, MSXRouteConfig> _routeMap = {
    // K线现货页面
    MSXGeneratedRoutePaths.KlineSpot.path: MSXRouteConfig(
      path: MSXGeneratedRoutePaths.KlineSpot.path,
      builder: (context, state) {
        final params = MSXRouteParameterParser.parseKlineSpotParams(state);
        return MSXKlineOrientationPage(
          marketType: MSXKlineMarketType.spot.value,
          symbol: params.market.isNotEmpty ? params.market : 'btc_usdt',
          initPrice: state.queryParams['initPrice'] ?? '--',
          enterFrom: state.queryParams['enterFrom'] ?? '',
        );
      },
    ),
    
    // K线合约页面
    MSXGeneratedRoutePaths.KlineFutures.path: MSXRouteConfig(
      path: MSXGeneratedRoutePaths.KlineFutures.path,
      builder: (context, state) {
        final params = MSXRouteParameterParser.parseKlineFuturesParams(state);
        final klineType = MSXKlineMarketTypeExtension.fromFuturesType(params.type);
        return MSXKlineOrientationPage(
          marketType: klineType?.value ?? MSXKlineMarketType.uType.value,
          symbol: params.market.isNotEmpty ? params.market : 'btc_usdt',
          initPrice: state.queryParams['initPrice'] ?? '--',
          enterFrom: state.queryParams['enterFrom'] ?? '',
        );
      },
    ),
    
    // 邀请返佣
    MSXGeneratedRoutePaths.Referral.path: MSXRouteConfig(
      path: MSXGeneratedRoutePaths.Referral.path,
      builder: (context, state) {
        return const MSXInvitationMainPage();
      },
      requiresAuth: true,
    ),
  };

  /// 获取路由配置
  static MSXRouteConfig? getRouteConfig(String path) {
    return _routeMap[path];
  }

  /// 获取所有路由配置
  static Map<String, MSXRouteConfig> get allRoutes => _routeMap;

  /// 检查路径是否需要认证
  static bool requiresAuth(String path) {
    return _routeMap[path]?.requiresAuth ?? false;
  }

  /// 获取路由构建器
  static Widget Function(BuildContext, GoRouterState)? getBuilder(String path) {
    return _routeMap[path]?.builder;
  }
}

/// 路由配置类
class MSXRouteConfig {
  final String path;
  final Widget Function(BuildContext, GoRouterState) builder;
  final bool requiresAuth;

  const MSXRouteConfig({
    required this.path,
    required this.builder,
    this.requiresAuth = false,
  });
}

/// 路由重定向处理器
class MSXRouteRedirectHandler {
  /// 处理路由重定向
  static String? handleRedirect(BuildContext context, GoRouterState state) {
    final path = state.location;
    
    // 检查是否需要登录
    if (MSXRouteMapping.requiresAuth(path)) {
      // 使用真实的用户管理器检查登录状态
      final isLoggedIn = MSXUserInfoManager().isLogin();
      if (!isLoggedIn) {
        // 重定向到登录页面，保存原始路径
        return '/account/login?redirect=${Uri.encodeComponent(path)}';
      }
    }
    
    // 检查是否是登录后的重定向
    if (path.startsWith('/account/login') && state.queryParams.containsKey('redirect')) {
      final redirectPath = state.queryParams['redirect'];
      if (redirectPath != null) {
        return Uri.decodeComponent(redirectPath);
      }
    }
    
    return null; // 不重定向
  }
} 