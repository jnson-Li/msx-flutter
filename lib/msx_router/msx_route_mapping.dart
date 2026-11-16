import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_simple_bind_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_bind_card_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_pay_setting_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_ui/msx_xcard_open_card_result_page.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:msx/msx_manager/msx_user_info_manager.dart';
import 'package:msx/msx_invitation/msx_invitation_jc_partner.dart';
import 'package:msx/msx_k_line/msx_k_line_oritation_page.dart';
import 'package:msx/msx_k_line/msx_enum/msx_k_line_market_type_enum.dart';
import 'package:msx/msx_router/msx_generated_route_paths.dart';
import 'package:msx/msx_router/msx_generated_route_parameter_parser.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_result_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payer_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_payee_kyc_page.dart';
import 'package:msx/msx_biz/msx_xcard/msx_global_transfer/msx_ui/msx_global_transfer_compliance_page.dart';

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
    
    // 超级合伙人独立于邀请好友主页，继续沿用登录鉴权。
    MSXGeneratedRoutePaths.SuperPartner.path: MSXRouteConfig(
      path: MSXGeneratedRoutePaths.SuperPartner.path,
      builder: (context, state) {
        return const MSXInvitationJCParterner();
      },
      requiresAuth: true,
    ),
    
    // XCard Simple Bind
    "/xcard/simple-bind": MSXRouteConfig(
      path: "/xcard/simple-bind",
      builder: (context, state) {
        return const MSXSimpleBindCardPage();
      },
      requiresAuth: true,
    ),
    
    // XCard Bind Card Page
    "/xcard/bind-card": MSXRouteConfig(
      path: "/xcard/bind-card",
      builder: (context, state) {
        return const MSXXCardBindCardPage();
      },
      requiresAuth: true,
    ),

    // XCard 支付设置页面
    "/xcard/pay-setting": MSXRouteConfig(
      path: "/xcard/pay-setting",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        final queryCardNo = state.queryParams['card_no'] ?? '';
        final cardNo =
            (extra['card_no'] ?? extra['cardNo'])?.toString() ?? queryCardNo;
        return MSXXCardPaySettingPage(cardNo: cardNo);
      },
      requiresAuth: true,
    ),

    // XCard B2C 开卡实名申请页
    "/xcard/open-card": MSXRouteConfig(
      path: "/xcard/open-card",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return MSXXCardOpenCardPage(
          initialCardNumber: extra['cardNumber']?.toString(),
          initialEmail: extra['email']?.toString(),
        );
      },
      requiresAuth: true,
    ),

    // XCard B2C 开卡实名申请审核结果页
    "/xcard/open-card/result": MSXRouteConfig(
      path: "/xcard/open-card/result",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        return MSXXCardOpenCardResultPage(
          initialCardNumber: extra['cardNumber']?.toString(),
          initialCardId: (extra['cardId'] ?? extra['id'])?.toString(),
          initialStatus: extra['status']?.toString() ?? 'reviewing',
          initialReason: extra['reason']?.toString() ?? '',
        );
      },
      requiresAuth: true,
    ),

    // 全球速汇主页
    "/global-transfer": MSXRouteConfig(
      path: "/global-transfer",
      builder: (context, state) {
        return const MSXGlobalTransferPage();
      },
      requiresAuth: true,
    ),

    // 全球速汇结果页
    "/global-transfer/result": MSXRouteConfig(
      path: "/global-transfer/result",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>? ?? {};
        final queryNo = state.queryParams['merchantOrderNo'] ?? '';
        final orderNo = extra['merchantOrderNo']?.toString() ?? queryNo;
        return MSXGlobalTransferResultPage(merchantOrderNo: orderNo);
      },
      requiresAuth: true,
    ),

    // 付款人 KYC
    "/global-transfer/payer-kyc": MSXRouteConfig(
      path: "/global-transfer/payer-kyc",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return MSXGlobalTransferPayerKycPage(arguments: extra);
      },
      requiresAuth: true,
    ),

    // 收款人 KYC
    "/global-transfer/payee-kyc": MSXRouteConfig(
      path: "/global-transfer/payee-kyc",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return MSXGlobalTransferPayeeKycPage(arguments: extra);
      },
      requiresAuth: true,
    ),

    // 合规材料补充提交 (RFI)
    "/global-transfer/compliance-documents": MSXRouteConfig(
      path: "/global-transfer/compliance-documents",
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        return MSXGlobalTransferCompliancePage(arguments: extra);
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